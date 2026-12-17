class_name EnemyAttacks
extends RefCounted

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func enemy_attack(enemy: CharacterBody3D, target: CharacterBody3D = null) -> void:
	if bool(game.get("victory")) or bool(game.get("defeat")):
		return
	var player := game.get("player") as CharacterBody3D
	if target == null:
		target = player
	if target == null:
		return
	if target.get_meta("dead", false):
		return
	var is_ranged_attack := str(enemy.get_meta("attack_mode", "melee")) != "melee"
	if not is_ranged_attack and not enemy.get_meta("boss", false):
		# Guarda de ejecución: ningún melee golpea más allá del alcance de su arma
		# (distancia 3D: la altura también cuenta; el jefe usa su umbral de 4,4 en la IA).
		if enemy.global_position.distance_to(target.global_position) > float(enemy.get_meta("attack_range", 2.3)):
			return
	# El ataque consume el cooldown del enemigo, también si lo paran o lo bloquean.
	enemy.set_meta("attack_cooldown", 1.0 / maxf(0.25, float(enemy.get_meta("attack_speed", 1.0))))
	if is_ranged_attack:
		fire_enemy_projectile(enemy, target)
		return

	_show_attack_arc(enemy, target)

	if target == player:
		var attack_direction := str(game.call("_relative_hit_direction", enemy, player))
		if float(game.get("player_parry_timer")) > 0.0 and not player.get_meta("downed", false) and attack_direction == "Frontal":
			var damage_to_enemy = 6.0
			if enemy.get_meta("boss", false):
				damage_to_enemy = 20.0
			var next_health = float(enemy.get_meta("health", 12.0)) - damage_to_enemy
			enemy.set_meta("health", next_health)
			enemy.set_meta("defeated_by_player", next_health <= 0.0)
			game.set("enemy_stagger_timer", 0.7)
			game.set("player_parry_timer", 0.0)
			var status_label := game.get("status_label") as Label
			if status_label != null:
				status_label.text = tr("UI_PERFECT_PARRY")
			if next_health <= 0.0:
				game.call("_kill_enemy", enemy, true)
			return

		var incoming_damage_to_player: float = float(enemy.get_meta("damage", 8.0)) * float(game.call("_damage_multiplier_for_direction", attack_direction))
		if enemy.get_meta("boss", false):
			var pattern = enemy.get_meta("attack_pattern", "slam")
			var boss_status := game.get("status_label") as Label
			if pattern == "charge":
				incoming_damage_to_player *= 1.35
				if boss_status != null:
					boss_status.text = tr("UI_GHAROK_CHARGE_ATTACK")
			elif pattern == "sweep":
				incoming_damage_to_player *= 1.2
				if boss_status != null:
					boss_status.text = tr("UI_GHAROK_SWEEP_ATTACK")
			else:
				if boss_status != null:
					boss_status.text = tr("UI_GHAROK_SLAM_ATTACK")
			incoming_damage_to_player *= 1.4
		var equipment = game.get("equipment")
		if equipment != null:
			equipment.call("degrade_equipped_armor")
		game.call("_apply_enemy_damage_to_player", enemy, player, incoming_damage_to_player, attack_direction)
		return

	var target_attack_direction := str(game.call("_relative_hit_direction", enemy, target))
	var incoming_damage_to_target: float = float(enemy.get_meta("damage", 8.0)) * float(game.call("_damage_multiplier_for_direction", target_attack_direction))
	if target.get_meta("ally", false):
		game.call("_apply_enemy_damage_to_actor", enemy, target, incoming_damage_to_target, target_attack_direction)
	else:
		var target_health = float(target.get_meta("health", 100.0)) - incoming_damage_to_target
		target.set_meta("health", target_health)
		if target_health <= 0.0:
			target.set_meta("alive", false)
			target.visible = false
			target.position.y = -100.0

func apply_pounce_damage(enemy: CharacterBody3D, target: CharacterBody3D, damage: float) -> void:
	if not bool(game.call("_simulates_enemies")) or enemy == null or target == null:
		return
	if not is_instance_valid(enemy) or not is_instance_valid(target):
		return
	if not bool(enemy.get_meta("alive", false)) or bool(target.get_meta("dead", false)):
		return
	var direction := str(game.call("_relative_hit_direction", enemy, target))
	game.call("_apply_enemy_damage_to_actor", enemy, target, maxf(0.0, damage), direction)
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr("UI_WOLF_PINNING")

func apply_pounce_knockback(actor: CharacterBody3D, direction: Vector3, strength: float) -> void:
	if actor == null or not is_instance_valid(actor) or actor.get_meta("dead", false) or actor.get_meta("downed", false):
		return
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.0001:
		return
	flat_direction = flat_direction.normalized()
	if bool(game.call("_is_network_game")) and bool(game.call("_is_network_server")) and bool(actor.get_meta("network_player", false)):
		var peer_id := int(actor.get_meta("peer_id", -1))
		if peer_id > 1:
			game.call("_rpc_pounce_knockback", peer_id, flat_direction, strength)
		return
	queue_pounce_knockback(actor, flat_direction * strength)

func queue_pounce_knockback(actor: CharacterBody3D, velocity: Vector3) -> void:
	var current: Vector3 = actor.get_meta("pounce_knockback_velocity", Vector3.ZERO)
	actor.set_meta("pounce_knockback_velocity", current + velocity)

func consume_pounce_knockback(actor: CharacterBody3D, delta: float) -> Vector3:
	var velocity: Vector3 = actor.get_meta("pounce_knockback_velocity", Vector3.ZERO)
	if velocity.length_squared() <= 0.0001:
		actor.set_meta("pounce_knockback_velocity", Vector3.ZERO)
		return Vector3.ZERO
	actor.set_meta("pounce_knockback_velocity", velocity.move_toward(Vector3.ZERO, 18.0 * delta))
	return velocity

## Dispara el arma a distancia del enemigo. El daño se resuelve al impactar, así
## que el jugador puede esquivar la flecha moviéndose.
func fire_enemy_projectile(enemy: CharacterBody3D, target: CharacterBody3D) -> void:
	var color: Color = enemy.get_meta("attack_color", Color.WHITE)
	var speed := maxf(1.0, float(enemy.get_meta("projectile_speed", 22.0)))
	var max_distance := maxf(1.0, float(enemy.get_meta("attack_range", 12.0)))
	var damage := float(enemy.get_meta("damage", 8.0))
	var damage_type := str(enemy.get_meta("damage_type", "piercing"))
	var on_hit := Callable(game, "_on_enemy_projectile_hit").bind(enemy, damage, damage_type)
	game.call("_spawn_projectile", enemy, target.global_position, color, speed, max_distance, on_hit)
	game.call("_broadcast_projectile_visual", enemy.global_position, target.global_position, color, speed, max_distance)

## Dispara el arma a distancia de un bot aliado; el daño se resuelve al impactar.
func fire_ally_projectile(ally: CharacterBody3D, target: CharacterBody3D, damage: float, damage_type_id: String, color: Color, speed: float, max_distance: float, is_magic: bool = false) -> void:
	var on_hit := Callable(game, "_on_party_projectile_hit").bind(damage, damage_type_id, true, true, ally, is_magic)
	game.call("_spawn_projectile", ally, target.global_position, color, maxf(1.0, speed), maxf(1.0, max_distance), on_hit)
	game.call("_broadcast_projectile_visual", ally.global_position, target.global_position, color, speed, max_distance)

## Muestra el cono melee del enemigo al golpear (el jefe usa su umbral de 4,4).
func _show_attack_arc(enemy: CharacterBody3D, target: CharacterBody3D) -> void:
	var visuals = game.get("game_visuals")
	if visuals == null:
		return
	var reach := 4.4 if enemy.get_meta("boss", false) else float(enemy.get_meta("attack_range", 2.3))
	visuals.call("show_attack_arc", game, enemy, target.global_position - enemy.global_position, reach, _enemy_melee_arc_degrees(enemy))

func _enemy_melee_arc_degrees(enemy: CharacterBody3D) -> float:
	var equipped_value = enemy.get_meta("enemy_equipped", {})
	if equipped_value is Dictionary:
		for item_value in (equipped_value as Dictionary).values():
			var item := item_value as ItemInstance
			if item != null and item.get_item_type() == ItemDefinition.TYPE_WEAPON:
				return item.get_attack_arc()
	return 90.0

## Construye y aplica el daño enemigo al jugador local (o a su réplica remota).
func apply_enemy_damage_to_player(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	if enemy == null or target == null:
		return
	var player := game.get("player") as CharacterBody3D
	if target != player:
		apply_enemy_damage_to_actor(enemy, target, raw_damage, direction)
		return
	var context := DamageContext.new()
	context.source = enemy
	context.target = player
	context.raw_damage = raw_damage
	context.damage_type_id = str(enemy.get_meta("damage_type", "slashing"))
	context.direction = direction
	var result := game.call("_apply_damage_context", context) as DamageResult
	game.call("_apply_damage_result", player, result)
	if not result.parried and not result.blocked and result.final_damage > 0.0:
		if not enemy.get_meta("boss", false):
			var status_label := game.get("status_label") as Label
			if status_label != null:
				status_label.text = tr("UI_DAMAGE_RECEIVED_DIRECTION") % tr(str(game.call("_hit_direction_key", direction)))

## Construye y aplica el daño enemigo a cualquier actor (bots, remotos, enemigos).
func apply_enemy_damage_to_actor(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	if enemy == null or target == null:
		return
	var context := DamageContext.new()
	context.source = enemy
	context.target = target
	context.raw_damage = raw_damage
	context.damage_type_id = str(enemy.get_meta("damage_type", "slashing"))
	context.direction = direction
	var result := game.call("_apply_damage_context", context) as DamageResult
	game.call("_apply_damage_result", target, result)

## Enemigos que caen al vacío: cuentan como baja (o derrota del jefe) sin botín.
func handle_fallen_enemies() -> void:
	var enemies: Array[CharacterBody3D] = game.get("enemies")
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.global_position.y < -10.0:
			if enemy.has_meta("alive") and enemy.get_meta("alive", false):
				if enemy.get_meta("boss", false):
					enemy.set_meta("defeated_by_player", true)
					enemy.set_meta("fell", true)
				else:
					game.set("enemies_killed", int(game.get("enemies_killed")) + 1)
					game.set("wave_kills", int(game.get("wave_kills")) + 1)
			enemy.set_meta("alive", false)
			enemy.visible = false
			enemy.position.y = -100.0

			# El jefe caído al vacío cuenta como derrotado, pero conservamos la
			# referencia para que no se vuelva a invocar en el siguiente frame.
			if game.get("boss_enemy") == enemy and not bool(game.get("boss_defeated")):
				var flow = game.get("mission_flow")
				if flow != null:
					flow.call("mark_boss_defeated", enemy)
