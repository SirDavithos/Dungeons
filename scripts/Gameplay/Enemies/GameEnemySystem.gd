class_name GameEnemySystem
extends RefCounted

const ALLY_ENGAGE_RADIUS: float = 7.0
const ALLY_FOLLOW_DISTANCE: float = 5.5
const ALLY_ATTACK_DISTANCE: float = 1.8
const ALLY_DEFEND_RADIUS: float = 3.0
const ALLY_BLOCK_MIN_ENERGY_RATIO: float = 0.3
const ALLY_BLOCK_MOVE_FACTOR: float = 0.55
const ALLY_PARRY_WINDOW: float = 0.18
const ALLY_PARRY_COOLDOWN: float = 3.0

var game: Node3D

func setup(game_owner: Node3D) -> void:
	game = game_owner

func get_enemy_spawn_position(index: int) -> Vector3:
	var wave_total = int(game.get("wave_total"))
	var count = max(1, wave_total)
	var angle = TAU * float(index) / float(count)
	var radius = 12.0 + (index % 3) * 2.0
	return Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)

func spawn_enemy(is_brute: bool, index: int, is_blocker: bool = false) -> CharacterBody3D:
	var enemy = CharacterBody3D.new()
	var enemy_type = "blocker" if is_blocker else ("brute" if is_brute else "raider")
	enemy.name = "Enemy_%d_%s" % [index, enemy_type]
	enemy.position = get_enemy_spawn_position(index)
	enemy.set_meta("alive", true)
	enemy.set_meta("blocking", false)
	enemy.set_meta("blocker", is_blocker)
	var health = 40.0
	var damage = 45.0
	var resistance = 0.0
	var armor = 0.0
	if is_brute:
		health = 80.0
		damage = 55.0
		resistance = 5.0
		armor = 5.0
	elif is_blocker:
		health = 70.0
		damage = 50.0
		resistance = 10.0
		armor = 10.0
	else:
		health = 40.0
		damage = 45.0
		resistance = 0.0
		armor = 0.0
	enemy.set_meta("health", health)
	enemy.set_meta("max_health", health)
	enemy.set_meta("type", enemy_type)
	enemy.set_meta("move_speed", 2.0 if not is_brute else 1.35)
	if is_blocker:
		enemy.set_meta("move_speed", 1.2)
	enemy.set_meta("damage", damage)
	enemy.set_meta("damage_type", "slashing")
	enemy.set_meta("resistance", resistance)
	enemy.set_meta("armor", armor)
	enemy.set_meta("resistances", {})
	enemy.set_meta("protection", {})
	if is_blocker:
		enemy.set_meta("energy", 100.0)
		enemy.set_meta("max_energy", 100.0)
		enemy.set_meta("guard_broken", false)
		enemy.set_meta("block_cost_factor", 0.6)

	var mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	var size = Vector3(1.0, 1.6, 1.0)
	if is_brute:
		size = Vector3(1.4, 2.2, 1.4)
	if is_blocker:
		size = Vector3(1.2, 1.8, 1.2)
	box.size = size
	mesh.mesh = box
	var material = StandardMaterial3D.new()
	if is_blocker:
		material.albedo_color = Color(0.60, 0.20, 0.90)
	elif is_brute:
		material.albedo_color = Color(0.7, 0.18, 0.18)
	else:
		material.albedo_color = Color(0.9, 0.22, 0.22)
	mesh.material_override = material
	enemy.add_child(mesh)

	var collider = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	enemy.add_child(collider)
	var facing_color = Color(0.60, 0.20, 0.90) if is_blocker else (Color(0.7, 0.18, 0.18) if is_brute else Color(0.9, 0.2, 0.2))
	var weapon_cube = MeshInstance3D.new()
	weapon_cube.name = "WeaponColorCube"
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.28, 0.28, 0.28)
	weapon_cube.mesh = box_mesh
	weapon_cube.position = Vector3(0.58, 0.0, -0.3)
	var weapon_material = StandardMaterial3D.new()
	weapon_material.albedo_color = facing_color
	weapon_material.emission_enabled = true
	weapon_material.emission = facing_color
	weapon_cube.material_override = weapon_material
	enemy.add_child(weapon_cube)
	enemy.set_meta("weapon_visual", weapon_cube)
	game.call("_create_facing_indicator", enemy, facing_color)
	game.add_child(enemy)
	return enemy

func spawn_final_boss() -> CharacterBody3D:
	var boss_enemy = game.get("boss_enemy") as CharacterBody3D
	if bool(game.get("boss_defeated")):
		return boss_enemy
	if bool(game.get("boss_spawner_active")):
		return boss_enemy
	game.set("boss_spawner_active", true)
	var boss = CharacterBody3D.new()
	boss.name = "FinalBoss"
	var goal_position: Vector3 = game.get("goal_position")
	var spawn_position = goal_position + Vector3(0.0, 2.2, 0.0)
	var final_room = game.get_node_or_null("GharokFinalRoom")
	if final_room is CSGBox3D:
		spawn_position = final_room.global_position + Vector3(0.0, 2.6, 0.0)
	boss.position = spawn_position
	boss.set_meta("alive", true)
	boss.set_meta("health", 300.0)
	boss.set_meta("max_health", 300.0)
	boss.set_meta("damage", 65.0)
	boss.set_meta("damage_type", "bludgeoning")
	boss.set_meta("resistance", 10.0)
	boss.set_meta("armor", 10.0)
	boss.set_meta("resistances", {})
	boss.set_meta("protection", {})
	boss.set_meta("move_speed", 1.7)
	boss.set_meta("boss", true)
	boss.set_meta("attack_pattern", "slam")
	boss.set_meta("defeated_by_player", false)
	boss.set_meta("fell", false)

	var mesh = MeshInstance3D.new()
	var capsule = CapsuleMesh.new()
	capsule.radius = 1.1
	capsule.height = 3.0
	mesh.mesh = capsule
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.25, 0.9)
	mesh.material_override = material
	boss.add_child(mesh)
	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 1.1
	shape.height = 3.0
	collider.shape = shape
	boss.add_child(collider)
	game.call("_create_facing_indicator", boss, Color(0.8, 0.25, 0.9))
	game.add_child(boss)
	game.set("boss_enemy", boss)
	var enemies: Array = game.get("enemies")
	enemies.append(boss)
	game.set("enemies", enemies)
	var world_label = game.get("world_label") as Label3D
	var status_label = game.get("status_label") as Label
	if world_label != null:
		world_label.text = "%s - %s" % [tr("UI_MISSION_GHAROK"), tr("UI_GHAROK_FINAL_BOSS")]
	if status_label != null:
		status_label.text = tr("UI_GHAROK_FINAL_BOSS")
	return boss

# Crea un actor local que replica un enemigo simulado por el anfitrión.
# No registra IA ni estado autoritativo: el llamador lo añade a `enemies`.
func spawn_replica(kind: String) -> CharacterBody3D:
	if kind == "boss" or kind == "ritual_boss":
		return _spawn_boss_replica(kind == "ritual_boss")
	return spawn_enemy(kind == "brute", 0, kind == "blocker")

func _spawn_boss_replica(is_ritual: bool = false) -> CharacterBody3D:
	var boss_color := Color(0.2, 0.7, 0.95) if is_ritual else Color(0.8, 0.25, 0.9)
	var radius := 1.3 if is_ritual else 1.1
	var height := 3.2 if is_ritual else 3.0
	var boss = CharacterBody3D.new()
	boss.name = "NetworkBoss"
	boss.set_meta("alive", true)
	boss.set_meta("health", 300.0)
	boss.set_meta("max_health", 300.0)
	boss.set_meta("damage", 65.0)
	boss.set_meta("damage_type", "bludgeoning")
	boss.set_meta("resistance", 10.0)
	boss.set_meta("armor", 10.0)
	boss.set_meta("resistances", {})
	boss.set_meta("protection", {})
	boss.set_meta("move_speed", 1.7)
	boss.set_meta("boss", true)
	boss.set_meta("type", "boss")
	boss.set_meta("network_kind", "ritual_boss" if is_ritual else "boss")
	var mesh = MeshInstance3D.new()
	var capsule = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh.mesh = capsule
	var material = StandardMaterial3D.new()
	material.albedo_color = boss_color
	mesh.material_override = material
	boss.add_child(mesh)
	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	collider.shape = shape
	boss.add_child(collider)
	game.call("_create_facing_indicator", boss, boss_color)
	game.add_child(boss)
	return boss

func handle_allied_ai(delta: float) -> void:
	var player = game.get("player") as CharacterBody3D
	if player == null:
		return
	var allies: Array = game.get("allied_bots")
	var enemies: Array = game.get("enemies")
	for ally_index in range(allies.size()):
		var ally = allies[ally_index] as CharacterBody3D
		if ally == null or not is_instance_valid(ally):
			continue
		# Los avatares remotos y las réplicas de bots no ejecutan IA local: su
		# movimiento y combate llegan del anfitrión.
		if ally.get_meta("network_player", false) or ally.get_meta("bot_replica", false):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		_update_ally_defense(ally, enemies, delta)
		if game.call("_try_bot_rescue_party_member", ally, delta):
			continue
		var attack_cooldown = float(ally.get_meta("attack_cooldown", 0.0))
		ally.set_meta("attack_cooldown", max(0.0, attack_cooldown - delta))
		var follow_offset = Vector3(-1.4 + (ally_index * 0.7), 0.0, 1.2 + (ally_index % 2) * 0.8)
		var desired_position = player.global_position + follow_offset
		var target_enemy: CharacterBody3D = null
		var nearest_dist = INF
		for enemy in enemies:
			if enemy == null or not is_instance_valid(enemy):
				continue
			if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
				continue
			if enemy.global_position.distance_to(player.global_position) > ALLY_ENGAGE_RADIUS:
				continue
			var dist = ally.global_position.distance_to(enemy.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				target_enemy = enemy
		var ally_to_player = ally.global_position.distance_to(player.global_position)
		var ranged_weapon_val = ally.get_meta("ranged_weapon") if ally.has_meta("ranged_weapon") else null
		var ranged_weapon: ItemInstance = null
		if typeof(ranged_weapon_val) == TYPE_OBJECT and ranged_weapon_val is ItemInstance:
			ranged_weapon = ranged_weapon_val
		var ranged_mode := ranged_weapon.get_attack_mode() if ranged_weapon != null else ""
		var archetype = str(ally.get_meta("archetype", "físico"))
		var is_mage = archetype in ["mágico", "magical"]
		var can_use_ranged = false
		if ranged_mode == "bow" and archetype in ["físico", "physical"]:
			can_use_ranged = ranged_weapon != null and ranged_weapon.has_ammo()
		elif ranged_mode == "arcane_focus" and is_mage:
			can_use_ranged = ranged_weapon != null and float(ally.get_meta("mana", 0.0)) >= ranged_weapon.get_mana_cost()
		var attack_range = ranged_weapon.get_attack_range() if can_use_ranged else ALLY_ATTACK_DISTANCE
		var desired_attack_distance = minf(5.0, attack_range * 0.35) if can_use_ranged else ALLY_ATTACK_DISTANCE
		if target_enemy != null and ally_to_player <= ALLY_FOLLOW_DISTANCE:
			var to_enemy = target_enemy.global_position - ally.global_position
			to_enemy.y = 0.0
			if to_enemy.length() > desired_attack_distance:
				desired_position = target_enemy.global_position - to_enemy.normalized() * desired_attack_distance
		var to_target = desired_position - ally.global_position
		to_target.y = 0.0
		var move_speed = float(ally.get_meta("move_speed", 2.4))
		if bool(ally.get_meta("blocking", false)):
			move_speed *= ALLY_BLOCK_MOVE_FACTOR
		if to_target.length() > 0.5:
			var direction = to_target.normalized()
			ally.velocity.x = move_toward(ally.velocity.x, direction.x * move_speed, 0.9)
			ally.velocity.z = move_toward(ally.velocity.z, direction.z * move_speed, 0.9)
		else:
			ally.velocity.x = move_toward(ally.velocity.x, 0.0, 0.8)
			ally.velocity.z = move_toward(ally.velocity.z, 0.0, 0.8)
		ally.velocity.y -= 18.0 * delta
		if ally.is_on_floor() and ally.velocity.y < 0.0:
			ally.velocity.y = 0.0
		ally.move_and_slide()
		if target_enemy != null and is_instance_valid(target_enemy):
			nearest_dist = ally.global_position.distance_to(target_enemy.global_position)
		if target_enemy != null and nearest_dist <= attack_range:
			var to_enemy = target_enemy.global_position - ally.global_position
			to_enemy.y = 0.0
			if to_enemy.length() > 0.001:
				ally.look_at(target_enemy.global_position, Vector3.UP)
			if float(ally.get_meta("attack_cooldown", 0.0)) <= 0.0:
				var incoming = float(ally.get_meta("damage", 8.0))
				var weapon_type_id := ""
				var melee_weapon = ally.get_meta("melee_weapon") if ally.has_meta("melee_weapon") else null
				if can_use_ranged and ranged_weapon != null:
					incoming += ranged_weapon.get_damage()
					weapon_type_id = "arcane" if ranged_mode == "arcane_focus" else ranged_weapon.get_damage_type_id()
					if ranged_mode == "bow":
						ranged_weapon.consume_ammo()
					else:
						ally.set_meta("mana", maxf(0.0, float(ally.get_meta("mana", 0.0)) - ranged_weapon.get_mana_cost()))
						game.call("_notify_actor_resource_spent", ally, "mana")
					ally.set_meta("ranged_weapon", ranged_weapon)
					game.call("_show_ranged_projectile", target_enemy, ranged_weapon.get_icon_color(), ally)
				elif melee_weapon is ItemInstance:
					incoming += melee_weapon.get_damage()
					weapon_type_id = melee_weapon.get_damage_type_id()
				if weapon_type_id.is_empty():
					weapon_type_id = "piercing" if ranged_mode == "bow" else ("arcane" if ranged_mode == "arcane_focus" else "slashing")
				var hit_dir := str(game.call("_relative_hit_direction", ally, target_enemy))
				incoming *= float(game.call("_damage_multiplier_for_direction", hit_dir))
				game.call("_apply_player_damage_to_enemy", target_enemy, incoming, weapon_type_id, hit_dir, can_use_ranged, ally)
				var target_health = float(target_enemy.get_meta("health", 12.0))
				var cooldown = 0.85 / maxf(0.25, ranged_weapon.get_attack_speed()) if can_use_ranged and ranged_weapon != null else 0.85
				ally.set_meta("attack_cooldown", cooldown)
				if target_health <= 0.0:
					target_enemy.set_meta("alive", false)
					target_enemy.set_meta("defeated_by_player", true)
					target_enemy.visible = false
					target_enemy.position.y = -100.0
					game.set("enemies_killed", int(game.get("enemies_killed")) + 1)
					game.set("wave_kills", int(game.get("wave_kills")) + 1)
					if game.get("boss_enemy") == target_enemy:
						game.call("_mark_boss_defeated", target_enemy)
		game.call("_update_ally_health_bar", ally)

## Los bots levantan la guardia cuando tienen un enemigo cerca y les queda
## energía; si la barra se agota dejan de bloquear para no romper la guardia.
## También intentan un parry periódico contra la amenaza más cercana.
func _update_ally_defense(ally: CharacterBody3D, enemies: Array, delta: float) -> void:
	ally.set_meta("parry_timer", maxf(0.0, float(ally.get_meta("parry_timer", 0.0)) - delta))
	ally.set_meta("parry_cooldown", maxf(0.0, float(ally.get_meta("parry_cooldown", 0.0)) - delta))
	var threat := _nearest_ally_threat(ally, enemies)
	if threat == null:
		ally.set_meta("blocking", false)
		return
	var to_threat := threat.global_position - ally.global_position
	to_threat.y = 0.0
	if to_threat.length() > 0.001:
		ally.look_at(threat.global_position, Vector3.UP)
	if bool(ally.get_meta("guard_broken", false)):
		ally.set_meta("blocking", false)
		return
	var energy := float(ally.get_meta("energy", 0.0))
	var max_energy := maxf(1.0, float(ally.get_meta("max_energy", 1.0)))
	if energy <= max_energy * ALLY_BLOCK_MIN_ENERGY_RATIO:
		ally.set_meta("blocking", false)
		return
	if (
		float(ally.get_meta("parry_timer", 0.0)) <= 0.0
		and float(ally.get_meta("parry_cooldown", 0.0)) <= 0.0
		and to_threat.length() <= 2.5
	):
		ally.set_meta("parry_timer", ALLY_PARRY_WINDOW)
		ally.set_meta("parry_cooldown", ALLY_PARRY_COOLDOWN)
		ally.set_meta("blocking", false)
		return
	ally.set_meta("blocking", float(ally.get_meta("parry_timer", 0.0)) <= 0.0)

func _nearest_ally_threat(ally: CharacterBody3D, enemies: Array) -> CharacterBody3D:
	var nearest: CharacterBody3D = null
	var nearest_distance := ALLY_DEFEND_RADIUS
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
			continue
		var distance := ally.global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest

func handle_enemy_ai(delta: float) -> void:
	var boss_enemy = game.get("boss_enemy") as CharacterBody3D
	if boss_enemy != null and is_instance_valid(boss_enemy):
		_boss_ai(delta)
	var player = game.get("player") as CharacterBody3D
	if player == null:
		return
	var enemies: Array = game.get("enemies")
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or enemy == boss_enemy:
			continue
		if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
			continue
		if float(game.get("enemy_stagger_timer")) > 0.0:
			enemy.velocity = Vector3.ZERO
			enemy.move_and_slide()
			continue
		var target = _get_enemy_target(enemy)
		if target == null:
			continue
		var delta_to_target = target.global_position - enemy.global_position
		delta_to_target.y = 0.0
		var distance = delta_to_target.length()
		var desired_direction = delta_to_target.normalized() if distance > 0.01 else Vector3.ZERO
		var avoidance_direction = _get_enemy_avoidance_direction(enemy, desired_direction)
		var separation = Vector3.ZERO
		for other_enemy in enemies:
			if other_enemy == null or not is_instance_valid(other_enemy) or other_enemy == enemy:
				continue
			if not other_enemy.has_meta("alive") or not other_enemy.get_meta("alive", false):
				continue
			var diff = enemy.global_position - other_enemy.global_position
			diff.y = 0.0
			var dist = diff.length()
			if dist > 0.0 and dist < 1.25:
				separation += diff.normalized() * (1.25 - dist)
		var move_speed = float(enemy.get_meta("move_speed", 2.2))
		if enemy.get_meta("blocker", false):
			move_speed = 0.8
			if distance <= 3.0:
				enemy.set_meta("blocking", true)
				_set_enemy_color(enemy, Color(0.18, 0.42, 1.0))
			else:
				enemy.set_meta("blocking", false)
				_set_enemy_color(enemy, Color(0.60, 0.20, 0.90))
		var movement_direction = (avoidance_direction + separation * 1.8).normalized()
		enemy.velocity.x = move_toward(enemy.velocity.x, movement_direction.x * move_speed, 0.9)
		enemy.velocity.z = move_toward(enemy.velocity.z, movement_direction.z * move_speed, 0.9)
		enemy.velocity.y -= 18.0 * delta
		if enemy.is_on_floor() and enemy.velocity.y < 0.0:
			enemy.velocity.y = 0.0
		enemy.look_at(target.global_position, Vector3.UP)
		enemy.move_and_slide()
		if distance <= 2.3 and float(game.get("enemy_attack_timer")) <= 0.0:
			game.call("_enemy_attack", enemy, target)

func _get_enemy_target(enemy: CharacterBody3D) -> CharacterBody3D:
	var player = game.get("player") as CharacterBody3D
	var selected_target: CharacterBody3D
	var selected_distance := INF
	if player != null and player.get_meta("alive", false) and not player.get_meta("downed", false) and not player.get_meta("dead", false):
		selected_distance = enemy.global_position.distance_to(player.global_position)
		selected_target = player
	for ally in game.get("allied_bots") as Array:
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		var distance = enemy.global_position.distance_to(ally.global_position)
		if distance < selected_distance:
			selected_distance = distance
			selected_target = ally
	return selected_target

func _boss_ai(delta: float) -> void:
	var boss_enemy = game.get("boss_enemy") as CharacterBody3D
	if boss_enemy == null or not is_instance_valid(boss_enemy):
		return
	if not boss_enemy.has_meta("alive") or not boss_enemy.get_meta("alive", false):
		return
	if float(game.get("enemy_stagger_timer")) > 0.0:
		boss_enemy.velocity = Vector3.ZERO
		boss_enemy.move_and_slide()
		return
	var target = game.get("player") as CharacterBody3D
	var target_distance = INF
	if target != null and target.get_meta("alive", false) and not target.get_meta("downed", false) and not target.get_meta("dead", false):
		target_distance = boss_enemy.global_position.distance_to(target.global_position)
	else:
		target = null
	for ally in game.get("allied_bots") as Array:
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		var distance_to_ally = boss_enemy.global_position.distance_to(ally.global_position)
		if distance_to_ally < target_distance:
			target_distance = distance_to_ally
			target = ally
	if target == null:
		return
	var delta_to_target = target.global_position - boss_enemy.global_position
	delta_to_target.y = 0.0
	var distance = delta_to_target.length()
	var boss_attack_timer = max(0.0, float(game.get("boss_attack_timer")) - delta)
	game.set("boss_attack_timer", boss_attack_timer)
	boss_enemy.look_at(target.global_position, Vector3.UP)
	if distance > 3.5:
		var move_speed = float(boss_enemy.get_meta("move_speed", 1.7))
		var direction = delta_to_target.normalized()
		boss_enemy.velocity.x = move_toward(boss_enemy.velocity.x, direction.x * move_speed, 1.0)
		boss_enemy.velocity.z = move_toward(boss_enemy.velocity.z, direction.z * move_speed, 1.0)
	else:
		boss_enemy.velocity.x = move_toward(boss_enemy.velocity.x, 0.0, 1.4)
		boss_enemy.velocity.z = move_toward(boss_enemy.velocity.z, 0.0, 1.4)
	boss_enemy.velocity.y -= 18.0 * delta
	if boss_enemy.is_on_floor() and boss_enemy.velocity.y < 0.0:
		boss_enemy.velocity.y = 0.0
	boss_enemy.move_and_slide()
	if distance <= 4.4 and boss_attack_timer <= 0.0:
		var pattern = "slam"
		var boss_health := float(boss_enemy.get_meta("health", 300.0))
		var boss_max := float(boss_enemy.get_meta("max_health", 300.0))
		if boss_max <= 0.0:
			boss_max = 300.0
		if boss_health <= boss_max * 0.4:
			pattern = "charge"
		elif boss_health <= boss_max * 0.6:
			pattern = "sweep"
		boss_enemy.set_meta("attack_pattern", pattern)
		game.call("_enemy_attack", boss_enemy, target)
		game.set("boss_attack_timer", 1.8)

func _get_enemy_avoidance_direction(enemy: CharacterBody3D, desired_direction: Vector3) -> Vector3:
	if desired_direction.length_squared() < 0.0001:
		return Vector3.ZERO
	var samples: Array[Vector3] = [
		desired_direction,
		desired_direction.rotated(Vector3.UP, deg_to_rad(35.0)),
		desired_direction.rotated(Vector3.UP, deg_to_rad(-35.0)),
		Vector3(desired_direction.z, 0.0, -desired_direction.x).normalized(),
		Vector3(-desired_direction.z, 0.0, desired_direction.x).normalized(),
	]
	var space_state = game.get_world_3d().direct_space_state
	var enemies: Array = game.get("enemies")
	var best_direction = desired_direction
	for sample in samples:
		var target_point = enemy.global_position + sample * 1.8
		var query = PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3(0.0, 0.5, 0.0), target_point + Vector3(0.0, 0.5, 0.0))
		query.exclude = [enemy.get_rid()]
		for other_enemy in enemies:
			if other_enemy != null and is_instance_valid(other_enemy) and other_enemy != enemy:
				query.exclude.append(other_enemy.get_rid())
		var result = space_state.intersect_ray(query)
		if not result.has("collider"):
			best_direction = sample
			break
	return best_direction.normalized()

func _set_enemy_color(enemy: CharacterBody3D, color: Color) -> void:
	for child in enemy.get_children():
		if child is MeshInstance3D:
			var mesh = child as MeshInstance3D
			if mesh.name == "WeaponColorCube":
				var weapon_material = mesh.material_override as StandardMaterial3D
				if weapon_material == null:
					weapon_material = StandardMaterial3D.new()
					mesh.material_override = weapon_material
				weapon_material.albedo_color = color
				weapon_material.emission_enabled = true
				weapon_material.emission = color
				continue
			if mesh.material_override is StandardMaterial3D:
				var material = mesh.material_override as StandardMaterial3D
				material.albedo_color = color
				material.emission_enabled = true
				material.emission = color
