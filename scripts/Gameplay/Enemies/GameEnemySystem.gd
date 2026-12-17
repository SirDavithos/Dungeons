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

const EnemySensesScript = preload("res://scripts/Gameplay/Enemies/EnemySenses.gd")
const EnemyCatalogScript = preload("res://scripts/Gameplay/Enemies/EnemyCatalog.gd")
const ItemCatalogScript = preload("res://scripts/Systems/Items/ItemCatalog.gd")
const EnemyActorScene = preload("res://scenes/Gameplay/Enemies/EnemyActor.tscn")
const EnemyQuadrupedScene = preload("res://scenes/Gameplay/Enemies/EnemyQuadruped.tscn")
const BossActorScene = preload("res://scenes/Gameplay/Enemies/BossActor.tscn")

## Al menos este número de enemigos conociendo a un actor lo vuelve "buscado".
const SEARCHED_MIN_KNOWERS: int = 3
const AWARENESS_HIDDEN: int = 0
const AWARENESS_FOUND: int = 1
const AWARENESS_SEARCHED: int = 2
const AWARENESS_LABELS: Array = ["oculto", "encontrado", "buscado"]

const SPAWN_MIN_RADIUS: float = 10.0
const SPAWN_MAX_RADIUS: float = 16.0
const SPAWN_ATTEMPTS: int = 24
const SPAWN_SAFETY_GAP: float = 1.5
const SPAWN_CHEST_HEIGHT: float = 0.8

var game: Node3D
var noise_system = null
var _senses: Dictionary = {}
var _searched: Dictionary = {}

func setup(game_owner: Node3D, noise = null) -> void:
	game = game_owner
	noise_system = noise

func get_enemy_spawn_position(index: int) -> Vector3:
	var wave_total = int(game.get("wave_total"))
	var count = max(1, wave_total)
	var angle = TAU * float(index) / float(count)
	var radius = 12.0 + (index % 3) * 2.0
	return Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)

## Punto para aparecer fuera de la vista: ni en el frustum de la cámara ni con
## línea de visión desde la party, y sin otro enemigo pegado. Si no encuentra
## nada oculto, cae detrás de la cámara para no delatar el spawn.
func find_hidden_spawn_position(index: int) -> Vector3:
	var player := game.get("player") as CharacterBody3D
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return get_enemy_spawn_position(index)
	var origin := player.global_position
	var camera := game.get("camera_3d") as Camera3D
	var excluded := _excluded_spawn_rids()
	var space := game.get_world_3d().direct_space_state
	for attempt in range(SPAWN_ATTEMPTS):
		var angle := TAU * float(attempt) / float(SPAWN_ATTEMPTS) + randf_range(-0.2, 0.2)
		var radius := randf_range(SPAWN_MIN_RADIUS, SPAWN_MAX_RADIUS)
		var candidate := origin + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		if _is_spawn_occupied(candidate) or _is_point_inside_body(space, candidate, excluded):
			continue
		if not _is_point_visible(space, origin, candidate, camera, excluded):
			return candidate
	return origin + Vector3.BACK * SPAWN_MAX_RADIUS

func _excluded_spawn_rids() -> Array[RID]:
	var rids: Array[RID] = []
	var player := game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		rids.append(player.get_rid())
	var allies: Array = game.get("allied_bots")
	for ally in allies:
		if ally != null and is_instance_valid(ally):
			rids.append(ally.get_rid())
	var enemies: Array = game.get("enemies")
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			rids.append(enemy.get_rid())
	return rids

func _is_spawn_occupied(point: Vector3) -> bool:
	var enemies: Array = game.get("enemies")
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.get_meta("alive", false):
			continue
		if enemy.global_position.distance_to(point) < SPAWN_SAFETY_GAP:
			return true
	return false

func _is_point_inside_body(space: PhysicsDirectSpaceState3D, point: Vector3, excluded: Array[RID]) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point + Vector3.UP * SPAWN_CHEST_HEIGHT
	query.collide_with_areas = false
	query.exclude = excluded
	return not space.intersect_point(query).is_empty()

func _is_point_visible(space: PhysicsDirectSpaceState3D, origin: Vector3, point: Vector3, camera: Camera3D, excluded: Array[RID]) -> bool:
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(
		origin + Vector3.UP * SPAWN_CHEST_HEIGHT,
		point + Vector3.UP * SPAWN_CHEST_HEIGHT,
		0xFFFFFFFF,
		excluded
	)
	query.collide_with_areas = false
	return space.intersect_ray(query).is_empty()

func spawn_enemy(enemy_id: String, index: int, knows_party: bool = true, spawn_position: Vector3 = Vector3.INF) -> CharacterBody3D:
	var definition := EnemyCatalogScript.get_definition(enemy_id)
	if definition == null:
		push_error("GameEnemySystem: no existe el enemigo '%s'." % enemy_id)
		definition = EnemyCatalogScript.get_definition("goblin_melee")
	if definition == null:
		return null
	var equipped := _build_equipment(definition)
	var weapon := equipped.get("weapon_1_1") as ItemInstance
	var shield := equipped.get("weapon_1_2") as ItemInstance
	var enemy := (
		EnemyQuadrupedScene.instantiate()
		if definition.visual_kind == "quadruped"
		else EnemyActorScene.instantiate()
	) as CharacterBody3D
	enemy.name = "Enemy_%d_%s" % [index, definition.id]
	enemy.position = spawn_position if spawn_position.is_finite() else get_enemy_spawn_position(index)
	enemy.set_meta("alive", true)
	enemy.set_meta("blocking", false)
	enemy.set_meta("blocker", shield != null)
	enemy.set_meta("health", definition.max_health)
	enemy.set_meta("max_health", definition.max_health)
	enemy.set_meta("type", definition.id)
	enemy.set_meta("move_speed", definition.move_speed)
	enemy.set_meta("attack_cooldown", 0.0)
	enemy.set_meta("attack_range", weapon.get_attack_range() if weapon != null else 2.3)
	enemy.set_meta("attack_speed", weapon.get_attack_speed() if weapon != null else 1.0)
	enemy.set_meta("attack_mode", weapon.get_attack_mode() if weapon != null else "melee")
	enemy.set_meta("projectile_speed", weapon.get_projectile_speed() if weapon != null else 22.0)
	enemy.set_meta("attack_color", weapon.get_icon_color() if weapon != null else definition.body_color)
	enemy.set_meta("body_color", definition.body_color)
	_initialize_pounce_state(enemy, definition.pounce_profile)
	if definition.ai_profile != null:
		enemy.set_meta("ai_profile", definition.ai_profile)
		enemy.set_meta("strafe_side", 1.0)
		enemy.set_meta("reposition_timer", 0.0)
	enemy.set_meta("damage", definition.power + (weapon.get_damage() if weapon != null else 0.0))
	enemy.set_meta("damage_type", _weapon_damage_type(weapon, definition))
	enemy.set_meta("resistance", definition.resistance)
	enemy.set_meta("armor", 0.0)
	enemy.set_meta("resistances", {})
	enemy.set_meta("protection", {})
	enemy.set_meta("enemy_equipped", equipped)
	if shield != null:
		enemy.set_meta("energy", 100.0)
		enemy.set_meta("max_energy", 100.0)
		enemy.set_meta("guard_broken", false)
		enemy.set_meta("block_cost_factor", shield.get_block_cost_factor())

	_add_senses(enemy, definition, knows_party)

	_apply_enemy_visual(enemy, definition)
	enemy.set_meta("weapon_visual", enemy.get_node("WeaponColorCube"))
	game.add_child(enemy)
	return enemy

func _apply_enemy_visual(enemy: CharacterBody3D, definition: EnemyDefinition) -> void:
	var body_size := definition.body_size
	var body_color := definition.body_color
	var body_mesh := enemy.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		(body_mesh.mesh as BoxMesh).size = body_size
		(body_mesh.material_override as StandardMaterial3D).albedo_color = body_color
	else:
		# El cuadrúpedo comparte un material local con todas sus piezas.
		var first_part := enemy.get_node("Body") as MeshInstance3D
		(first_part.material_override as StandardMaterial3D).albedo_color = body_color
	(enemy.get_node("CollisionShape3D").shape as BoxShape3D).size = body_size
	_set_mesh_color(enemy.get_node("WeaponColorCube") as MeshInstance3D, body_color, true)
	_tint_facing_indicator(enemy, body_color)

func create_boss_actor(color: Color, radius: float, height: float) -> CharacterBody3D:
	var boss := BossActorScene.instantiate() as CharacterBody3D
	var mesh := boss.get_node("BodyMesh") as MeshInstance3D
	(mesh.mesh as CapsuleMesh).radius = radius
	(mesh.mesh as CapsuleMesh).height = height
	_set_mesh_color(mesh, color, false)
	var shape := (boss.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	shape.radius = radius
	shape.height = height
	_tint_facing_indicator(boss, color)
	return boss

func _tint_facing_indicator(character: CharacterBody3D, color: Color) -> void:
	var indicator := character.get_node_or_null("FacingIndicator")
	if indicator == null:
		return
	for part in indicator.get_children():
		_set_mesh_color(part as MeshInstance3D, color, true)

func _set_mesh_color(mesh: MeshInstance3D, color: Color, emissive: bool) -> void:
	if mesh == null:
		return
	var material := mesh.material_override as StandardMaterial3D
	material.albedo_color = color
	material.emission_enabled = emissive
	if emissive:
		material.emission = color

## Crea una instancia por objeto del perfil. El `.tres` guarda definiciones, no
## estado: dos enemigos del mismo tipo no comparten durabilidad ni munición.
func _build_equipment(definition: EnemyDefinition) -> Dictionary:
	var equipped: Dictionary = {}
	if definition.equipment_profile == null:
		return equipped
	var slots := definition.equipment_profile.to_slot_definitions()
	for slot_name in slots:
		var item_definition: ItemDefinition = slots[slot_name]
		var item := ItemCatalogScript.create_instance(item_definition.id)
		if item == null:
			push_error("GameEnemySystem: '%s' equipa un objeto desconocido '%s'." % [definition.id, item_definition.id])
			continue
		equipped[slot_name] = item
	return equipped

func _weapon_damage_type(weapon: ItemInstance, definition: EnemyDefinition) -> String:
	if weapon != null and not weapon.get_damage_type_id().is_empty():
		return weapon.get_damage_type_id()
	return definition.damage_type_id

func _initialize_pounce_state(enemy: CharacterBody3D, profile: EnemyPounceProfile = null) -> void:
	enemy.set_meta("pounce_profile", profile)
	enemy.set_meta("pounce_state", "")
	enemy.set_meta("pounce_target", null)
	enemy.set_meta("pounce_direction", Vector3.ZERO)
	enemy.set_meta("pounce_timer", 0.0)
	enemy.set_meta("pounce_tick_timer", 0.0)
	enemy.set_meta("pounce_cooldown", 0.0)
	enemy.set_meta("network_pounce_state", "")
	enemy.set_meta("stagger_timer", 0.0)

func spawn_final_boss() -> CharacterBody3D:
	var boss_enemy = game.get("boss_enemy") as CharacterBody3D
	if bool(game.get("boss_defeated")):
		return boss_enemy
	if bool(game.get("boss_spawner_active")):
		return boss_enemy
	game.set("boss_spawner_active", true)
	var boss := create_boss_actor(Color(0.8, 0.25, 0.9), 1.1, 3.0)
	boss.name = "FinalBoss"
	_initialize_pounce_state(boss)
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
	return spawn_enemy(kind, 0, false)

func _spawn_boss_replica(is_ritual: bool = false) -> CharacterBody3D:
	var boss_color := Color(0.2, 0.7, 0.95) if is_ritual else Color(0.8, 0.25, 0.9)
	var radius := 1.3 if is_ritual else 1.1
	var height := 3.2 if is_ritual else 3.0
	var boss := create_boss_actor(boss_color, radius, height)
	boss.name = "NetworkBoss"
	_initialize_pounce_state(boss)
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
	game.add_child(boss)
	return boss

## Factor de velocidad por ralentización/congelación (1 si no hay estado).
func _slow_factor(actor: CharacterBody3D) -> float:
	if float(actor.get_meta("slow_timer", 0.0)) <= 0.0:
		return 1.0
	return clampf(float(actor.get_meta("slow_factor", 1.0)), 0.0, 1.0)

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
		if bool(ally.get_meta("pounced", false)):
			ally.velocity.x = 0.0
			ally.velocity.z = 0.0
			ally.velocity.y -= 18.0 * delta
			if ally.is_on_floor() and ally.velocity.y < 0.0:
				ally.velocity.y = 0.0
			ally.move_and_slide()
			continue
		if _slow_factor(ally) <= 0.01:
			ally.velocity.x = move_toward(ally.velocity.x, 0.0, 4.0)
			ally.velocity.z = move_toward(ally.velocity.z, 0.0, 4.0)
			ally.velocity.y -= 18.0 * delta
			if ally.is_on_floor() and ally.velocity.y < 0.0:
				ally.velocity.y = 0.0
			ally.move_and_slide()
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
		var move_speed = float(ally.get_meta("move_speed", 2.4)) * _slow_factor(ally)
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
		var knockback: Vector3 = game.call("_consume_pounce_knockback", ally, delta)
		ally.velocity.x += knockback.x
		ally.velocity.z += knockback.z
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
				var fired_projectile := false
				if can_use_ranged and ranged_weapon != null:
					incoming += ranged_weapon.get_damage()
					weapon_type_id = "piercing" if ranged_mode == "arcane_focus" else ranged_weapon.get_damage_type_id()
					if ranged_mode == "bow":
						ranged_weapon.consume_ammo()
					else:
						ally.set_meta("mana", maxf(0.0, float(ally.get_meta("mana", 0.0)) - ranged_weapon.get_mana_cost()))
						game.call("_notify_actor_resource_spent", ally, "mana")
					ally.set_meta("ranged_weapon", ranged_weapon)
					if weapon_type_id.is_empty():
						weapon_type_id = "piercing"
					# El daño se resuelve al impactar el proyectil, no al disparar;
					# el multiplicador por dirección se aplica allí.
					game.call("_fire_ally_projectile", ally, target_enemy, incoming, weapon_type_id, ranged_weapon.get_icon_color(), ranged_weapon.get_projectile_speed(), ranged_weapon.get_attack_range(), ranged_mode == "arcane_focus")
					fired_projectile = true
				elif melee_weapon is ItemInstance:
					incoming += melee_weapon.get_damage()
					weapon_type_id = melee_weapon.get_damage_type_id()
				if not fired_projectile:
					var ally_visuals = game.get("game_visuals")
					if ally_visuals != null:
						var ally_arc_range: float = ALLY_ATTACK_DISTANCE
						var ally_arc: float = 90.0
						if melee_weapon is ItemInstance:
							ally_arc_range = (melee_weapon as ItemInstance).get_attack_range()
							ally_arc = (melee_weapon as ItemInstance).get_attack_arc()
						ally_visuals.call("show_attack_arc", game, ally, to_enemy, ally_arc_range, ally_arc)
					if weapon_type_id.is_empty():
						weapon_type_id = "slashing"
					var hit_dir := str(game.call("_relative_hit_direction", ally, target_enemy))
					incoming *= float(game.call("_damage_multiplier_for_direction", hit_dir))
					game.call("_apply_player_damage_to_enemy", target_enemy, incoming, weapon_type_id, hit_dir, false, ally)
					if float(target_enemy.get_meta("health", 12.0)) <= 0.0:
						game.call("_kill_enemy", target_enemy, true)
				var cooldown = 0.85 / maxf(0.25, ranged_weapon.get_attack_speed()) if can_use_ranged and ranged_weapon != null else 0.85
				ally.set_meta("attack_cooldown", cooldown)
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
	var actors := _party_actors()
	_update_enemy_knowledge(delta, actors, _consume_noise())
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or enemy == boss_enemy:
			continue
		if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
			continue
		# Cada enemigo lleva su propio cooldown: el global solo dejaba atacar a uno.
		enemy.set_meta("attack_cooldown", maxf(0.0, float(enemy.get_meta("attack_cooldown", 0.0)) - delta))
		var pounce_profile: EnemyPounceProfile = null
		if enemy.has_meta("pounce_profile"):
			pounce_profile = enemy.get_meta("pounce_profile") as EnemyPounceProfile
		if pounce_profile != null:
			enemy.set_meta("pounce_cooldown", maxf(0.0, float(enemy.get_meta("pounce_cooldown", 0.0)) - delta))
		if float(game.get("enemy_stagger_timer")) > 0.0:
			enemy.velocity = Vector3.ZERO
			enemy.move_and_slide()
			continue
		if pounce_profile != null and not str(enemy.get_meta("pounce_state", "")).is_empty():
			_update_enemy_pounce(enemy, delta, pounce_profile)
			continue
		var stagger_timer := maxf(0.0, float(enemy.get_meta("stagger_timer", 0.0)) - delta)
		enemy.set_meta("stagger_timer", stagger_timer)
		if stagger_timer > 0.0:
			enemy.velocity.y -= 18.0 * delta
			if enemy.is_on_floor() and enemy.velocity.y < 0.0:
				enemy.velocity.y = 0.0
			enemy.move_and_slide()
			continue
		if _slow_factor(enemy) <= 0.01:
			enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 4.0)
			enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 4.0)
			enemy.velocity.y -= 18.0 * delta
			if enemy.is_on_floor() and enemy.velocity.y < 0.0:
				enemy.velocity.y = 0.0
			enemy.move_and_slide()
			continue
		var target = _get_enemy_target(enemy, actors)
		if target == null:
			_idle_enemy(enemy, delta)
			continue
		var delta_to_target = target.global_position - enemy.global_position
		delta_to_target.y = 0.0
		var distance = delta_to_target.length()
		var desired_direction = delta_to_target.normalized() if distance > 0.01 else Vector3.ZERO
		if pounce_profile != null and not target.get_meta("downed", false) and not target.get_meta("dead", false):
			if float(enemy.get_meta("pounce_cooldown", 0.0)) <= 0.0 and not bool(target.get_meta("pounced", false)):
				if distance <= pounce_profile.pounce_range:
					if try_start_pounce(enemy, target):
						_update_enemy_pounce(enemy, delta, pounce_profile)
						continue
		var move_speed = float(enemy.get_meta("move_speed", 2.2)) * _slow_factor(enemy)
		var movement_goal: Vector3 = desired_direction
		var ai_profile: EnemyAIProfile = null
		if enemy.has_meta("ai_profile"):
			ai_profile = enemy.get_meta("ai_profile") as EnemyAIProfile
		if ai_profile != null:
			# Un enemigo a distancia mantiene su hueco: se acerca si está lejos,
			# retrocede si el objetivo le encima y rodea mientras espera.
			var strafe_side := float(enemy.get_meta("strafe_side", 1.0))
			var reposition_timer := float(enemy.get_meta("reposition_timer", 0.0)) - delta
			if reposition_timer <= 0.0:
				reposition_timer = ai_profile.reposition_interval
				strafe_side = -strafe_side
			enemy.set_meta("reposition_timer", reposition_timer)
			enemy.set_meta("strafe_side", strafe_side)
			movement_goal = ai_profile.get_movement_direction(desired_direction, distance, strafe_side)
			if distance >= ai_profile.retreat_distance and distance <= ai_profile.preferred_distance:
				move_speed *= ai_profile.reposition_speed_factor
		var avoidance_direction = _get_enemy_avoidance_direction(enemy, movement_goal)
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
		# La distancia se recalcula tras mover (3D: la altura también cuenta):
		# separación/avoidance pueden sacar al enemigo del rango este mismo
		# frame, igual que ya hacían los aliados.
		if enemy.global_position.distance_to(target.global_position) <= float(enemy.get_meta("attack_range", 2.3)) and float(enemy.get_meta("attack_cooldown", 0.0)) <= 0.0:
			game.call("_enemy_attack", enemy, target)

func try_start_pounce(enemy: CharacterBody3D, target: CharacterBody3D) -> bool:
	if enemy == null or target == null or not is_instance_valid(enemy) or not is_instance_valid(target):
		return false
	if not enemy.has_meta("pounce_profile"):
		return false
	var profile := enemy.get_meta("pounce_profile") as EnemyPounceProfile
	if profile == null or not bool(enemy.get_meta("alive", false)) or not bool(target.get_meta("alive", false)):
		return false
	if target.get_meta("downed", false) or target.get_meta("dead", false) or target.get_meta("pounced", false) or target.has_meta("pounce_reserved_by"):
		return false
	if not str(enemy.get_meta("pounce_state", "")).is_empty() or float(enemy.get_meta("pounce_cooldown", 0.0)) > 0.0:
		return false
	var to_target := target.global_position - enemy.global_position
	to_target.y = 0.0
	if to_target.length() > profile.pounce_range:
		return false
	if to_target.length_squared() < 0.01:
		to_target = -enemy.global_transform.basis.z
		to_target.y = 0.0
	enemy.set_meta("pounce_target", null)
	enemy.set_meta("pounce_direction", to_target.normalized())
	enemy.set_meta("pounce_state", "windup")
	enemy.set_meta("pounce_timer", profile.windup_duration)
	enemy.set_meta("pounce_tick_timer", profile.damage_tick_interval)
	enemy.set_meta("pounce_cooldown", profile.cooldown)
	enemy.velocity = Vector3.ZERO
	enemy.look_at(enemy.global_position + to_target, Vector3.UP)
	_set_enemy_color(enemy, Color(0.86, 0.62, 0.22))
	return true

func _update_enemy_pounce(enemy: CharacterBody3D, delta: float, profile: EnemyPounceProfile) -> void:
	var state := str(enemy.get_meta("pounce_state", ""))
	if state == "tear":
		var target: CharacterBody3D = null
		if enemy.has_meta("pounce_target"):
			target = enemy.get_meta("pounce_target") as CharacterBody3D
		if target == null or not is_instance_valid(target) or target.get_meta("dead", false):
			_release_enemy_pounce(enemy)
			return
		var anchor: Vector3 = target.get_meta("pounce_anchor", target.global_position)
		target.global_position = anchor
		target.velocity = Vector3.ZERO
		var rear_offset := target.global_transform.basis.z * 0.72
		enemy.global_position = target.global_position + rear_offset + Vector3.UP * 0.12
		enemy.velocity = Vector3.ZERO
		var tick_left := float(enemy.get_meta("pounce_tick_timer", 0.0)) - delta
		if tick_left <= 0.0:
			tick_left = profile.damage_tick_interval
			game.call("_apply_enemy_pounce_damage", enemy, target, profile.damage_per_tick)
		enemy.set_meta("pounce_tick_timer", tick_left)
		return

	var direction: Vector3 = enemy.get_meta("pounce_direction", Vector3.ZERO)
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		_release_enemy_pounce(enemy)
		return
	direction = direction.normalized()

	if state == "windup":
		enemy.look_at(enemy.global_position + direction, Vector3.UP)
		enemy.velocity.x = 0.0
		enemy.velocity.z = 0.0
		enemy.velocity.y -= 18.0 * delta
		if enemy.is_on_floor() and enemy.velocity.y < 0.0:
			enemy.velocity.y = 0.0
		enemy.move_and_slide()
		var windup_left := float(enemy.get_meta("pounce_timer", 0.0)) - delta
		enemy.set_meta("pounce_timer", windup_left)
		if windup_left <= 0.0:
			enemy.set_meta("pounce_state", "leap")
			enemy.set_meta("pounce_timer", profile.leap_duration)
		return

	if state == "leap":
		enemy.look_at(enemy.global_position + direction, Vector3.UP)
		var previous_position := enemy.global_position
		enemy.velocity.x = direction.x * profile.leap_speed
		enemy.velocity.z = direction.z * profile.leap_speed
		if enemy.is_on_floor():
			enemy.velocity.y = 2.8
		enemy.velocity.y -= 18.0 * delta
		enemy.move_and_slide()
		var target := _first_pounce_target_on_segment(
			enemy,
			previous_position,
			enemy.global_position,
			profile.grab_distance
		)
		if target != null:
			enemy.set_meta("pounce_target", target)
			_latch_enemy_pounce(enemy, target, profile)
			return
		var leap_left := float(enemy.get_meta("pounce_timer", 0.0)) - delta
		enemy.set_meta("pounce_timer", leap_left)
		if leap_left <= 0.0:
			_release_enemy_pounce(enemy)

func _first_pounce_target_on_segment(
	enemy: CharacterBody3D,
	segment_start: Vector3,
	segment_end: Vector3,
	hit_radius: float
) -> CharacterBody3D:
	var segment := segment_end - segment_start
	var segment_length_squared := segment.length_squared()
	if segment_length_squared < 0.0001:
		return null
	var first_target: CharacterBody3D = null
	var first_progress := INF
	for actor in _party_actors():
		if actor == null or actor == enemy or not is_instance_valid(actor) or not actor.is_inside_tree():
			continue
		if not bool(actor.get_meta("alive", false)) or actor.get_meta("downed", false) or actor.get_meta("dead", false):
			continue
		if actor.get_meta("pounced", false) or actor.has_meta("pounce_reserved_by"):
			continue
		var progress := clampf((actor.global_position - segment_start).dot(segment) / segment_length_squared, 0.0, 1.0)
		var closest_point := segment_start + segment * progress
		if closest_point.distance_squared_to(actor.global_position) > hit_radius * hit_radius:
			continue
		if progress < first_progress:
			first_progress = progress
			first_target = actor
	return first_target

func _latch_enemy_pounce(enemy: CharacterBody3D, target: CharacterBody3D, profile: EnemyPounceProfile) -> void:
	enemy.set_meta("pounce_state", "tear")
	enemy.set_meta("pounce_tick_timer", profile.damage_tick_interval)
	enemy.velocity = Vector3.ZERO
	target.set_meta("pounced", true)
	target.set_meta("pounced_by", enemy)
	target.set_meta("pounce_anchor", target.global_position)
	target.set_meta("blocking", false)
	if target == game.get("player"):
		game.set("player_blocking", false)
	_apply_pounce_area_knockback(target, profile)

func _apply_pounce_area_knockback(victim: CharacterBody3D, profile: EnemyPounceProfile) -> void:
	for actor in _party_actors():
		if actor == null or actor == victim or not is_instance_valid(actor) or not actor.is_inside_tree():
			continue
		if not bool(actor.get_meta("alive", false)) or actor.get_meta("downed", false) or actor.get_meta("dead", false):
			continue
		if actor.get_meta("pounced", false):
			continue
		var direction: Vector3 = actor.global_position - victim.global_position
		direction.y = 0.0
		var distance: float = direction.length()
		if distance <= 0.001 or distance > profile.knockback_radius:
			continue
		game.call("_apply_pounce_knockback", actor, direction / distance, profile.knockback_strength)

func _release_enemy_pounce(enemy: CharacterBody3D) -> void:
	var target: CharacterBody3D = null
	if enemy.has_meta("pounce_target"):
		target = enemy.get_meta("pounce_target") as CharacterBody3D
	if target != null and is_instance_valid(target) and target.has_meta("pounced_by") and target.get_meta("pounced_by") == enemy:
		target.set_meta("pounced", false)
		target.remove_meta("pounced_by")
		target.remove_meta("pounce_anchor")
	enemy.set_meta("pounce_state", "")
	enemy.set_meta("pounce_target", null)
	enemy.set_meta("pounce_direction", Vector3.ZERO)
	enemy.set_meta("pounce_timer", 0.0)
	enemy.set_meta("pounce_tick_timer", 0.0)
	if bool(enemy.get_meta("alive", false)):
		_set_enemy_color(enemy, enemy.get_meta("body_color", Color.WHITE))

func interrupt_pounce(enemy: CharacterBody3D) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if not enemy.has_meta("pounce_state"):
		return
	if str(enemy.get_meta("pounce_state", "")).is_empty():
		return
	var profile: EnemyPounceProfile = null
	if enemy.has_meta("pounce_profile"):
		profile = enemy.get_meta("pounce_profile") as EnemyPounceProfile
	if profile != null:
		enemy.set_meta("pounce_cooldown", profile.cooldown)
	_release_enemy_pounce(enemy)

func apply_pounce_snapshot(enemy: CharacterBody3D, state: String) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if str(enemy.get_meta("network_pounce_state", "")) == state:
		return
	enemy.set_meta("network_pounce_state", state)
	if state == "windup":
		_set_enemy_color(enemy, Color(0.86, 0.62, 0.22))
	elif state in ["leap", "tear"]:
		_set_enemy_color(enemy, Color(0.82, 0.2, 0.16))
	else:
		_set_enemy_color(enemy, enemy.get_meta("body_color", Color.WHITE))

func apply_push(enemy: CharacterBody3D, direction: Vector3, strength: float, stagger_duration: float) -> void:
	if enemy == null or not is_instance_valid(enemy) or not bool(enemy.get_meta("alive", false)):
		return
	interrupt_pounce(enemy)
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.0001:
		flat_direction = Vector3.BACK
	flat_direction = flat_direction.normalized()
	enemy.velocity.x = flat_direction.x * strength
	enemy.velocity.z = flat_direction.z * strength
	enemy.velocity.y = maxf(enemy.velocity.y, 1.0)
	enemy.set_meta("stagger_timer", maxf(float(enemy.get_meta("stagger_timer", 0.0)), stagger_duration))

## Elige primero al más cercano que siga de pie; solo si no queda ninguno se
## vuelve hacia un derribado.
func _get_enemy_target(enemy: CharacterBody3D, actors: Array) -> CharacterBody3D:
	var pounce_profile: EnemyPounceProfile = null
	if enemy.has_meta("pounce_profile"):
		pounce_profile = enemy.get_meta("pounce_profile") as EnemyPounceProfile
	if pounce_profile != null:
		return _get_hunter_target(enemy, actors)
	var senses = _senses.get(enemy.get_instance_id())
	var standing_target: CharacterBody3D = null
	var standing_distance := INF
	var downed_target: CharacterBody3D = null
	var downed_distance := INF
	for actor in actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if senses != null and not senses.knows(actor):
			continue
		var distance := enemy.global_position.distance_to(actor.global_position)
		if actor.get_meta("downed", false):
			if distance < downed_distance:
				downed_distance = distance
				downed_target = actor
		elif distance < standing_distance:
			standing_distance = distance
			standing_target = actor
	return standing_target if standing_target != null else downed_target

func _get_hunter_target(enemy: CharacterBody3D, actors: Array) -> CharacterBody3D:
	var senses = _senses.get(enemy.get_instance_id())
	var standing_target: CharacterBody3D = null
	var standing_score := -INF
	var downed_target: CharacterBody3D = null
	var downed_score := -INF
	for actor in actors:
		if actor == null or not is_instance_valid(actor) or actor.get_meta("dead", false):
			continue
		if senses != null and not senses.knows(actor):
			continue
		var nearest_party_distance := INF
		for other in actors:
			if other == actor or other == null or not is_instance_valid(other):
				continue
			if other.get_meta("downed", false) or other.get_meta("dead", false):
				continue
			nearest_party_distance = minf(nearest_party_distance, actor.global_position.distance_to(other.global_position))
		if is_inf(nearest_party_distance):
			nearest_party_distance = 0.0
		var enemy_distance := enemy.global_position.distance_to(actor.global_position)
		var score := nearest_party_distance * 0.75 - enemy_distance * 0.25
		if actor.get_meta("downed", false):
			if score > downed_score:
				downed_score = score
				downed_target = actor
		elif score > standing_score:
			standing_score = score
			standing_target = actor
	return standing_target if standing_target != null else downed_target

## El conocimiento es por enemigo; el estado por jugador se deriva contando
## cuántos enemigos vivos lo conocen (oculto, encontrado o buscado).
func _update_enemy_knowledge(delta: float, actors: Array, noise_events: Array) -> void:
	for key in _senses.keys():
		if instance_from_id(key) == null:
			_senses.erase(key)
	if actors.is_empty():
		return
	var space_state := game.get_world_3d().direct_space_state
	var enemies: Array = game.get("enemies")
	var fresh: Array = []
	for enemy in enemies:
		if not _is_alive_enemy(enemy):
			continue
		var senses = _senses.get(enemy.get_instance_id())
		if senses == null:
			continue
		for actor in senses.perceive(enemy, actors, noise_events, space_state, delta):
			fresh.append([enemy, actor])
	for pair in fresh:
		_spread_shout(pair[0], pair[1], enemies)
	for actor in actors:
		_update_searched(actor, enemies)

func _spread_shout(source_enemy: CharacterBody3D, actor: CharacterBody3D, enemies: Array) -> void:
	var source_senses = _senses.get(source_enemy.get_instance_id())
	if source_senses == null:
		return
	for other in enemies:
		if other == source_enemy or not _is_alive_enemy(other):
			continue
		var other_senses = _senses.get(other.get_instance_id())
		if other_senses == null:
			continue
		if other.global_position.distance_to(source_enemy.global_position) <= source_senses.shout_radius:
			other_senses.know(actor)

func _update_searched(actor: CharacterBody3D, enemies: Array) -> void:
	var key := actor.get_instance_id()
	var alive := 0
	var knowers := 0
	for enemy in enemies:
		if not _is_alive_enemy(enemy):
			continue
		alive += 1
		var senses = _senses.get(enemy.get_instance_id())
		if senses != null and senses.knows(actor):
			knowers += 1
	if alive == 0 or knowers < mini(SEARCHED_MIN_KNOWERS, alive):
		_searched.erase(key)
		return
	if _searched.has(key):
		return
	# De flanco: al cruzar el umbral todos conocen al actor una vez. El
	# conocimiento sigue decayendo, así que romper el contacto permite huir.
	_searched[key] = true
	for enemy in enemies:
		if not _is_alive_enemy(enemy):
			continue
		var senses = _senses.get(enemy.get_instance_id())
		if senses != null:
			senses.know(actor)

func get_actor_awareness(actor: CharacterBody3D) -> int:
	var enemies: Array = game.get("enemies")
	var alive := 0
	var knowers := 0
	for enemy in enemies:
		if not _is_alive_enemy(enemy):
			continue
		alive += 1
		var senses = _senses.get(enemy.get_instance_id())
		if senses != null and senses.knows(actor):
			knowers += 1
	if knowers == 0:
		return AWARENESS_HIDDEN
	if knowers >= mini(SEARCHED_MIN_KNOWERS, alive):
		return AWARENESS_SEARCHED
	return AWARENESS_FOUND

func describe_awareness() -> String:
	var parts: Array[String] = []
	for actor in _party_actors():
		parts.append("%s=%s" % [actor.name, AWARENESS_LABELS[get_actor_awareness(actor)]])
	return "awareness: " + ", ".join(parts)

func _consume_noise() -> Array:
	if noise_system == null:
		return []
	return noise_system.consume()

## Actores del grupo que los enemigos pueden detectar y atacar. Incluye a los
## derribados: siguen siendo golpeables, pero la elección de objetivo prefiere a
## los que están de pie.
func _party_actors() -> Array:
	var actors: Array = []
	var player = game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player) and not player.get_meta("dead", false):
		actors.append(player)
	for ally in game.get("allied_bots") as Array:
		if ally == null or not is_instance_valid(ally) or ally.get_meta("dead", false):
			continue
		actors.append(ally)
	return actors

func _is_alive_enemy(enemy) -> bool:
	return (
		enemy != null and is_instance_valid(enemy)
		and enemy.has_meta("alive") and bool(enemy.get_meta("alive", false))
	)

func _idle_enemy(enemy: CharacterBody3D, delta: float) -> void:
	enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 0.9)
	enemy.velocity.z = move_toward(enemy.velocity.z, 0.0, 0.9)
	enemy.velocity.y -= 18.0 * delta
	if enemy.is_on_floor() and enemy.velocity.y < 0.0:
		enemy.velocity.y = 0.0
	enemy.move_and_slide()

## Los sentidos vienen de la definición del enemigo.
func _add_senses(enemy: CharacterBody3D, definition: EnemyDefinition, knows_party: bool) -> void:
	var senses = EnemySensesScript.new()
	senses.setup({
		"sight_range": definition.sight_range,
		"sight_angle_deg": definition.sight_angle_deg,
		"hearing_acuity": definition.hearing_acuity,
		"shout_radius": definition.shout_radius,
		"forget_time": definition.forget_time,
	})
	if knows_party:
		for actor in _party_actors():
			senses.know(actor)
	_senses[enemy.get_instance_id()] = senses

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
	var stagger_timer := maxf(0.0, float(boss_enemy.get_meta("stagger_timer", 0.0)) - delta)
	boss_enemy.set_meta("stagger_timer", stagger_timer)
	if stagger_timer > 0.0:
		boss_enemy.velocity.y -= 18.0 * delta
		if boss_enemy.is_on_floor() and boss_enemy.velocity.y < 0.0:
			boss_enemy.velocity.y = 0.0
		boss_enemy.move_and_slide()
		return
	if _slow_factor(boss_enemy) <= 0.01:
		boss_enemy.velocity.x = move_toward(boss_enemy.velocity.x, 0.0, 4.0)
		boss_enemy.velocity.z = move_toward(boss_enemy.velocity.z, 0.0, 4.0)
		boss_enemy.velocity.y -= 18.0 * delta
		if boss_enemy.is_on_floor() and boss_enemy.velocity.y < 0.0:
			boss_enemy.velocity.y = 0.0
		boss_enemy.move_and_slide()
		return
	var target: CharacterBody3D = null
	var target_distance := INF
	var downed_target: CharacterBody3D = null
	var downed_distance := INF
	for candidate in _party_actors():
		var distance_to_candidate: float = boss_enemy.global_position.distance_to(candidate.global_position)
		if candidate.get_meta("downed", false):
			if distance_to_candidate < downed_distance:
				downed_distance = distance_to_candidate
				downed_target = candidate
		elif distance_to_candidate < target_distance:
			target_distance = distance_to_candidate
			target = candidate
	if target == null:
		target = downed_target
	if target == null:
		return
	var delta_to_target = target.global_position - boss_enemy.global_position
	delta_to_target.y = 0.0
	var distance = delta_to_target.length()
	var boss_attack_timer = max(0.0, float(game.get("boss_attack_timer")) - delta)
	game.set("boss_attack_timer", boss_attack_timer)
	boss_enemy.look_at(target.global_position, Vector3.UP)
	if distance > 3.5:
		var move_speed = float(boss_enemy.get_meta("move_speed", 1.7)) * _slow_factor(boss_enemy)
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
	# Igual que en los aliados: el alcance (3D) se mide tras el desplazamiento.
	if boss_enemy.global_position.distance_to(target.global_position) <= 4.4 and boss_attack_timer <= 0.0:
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
