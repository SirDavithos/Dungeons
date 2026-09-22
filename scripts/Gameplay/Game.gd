class_name Game
extends Node3D

@onready var camera_3d: Camera3D = $Camera3D

const MISSION_TIME_LIMIT: float = 60.0
const MISSION_KILL_TARGET: int = 10
const CAMERA_OFFSET: Vector3 = Vector3(2.6, 6.0, 2.6)
const TOTAL_WAVES: int = 3
const FIRST_WAVE_SIZE: int = 6
const BRUTE_HEALTH_MULTIPLIER: float = 2.4

@onready var world_label: Label3D = $Label3D

var player: CharacterBody3D
var enemies: Array[CharacterBody3D] = []
var allied_bots: Array[CharacterBody3D] = []
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_attack_power: float = 8.0
var player_move_speed: float = 5.5
var player_block_multiplier: float = 0.2
var player_attack_cooldown: float = 0.0
var enemy_attack_timer: float = 0.0
var boss_attack_timer: float = 0.0
var player_parry_timer: float = 0.0
var enemy_stagger_timer: float = 0.0
var player_blocking: bool = false
var victory: bool = false
var defeat: bool = false
var mission_timer: float = 0.0
var enemies_killed: int = 0
var current_wave: int = 1
var wave_total: int = FIRST_WAVE_SIZE
var wave_kills: int = 0
var mission_total_waves: int = TOTAL_WAVES
var health_orbs: Array = []
var wave_transition_timer: float = 0.0
var wave_transition_active: bool = false
var current_mission_name: String = "La caída del bastión"
var current_mission_id: String = "bastion"
var goal_marker: MeshInstance3D
var goal_position: Vector3 = Vector3(0.0, 1.2, -18.0)
var goal_reached: bool = false
var boss_enemy: CharacterBody3D
var boss_spawner_active: bool = false

var hud_canvas: CanvasLayer
var player_health_bar: ProgressBar
var enemy_health_bar: ProgressBar
var objective_label: Label
var status_label: Label
var result_panel: PanelContainer
var result_label: Label
var return_button: Button
var hit_indicator: Label3D
var wall_targets: Array = []
var wall_base_alpha: Dictionary = {}
var player_health_value_label: Label
var enemy_health_value_label: Label

func _ready() -> void:
	var scene_name = String(name)
	var game_state = get_node_or_null("/root/GameState")
	if scene_name == "GharokLevel":
		current_mission_id = "gharok"
		current_mission_name = "Minas de Gharok"
		_play_level_music("res://extras/music/th06_08.wav")
	elif scene_name == "BastionLevel":
		current_mission_id = "bastion"
		current_mission_name = "La caída del bastión"
		_play_level_music("res://extras/music/th06_06.wav")
	elif scene_name == "TempleLevel":
		current_mission_id = "temple"
		current_mission_name = "Pirámide del ritual"
		_play_level_music("res://extras/music/th06_12.wav")
	elif game_state != null:
		current_mission_id = game_state.selected_mission_id if game_state.selected_mission_id != "" else current_mission_id
		if game_state.selected_mission_name != "":
			current_mission_name = game_state.selected_mission_name
	mission_total_waves = 4 if current_mission_id == "temple" else TOTAL_WAVES

func _play_level_music(path: String) -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music(path)
	if world_label == null:
		world_label = Label3D.new()
		world_label.position = Vector3(0.0, 5.0, 0.0)
		world_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world_label.font_size = 64
		add_child(world_label)
	_setup_level_geometry()
	_apply_selected_character_stats()
	_spawn_player()
	_spawn_lobby_bots()
	if current_mission_id != "temple":
		_start_wave()
	_register_occlusion_walls()
	_create_hud()
	_update_hud()
	world_label.text = current_mission_name + " - Oleada 1"
	camera_3d.position = player.position + CAMERA_OFFSET
	camera_3d.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _process(delta: float) -> void:
	if player == null:
		return

	mission_timer += delta
	player_attack_cooldown = max(0.0, player_attack_cooldown - delta)
	player_parry_timer = max(0.0, player_parry_timer - delta)
	enemy_attack_timer = max(0.0, enemy_attack_timer - delta)
	enemy_stagger_timer = max(0.0, enemy_stagger_timer - delta)
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally):
			var ally_cooldown = float(ally.get_meta("attack_cooldown", 0.0))
			ally.set_meta("attack_cooldown", max(0.0, ally_cooldown - delta))
			if ally.has_meta("blocking"):
				ally.set_meta("blocking", bool(ally.get_meta("blocking", false)))

	if current_mission_id == "gharok":
		_update_gharok_objective()
	_handle_fallen_entities()
	_handle_health_orbs()
	
	if wave_transition_active:
		wave_transition_timer -= delta
		if wave_transition_timer <= 0.0:
			wave_transition_active = false
			if current_wave >= _get_total_waves_for_mission():
				victory = true
				world_label.text = "Misión completada"
				status_label.text = "Misión completada"
				_result_message("Misión completada")
			else:
				current_wave += 1
				_start_wave()
		_update_wall_occlusion()
		_follow_camera()
		_update_hud()
		return

	if not victory and not defeat:
		_handle_player_input(delta)
		_handle_allied_ai(delta)
		_update_player_visual_state()
		_handle_enemy_ai(delta)
		_check_mission_end()
	else:
		_update_player_visual_state()
	_update_wall_occlusion()
	_follow_camera()
	_update_hud()

func _follow_camera() -> void:
	if camera_3d == null or player == null:
		return
	var desired_position = player.position + CAMERA_OFFSET
	camera_3d.position = camera_3d.position.lerp(desired_position, 0.12)
	camera_3d.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _get_selected_character_data() -> Dictionary:
	var game_state = get_node_or_null("/root/GameState")
	var manager = get_node_or_null("/root/CharacterManager")
	if game_state == null or manager == null:
		return {}
	if game_state.selected_character_slot >= 0:
		var slot_data = manager.get_character(game_state.selected_character_slot)
		if slot_data != null:
			return slot_data
	for index in range(manager.MAX_SLOTS):
		var slot_data = manager.get_character(index)
		if slot_data != null:
			return slot_data
	return {}

func _apply_selected_character_stats() -> void:
	var data = _get_selected_character_data()
	if data.is_empty():
		return
	var max_health_value = float(data.get("max_health", 100))
	var power_value = float(data.get("power", 10))
	var agility_value = float(data.get("agility", 10))
	var resistance_value = float(data.get("resistance", 10))

	player_max_health = max_health_value
	player_health = clamp(float(data.get("health", max_health_value)), 0.0, player_max_health)
	player_attack_power = 6.0 + (power_value * 0.8)
	player_move_speed = 4.4 + (agility_value * 0.15)
	player_block_multiplier = max(0.15, 0.45 - (resistance_value * 0.02))

func _get_total_waves_for_mission() -> int:
	if current_mission_id == "temple":
		return max(4, mission_total_waves)
	return TOTAL_WAVES

func _handle_player_input(delta: float) -> void:
	if Input.is_action_just_pressed("attack_primary"):
		_perform_attack()
	if Input.is_action_just_pressed("defend_parry"):
		_start_parry()
	if Input.is_action_just_pressed("jump") and player.is_on_floor():
		player.velocity.y = 6.2

	var block_pressed = Input.is_action_pressed("defend_parry") and not victory and not defeat
	if player_parry_timer > 0.0:
		player_blocking = false
	else:
		player_blocking = block_pressed

	player.velocity.y -= 18.0 * delta
	if player.is_on_floor() and player.velocity.y < 0.0:
		player.velocity.y = 0.0

	var move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = Vector3(move_input.x, 0.0, move_input.y)
	var active_speed = player_move_speed * (0.55 if player_blocking else 1.0)
	if direction.length() > 0.01:
		player.velocity.x = direction.x * active_speed
		player.velocity.z = direction.z * active_speed
		player.look_at(player.global_position + direction, Vector3.UP)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 10.0)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 10.0)
	player.move_and_slide()

func _get_mouse_world_direction() -> Vector3:
	var viewport = get_viewport()
	var mouse_position = viewport.get_mouse_position()
	var camera = camera_3d
	if camera == null:
		return Vector3.FORWARD
	var ray_origin = camera.project_ray_origin(mouse_position)
	var ray_direction = camera.project_ray_normal(mouse_position)
	var plane_y = Plane(Vector3.UP, player.global_position.y)
	var hit_point = plane_y.intersects_ray(ray_origin, ray_direction)
	if hit_point == null:
		return (player.global_position - camera.global_position).normalized()
	var aim_direction = hit_point - player.global_position
	aim_direction.y = 0.0
	if aim_direction.length_squared() < 0.0001:
		return Vector3.FORWARD
	return aim_direction.normalized()

func _nearest_enemy() -> CharacterBody3D:
	var closest_enemy: CharacterBody3D = null
	var closest_distance: float = INF
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
			continue
		var distance = player.global_position.distance_to(enemy.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_enemy = enemy
	return closest_enemy

func _relative_hit_direction(attacker: CharacterBody3D, target: CharacterBody3D) -> String:
	if attacker == null or target == null:
		return "Frontal"
	var to_target = target.global_position - attacker.global_position
	if to_target.length_squared() < 0.0001:
		return "Frontal"
	var forward = -attacker.global_transform.basis.z.normalized()
	var direction = to_target.normalized()
	var dot = forward.dot(direction)
	if dot > 0.35:
		return "Frontal"
	if dot < -0.25:
		return "Trasero"
	return "Lateral"

func _damage_multiplier_for_direction(direction_name: String) -> float:
	match direction_name:
		"Frontal":
			return 1.0
		"Lateral":
			return 1.2
		"Trasero":
			return 1.6
		_:
			return 1.0

func _show_hit_indicator(enemy: CharacterBody3D, direction_name: String, damage: float) -> void:
	if hit_indicator == null:
		hit_indicator = Label3D.new()
		hit_indicator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hit_indicator.font_size = 28
		hit_indicator.position = Vector3(0, 2.5, 0)
		add_child(hit_indicator)
	hit_indicator.text = direction_name + " x%.1f" % damage
	hit_indicator.global_position = enemy.global_position + Vector3(0.0, 2.0, 0.0)
	hit_indicator.modulate = Color(1.0, 0.85, 0.2, 1.0)
	hit_indicator.visible = true
	var tween = create_tween()
	tween.tween_property(hit_indicator, "position:y", 3.4, 0.7)
	tween.tween_callback(func():
		hit_indicator.visible = false
	)

func _perform_attack() -> void:
	if player_attack_cooldown > 0.0 or victory or defeat:
		return
	var target = _nearest_enemy()
	if target == null:
		status_label.text = "Sin objetivos"
		return
	if player.global_position.distance_to(target.global_position) > 2.8:
		status_label.text = "Fuera de rango"
		return

	var aim_direction = _get_mouse_world_direction()
	var aim_to_target = (target.global_position - player.global_position)
	aim_to_target.y = 0.0
	var dot = aim_direction.dot(aim_to_target.normalized())
	var hit_direction = "Frontal"
	if dot > 0.35:
		hit_direction = "Frontal"
	elif dot < -0.25:
		hit_direction = "Trasero"
	else:
		hit_direction = "Lateral"
	var damage = player_attack_power * _damage_multiplier_for_direction(hit_direction)
	var health = float(target.get_meta("health", 12.0)) - damage
	target.set_meta("health", health)
	_show_hit_indicator(target, hit_direction, damage)
	player_attack_cooldown = 0.45
	status_label.text = "Golpe %s" % hit_direction
	if health <= 0.0:
		target.set_meta("alive", false)
		target.visible = false
		target.position.y = -100.0
		enemies_killed += 1
		wave_kills += 1
		status_label.text = "Invasor caído"
		if boss_enemy == target:
			boss_enemy.set_meta("alive", false)
			# Forzamos la llamada inmediata para asegurar que el panel se abra en el mismo frame
			_check_mission_end()


func _start_parry() -> void:
	if victory or defeat:
		return
	player_parry_timer = 0.18
	player_blocking = false
	_update_player_visual_state()
	status_label.text = "Parry activo"

func _update_player_visual_state() -> void:
	if player == null:
		return
	var base_color = Color(0.2, 0.7, 1.0)
	var character_data = _get_selected_character_data()
	if not character_data.is_empty() and character_data.has("color"):
		base_color = character_data["color"]
	var target_color = base_color
	if player_parry_timer > 0.0:
		target_color = base_color.lightened(0.25)
	elif player_blocking:
		target_color = base_color.darkened(0.35)
	for child in player.get_children():
		if child is MeshInstance3D:
			var mesh = child as MeshInstance3D
			if mesh.material_override is StandardMaterial3D:
				var material = mesh.material_override as StandardMaterial3D
				material.albedo_color = target_color
				material.emission_enabled = true
				material.emission = target_color

func _get_enemy_avoidance_direction(enemy: CharacterBody3D, desired_dir: Vector3) -> Vector3:
	if desired_dir.length_squared() < 0.0001:
		return Vector3.ZERO
	var samples: Array[Vector3] = [
		desired_dir,
		desired_dir.rotated(Vector3.UP, deg_to_rad(35.0)),
		desired_dir.rotated(Vector3.UP, deg_to_rad(-35.0)),
		Vector3(desired_dir.z, 0.0, -desired_dir.x).normalized(),
		Vector3(-desired_dir.z, 0.0, desired_dir.x).normalized(),
	]
	var space_state = get_world_3d().direct_space_state
	var best_direction = desired_dir
	for sample in samples:
		var target_point = enemy.global_position + sample * 1.8
		var query = PhysicsRayQueryParameters3D.create(enemy.global_position + Vector3(0.0, 0.5, 0.0), target_point + Vector3(0.0, 0.5, 0.0))
		query.exclude = [enemy.get_rid()]
		for ally in enemies:
			if ally != null and is_instance_valid(ally) and ally != enemy:
				query.exclude.append(ally.get_rid())
		var result = space_state.intersect_ray(query)
		if not result.has("collider"):
			best_direction = sample
			break
	return best_direction.normalized()

func _handle_allied_ai(_delta: float) -> void:
	if player == null:
		return
	for ally_index in range(allied_bots.size()):
		var ally = allied_bots[ally_index]
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		var attack_cooldown = float(ally.get_meta("attack_cooldown", 0.0))
		ally.set_meta("attack_cooldown", max(0.0, attack_cooldown - _delta))
		var follow_offset = Vector3(-1.4 + (ally_index * 0.7), 0.0, 1.2 + (ally_index % 2) * 0.8)
		var desired_position = player.global_position + follow_offset
		var to_target = desired_position - ally.global_position
		to_target.y = 0.0
		var move_speed = float(ally.get_meta("move_speed", 2.4))
		if to_target.length() > 0.5:
			var direction = to_target.normalized()
			ally.velocity.x = move_toward(ally.velocity.x, direction.x * move_speed, 0.9)
			ally.velocity.z = move_toward(ally.velocity.z, direction.z * move_speed, 0.9)
		else:
			ally.velocity.x = move_toward(ally.velocity.x, 0.0, 0.8)
			ally.velocity.z = move_toward(ally.velocity.z, 0.0, 0.8)
		ally.velocity.y -= 18.0 * _delta
		if ally.is_on_floor() and ally.velocity.y < 0.0:
			ally.velocity.y = 0.0
		ally.move_and_slide()
		var target_enemy: CharacterBody3D = null
		var nearest_dist = INF
		for enemy in enemies:
			if enemy == null or not is_instance_valid(enemy):
				continue
			if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
				continue
			var dist = ally.global_position.distance_to(enemy.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				target_enemy = enemy
		if target_enemy != null and nearest_dist <= 2.8:
			var to_enemy = target_enemy.global_position - ally.global_position
			to_enemy.y = 0.0
			if to_enemy.length() > 0.001:
				ally.look_at(target_enemy.global_position, Vector3.UP)
			if nearest_dist <= 1.8 and float(ally.get_meta("attack_cooldown", 0.0)) <= 0.0:
				var incoming = float(ally.get_meta("damage", 8.0))
				var target_health = float(target_enemy.get_meta("health", 12.0)) - incoming
				target_enemy.set_meta("health", target_health)
				ally.set_meta("attack_cooldown", 0.85)
				if target_health <= 0.0:
					target_enemy.set_meta("alive", false)
					target_enemy.set_meta("defeated_by_player", true)
					target_enemy.visible = false
					target_enemy.position.y = -100.0
					enemies_killed += 1
					wave_kills += 1
					if boss_enemy == target_enemy:
						boss_enemy = null
						boss_spawner_active = false
				else:
					if target_enemy.has_meta("blocker") and target_enemy.get_meta("blocker", false):
						ally.set_meta("blocking", true)
					else:
						ally.set_meta("blocking", false)
				if target_enemy.has_meta("blocking") and target_enemy.get_meta("blocking", false):
					ally.velocity.x = move_toward(ally.velocity.x, 0.0, 0.6)
					ally.velocity.z = move_toward(ally.velocity.z, 0.0, 0.6)
		else:
			ally.set_meta("blocking", false)
		_update_ally_health_bar(ally)

func _get_enemy_target(enemy: CharacterBody3D) -> CharacterBody3D:
	var selected_target: CharacterBody3D = player
	var selected_distance: float = INF
	if player != null:
		selected_distance = enemy.global_position.distance_to(player.global_position)
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		var dist = enemy.global_position.distance_to(ally.global_position)
		if dist < selected_distance:
			selected_distance = dist
			selected_target = ally
	return selected_target

func _handle_enemy_ai(_delta: float) -> void:
	if boss_enemy != null and is_instance_valid(boss_enemy):
		_boss_ai(_delta)
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy == boss_enemy:
			continue
		if not enemy.has_meta("alive") or not enemy.get_meta("alive", false):
			continue
		if enemy_stagger_timer > 0.0:
			enemy.velocity = Vector3.ZERO
			enemy.move_and_slide()
			continue

		var target = _get_enemy_target(enemy)
		var delta_to_target = target.global_position - enemy.global_position
		delta_to_target.y = 0.0
		var distance = delta_to_target.length()
		var desired_direction = Vector3.ZERO
		if distance > 0.01:
			desired_direction = delta_to_target.normalized()
		var avoidance_direction = _get_enemy_avoidance_direction(enemy, desired_direction)
		var separation = Vector3.ZERO
		for ally in enemies:
			if ally == null or not is_instance_valid(ally) or ally == enemy:
				continue
			if not ally.has_meta("alive") or not ally.get_meta("alive", false):
				continue
			var diff = enemy.global_position - ally.global_position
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
		enemy.velocity.y -= 18.0 * _delta
		if enemy.is_on_floor() and enemy.velocity.y < 0.0:
			enemy.velocity.y = 0.0
		enemy.look_at(target.global_position, Vector3.UP)
		enemy.move_and_slide()

		if distance <= 2.3 and enemy_attack_timer <= 0.0:
			_enemy_attack(enemy, target)

func _boss_ai(_delta: float) -> void:
	if boss_enemy == null or not is_instance_valid(boss_enemy):
		return
	if not boss_enemy.has_meta("alive") or not boss_enemy.get_meta("alive", false):
		return
	if enemy_stagger_timer > 0.0:
		boss_enemy.velocity = Vector3.ZERO
		boss_enemy.move_and_slide()
		return

	var target = player
	var target_distance = INF
	if player != null:
		target_distance = boss_enemy.global_position.distance_to(player.global_position)
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.has_meta("alive") or not ally.get_meta("alive", false):
			continue
		var dist = boss_enemy.global_position.distance_to(ally.global_position)
		if dist < target_distance:
			target_distance = dist
			target = ally
	var delta_to_target = target.global_position - boss_enemy.global_position
	delta_to_target.y = 0.0
	var distance = delta_to_target.length()
	boss_attack_timer = max(0.0, boss_attack_timer - _delta)
	boss_enemy.look_at(target.global_position, Vector3.UP)

	if distance > 3.5:
		var move_speed = float(boss_enemy.get_meta("move_speed", 1.7))
		var direction = delta_to_target.normalized()
		boss_enemy.velocity.x = move_toward(boss_enemy.velocity.x, direction.x * move_speed, 1.0)
		boss_enemy.velocity.z = move_toward(boss_enemy.velocity.z, direction.z * move_speed, 1.0)
	else:
		boss_enemy.velocity.x = move_toward(boss_enemy.velocity.x, 0.0, 1.4)
		boss_enemy.velocity.z = move_toward(boss_enemy.velocity.z, 0.0, 1.4)
	boss_enemy.velocity.y -= 18.0 * _delta
	if boss_enemy.is_on_floor() and boss_enemy.velocity.y < 0.0:
		boss_enemy.velocity.y = 0.0
	boss_enemy.move_and_slide()

	if distance <= 4.4 and boss_attack_timer <= 0.0:
		var pattern = "slam"
		if float(boss_enemy.get_meta("health", 180.0)) <= 80.0:
			pattern = "charge"
		elif float(boss_enemy.get_meta("health", 180.0)) <= 130.0:
			pattern = "sweep"
		boss_enemy.set_meta("attack_pattern", pattern)
		_enemy_attack(boss_enemy, target)
		boss_attack_timer = 1.8

func _enemy_attack(enemy: CharacterBody3D, target: CharacterBody3D = null) -> void:
	if victory or defeat:
		return
	if target == null:
		target = player
	if target == null:
		return

	if target == player:
		var attack_direction = _relative_hit_direction(enemy, player)
		if player_parry_timer > 0.0 and attack_direction == "Frontal":
			var damage_to_enemy = 6.0
			if enemy.get_meta("boss", false):
				damage_to_enemy = 20.0
			var next_health = float(enemy.get_meta("health", 12.0)) - damage_to_enemy
			enemy.set_meta("health", next_health)
			enemy.set_meta("defeated_by_player", next_health <= 0.0)
			enemy_stagger_timer = 0.7
			player_parry_timer = 0.0
			status_label.text = "Parry perfecto"
			if next_health <= 0.0:
				enemy.set_meta("alive", false)
				enemy.visible = false
				enemy.position.y = -100.0
				enemies_killed += 1
				wave_kills += 1
				status_label.text = "Invasor caído"
			return

		var incoming_damage_to_player: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(attack_direction)
		if enemy.get_meta("boss", false):
			var pattern = enemy.get_meta("attack_pattern", "slam")
			if pattern == "charge":
				incoming_damage_to_player *= 1.35
				status_label.text = "Gharok carga con un embate"
			elif pattern == "sweep":
				incoming_damage_to_player *= 1.2
				status_label.text = "Gharok golpea en abanico"
			else:
				status_label.text = "Gharok lanza un aplastamiento"
			incoming_damage_to_player *= 1.4
		if player_blocking and attack_direction == "Frontal":
			incoming_damage_to_player *= player_block_multiplier
			status_label.text = "Bloqueo"
		else:
			if not enemy.get_meta("boss", false):
				status_label.text = "Golpe recibido %s" % attack_direction

		player_health -= incoming_damage_to_player
		if player_health <= 0.0:
			defeat = true
			world_label.text = "Misión fallida"
			status_label.text = "Derrota"
			_result_message("Misión fallida")
			return
		enemy_attack_timer = 1.0
		return

	var target_attack_direction = _relative_hit_direction(enemy, target)
	var incoming_damage_to_target: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(target_attack_direction)
	var target_health = float(target.get_meta("health", 100.0)) - incoming_damage_to_target
	target.set_meta("health", target_health)
	if target_health <= 0.0:
		target.set_meta("alive", false)
		target.visible = false
		target.position.y = -100.0
	enemy_attack_timer = 1.0

func _check_mission_end() -> void:
	if victory or defeat or wave_transition_active:
		return
		
	# Regla exclusiva para las Minas de Gharok
	if current_mission_id == "gharok":
		if goal_reached and boss_enemy != null and is_instance_valid(boss_enemy):
			if not boss_enemy.get_meta("alive", false) and (boss_enemy.get_meta("defeated_by_player", true) or boss_enemy.get_meta("fell", false)):
				victory = true
				world_label.text = "Misión completada"
				status_label.text = "Misión completada"
				_result_message("Misión completada")
			return
		return

	# Regla para la Pirámide del Ritual en su oleada final (Jefe)
	if current_mission_id == "temple" and current_wave >= _get_total_waves_for_mission():
		if boss_enemy != null and is_instance_valid(boss_enemy):
			if not boss_enemy.get_meta("alive", false) or boss_enemy.position.y < -10.0:
				victory = true
				world_label.text = "Misión completada"
				status_label.text = "Misión completada"
				_result_message("Misión completada")
			return
		return
		
	# Lógica de tiempo límite global para supervivencia
	if mission_timer >= MISSION_TIME_LIMIT:
		victory = true
		world_label.text = "Misión completada"
		status_label.text = "Misión completada"
		_result_message("Misión completada")
		return
		
	# --- SISTEMA ESTÁNDAR DE OLEADAS ---
	
	# NUEVA PROTECCIÓN: Si estamos en el templo pero el ritual NO ha iniciado,
	# bloqueamos el avance automático de oleadas de la clase base.
	if current_mission_id == "temple" and has_method("get") and not get("temple_ritual_started"):
		return

	var alive_enemies = 0
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy) and enemy.get_meta("alive", false):
			alive_enemies += 1
			
	if alive_enemies == 0 and wave_kills >= wave_total:
		if current_wave >= _get_total_waves_for_mission():
			if current_mission_id != "temple":
				victory = true
				world_label.text = "Misión completada"
				status_label.text = "Misión completada"
				_result_message("Misión completada")
			return
			
		wave_transition_active = true
		wave_transition_timer = 2.2
		world_label.text = "Oleada %d completada" % current_wave
		status_label.text = "Preparando la siguiente oleada"
		return



func _setup_level_geometry() -> void:
	var arena_floor = get_node_or_null("Floor")
	if arena_floor != null and arena_floor is CSGBox3D:
		arena_floor.size = Vector3(36.0, 1.0, 36.0)
	var castle = get_node_or_null("Castle")
	if castle != null and castle is CSGBox3D:
		castle.position = Vector3(0.0, 2.0, 0.0)

	if current_mission_id == "gharok":
		for child in get_children():
			if child.name.begins_with("GharokWall_"):
				child.queue_free()

		var gharok_final_room = get_node_or_null("GharokFinalRoom")
		if goal_marker != null and goal_marker is MeshInstance3D:
			goal_position = goal_marker.global_position
		elif gharok_final_room != null and gharok_final_room is CSGBox3D:
			goal_position = gharok_final_room.global_position + Vector3(0.0, 1.2, -1.5)
		else:
			goal_position = Vector3(0.0, 1.2, -30.0)

		if arena_floor != null and arena_floor is CSGBox3D:
			arena_floor.size = Vector3(8.0, 1.0, 42.0)
			arena_floor.position = Vector3(0.0, 0.0, 0.0)

		var left_wall = get_node_or_null("GharokLeftWall")
		if left_wall == null:
			left_wall = CSGBox3D.new()
			left_wall.name = "GharokLeftWall"
			add_child(left_wall)
		if left_wall is CSGBox3D:
			left_wall.size = Vector3(0.9, 4.0, 42.0)
			left_wall.position = Vector3(-4.2, 2.0, 0.0)
			if left_wall.material == null or not left_wall.material is StandardMaterial3D:
				left_wall.material = StandardMaterial3D.new()
			var left_wall_material = left_wall.material as StandardMaterial3D
			left_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)

		var right_wall = get_node_or_null("GharokRightWall")
		if right_wall == null:
			right_wall = CSGBox3D.new()
			right_wall.name = "GharokRightWall"
			add_child(right_wall)
		if right_wall is CSGBox3D:
			right_wall.size = Vector3(0.9, 4.0, 42.0)
			right_wall.position = Vector3(4.2, 2.0, 0.0)
			if right_wall.material == null or not right_wall.material is StandardMaterial3D:
				right_wall.material = StandardMaterial3D.new()
			var right_wall_material = right_wall.material as StandardMaterial3D
			right_wall_material.albedo_color = Color(0.28, 0.24, 0.22, 1.0)

		if gharok_final_room != null and gharok_final_room is CSGBox3D:
			gharok_final_room.position = Vector3(0.0, 1.92, -28.5)
			gharok_final_room.size = Vector3(14.0, 1.0, 12.0)

		var boss_door = get_node_or_null("GharokBossDoor")
		if boss_door != null and boss_door is CSGBox3D:
			boss_door.position = Vector3(0.22, 1.11, -20.94)
			boss_door.size = Vector3(8.0, 4.0, 0.8)

		if goal_marker == null:
			goal_marker = MeshInstance3D.new()
			var goal_sphere = SphereMesh.new()
			goal_sphere.radius = 1.2
			goal_sphere.height = 2.4
			goal_marker.mesh = goal_sphere
			var goal_material = StandardMaterial3D.new()
			goal_material.albedo_color = Color(0.9, 0.75, 0.2)
			goal_material.emission_enabled = true
			goal_material.emission = Color(0.9, 0.75, 0.2)
			goal_marker.material_override = goal_material
			goal_marker.position = goal_position
			add_child(goal_marker)
		else:
			goal_marker.position = goal_position
			if goal_marker.get_parent() == null:
				add_child(goal_marker)
		if player != null:
			player.position = Vector3(0.0, 1.2, 18.0)
		if player != null and camera_3d != null:
			camera_3d.position = player.position + Vector3(0.0, 6.0, 7.0)

func _update_gharok_objective() -> void:
	if player == null:
		return
	if goal_marker != null:
		goal_marker.position = goal_position
	if not goal_reached and player.global_position.distance_to(goal_position) < 3.8:
		goal_reached = true
		status_label.text = "Sala final: aparece el jefe"
		_spawn_final_boss()
		return
	if not goal_reached:
		status_label.text = "Recorre el pasillo de las minas"
		world_label.text = current_mission_name + " - Pasillo de acceso"

func _spawn_final_boss() -> void:
	if boss_spawner_active:
		return
	boss_spawner_active = true
	var boss = CharacterBody3D.new()
	boss.name = "FinalBoss"
	var final_room = get_node_or_null("GharokFinalRoom")
	var spawn_position = goal_position + Vector3(0.0, 2.2, 0.0)
	if final_room != null and final_room is CSGBox3D:
		spawn_position = final_room.global_position + Vector3(0.0, 2.6, 0.0)
	boss.position = spawn_position
	boss.set_meta("alive", true)
	boss.set_meta("health", 180.0)
	boss.set_meta("max_health", 180.0)
	boss.set_meta("damage", 22.0)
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
	_create_facing_indicator(boss, Color(0.8, 0.25, 0.9))
	add_child(boss)
	boss_enemy = boss
	enemies.append(boss)
	world_label.text = current_mission_name + " - Jefe final"
	status_label.text = "Jefe final: Gharok"

func _set_enemy_color(enemy: CharacterBody3D, color: Color) -> void:
	for child in enemy.get_children():
		if child is MeshInstance3D:
			var mesh = child as MeshInstance3D
			if mesh.material_override is StandardMaterial3D:
				(mesh.material_override as StandardMaterial3D).albedo_color = color
				(mesh.material_override as StandardMaterial3D).emission_enabled = true
				(mesh.material_override as StandardMaterial3D).emission = color

func _get_enemy_spawn_position(index: int) -> Vector3:
	var count = max(1, wave_total)
	var angle = TAU * float(index) / float(count)
	var radius = 12.0 + (index % 3) * 2.0
	return Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)

func _spawn_enemy(is_brute: bool, index: int, is_blocker: bool = false) -> CharacterBody3D:
	var enemy = CharacterBody3D.new()
	var enemy_type = "boss" if false else ("blocker" if is_blocker else ("brute" if is_brute else "raider"))
	enemy.name = "Enemy_%d_%s" % [index, enemy_type]
	enemy.position = _get_enemy_spawn_position(index)
	enemy.set_meta("alive", true)
	enemy.set_meta("blocking", false)
	enemy.set_meta("blocker", is_blocker)
	var health = 12.0 * (BRUTE_HEALTH_MULTIPLIER if is_brute else 1.0)
	if is_blocker:
		health = 18.0
	enemy.set_meta("health", health)
	enemy.set_meta("type", enemy_type)
	enemy.set_meta("move_speed", 2.0 if not is_brute else 1.35)
	if is_blocker:
		enemy.set_meta("move_speed", 1.2)
	enemy.set_meta("damage", 10.0 if not is_brute else 14.0)
	if is_blocker:
		enemy.set_meta("damage", 12.0)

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
	_create_facing_indicator(enemy, facing_color)
	add_child(enemy)
	return enemy

func _start_wave() -> void:
	if current_mission_id != "gharok":
		return
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	boss_spawner_active = false
	boss_enemy = null
	var corridor_enemies = [Vector3(0.0, 1.2, 8.0), Vector3(-2.0, 1.2, 3.5), Vector3(2.0, 1.2, -2.0)]
	for index in range(corridor_enemies.size()):
		var enemy = _spawn_enemy(false, index, index == 1)
		enemy.position = corridor_enemies[index]
		enemies.append(enemy)
	world_label.text = current_mission_name + " - Pasillo"
	if status_label != null:
		status_label.text = "Avanza por el pasillo"
	if objective_label != null:
		objective_label.text = "Minas de Gharok: llega a la sala final"
	goal_reached = false
	return

func _create_facing_indicator(character: CharacterBody3D, color: Color) -> Node3D:
	var root = Node3D.new()
	root.name = "FacingIndicator"
	root.position = Vector3(0.0, 1.8, 0.0)

	var shaft_mesh = MeshInstance3D.new()
	var shaft = CylinderMesh.new()
	shaft.top_radius = 0.04
	shaft.bottom_radius = 0.04
	shaft.height = 1.1
	shaft_mesh.mesh = shaft
	var shaft_material = StandardMaterial3D.new()
	shaft_material.albedo_color = color
	shaft_material.emission_enabled = true
	shaft_material.emission = color
	shaft_mesh.material_override = shaft_material
	shaft_mesh.rotation_degrees.x = 90.0
	root.add_child(shaft_mesh)

	var tip_mesh = MeshInstance3D.new()
	var tip = BoxMesh.new()
	tip.size = Vector3(0.18, 0.18, 0.28)
	tip_mesh.mesh = tip
	var tip_material = StandardMaterial3D.new()
	tip_material.albedo_color = color
	tip_material.emission_enabled = true
	tip_material.emission = color
	tip_mesh.material_override = tip_material
	tip_mesh.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(tip_mesh)

	character.add_child(root)
	return root

func _spawn_player() -> void:
	# Eliminar cualquier jugador existente antes de crear uno nuevo
	if is_instance_valid(player):
		player.queue_free()
		player = null
	
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0.0, 1.2, 5.0)

	var character_data = _get_selected_character_data()
	var player_color = Color(0.2, 0.7, 1.0)
	var player_scale = Vector3(1.0, 1.0, 1.0)
	if not character_data.is_empty():
		if character_data.has("color"):
			player_color = character_data["color"]
		if character_data.has("scale"):
			player_scale = character_data["scale"]

	var mesh = MeshInstance3D.new()
	var capsule = CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 1.6
	mesh.mesh = capsule
	var material = StandardMaterial3D.new()
	material.albedo_color = player_color
	mesh.material_override = material
	mesh.scale = player_scale
	player.add_child(mesh)

	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.5 * player_scale.x
	shape.height = 1.6 * player_scale.y
	collider.shape = shape
	player.add_child(collider)
	_create_facing_indicator(player, player_color)
	add_child(player)
	_update_player_visual_state()

func _spawn_lobby_bots() -> void:
	for bot in allied_bots:
		if bot != null and is_instance_valid(bot):
			bot.queue_free()
	allied_bots.clear()

	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return
	var manager = get_node_or_null("/root/CharacterManager")
	if manager == null:
		return
	if game_state.lobby_bot_slots.is_empty():
		return
	for bot_slot_index in range(game_state.lobby_bot_slots.size()):
		var source_slot = int(game_state.lobby_bot_slots[bot_slot_index])
		# Evitar spawnear al jugador como bot
		if source_slot < 0 or source_slot == game_state.selected_character_slot:
			continue
		var bot_data = manager.get_character(source_slot)
		if bot_data == null:
			continue
		var ally = CharacterBody3D.new()
		ally.name = "LobbyBot_%d" % [bot_slot_index + 1]
		ally.position = player.position + Vector3(1.6 + bot_slot_index * 1.6, 1.2, 0.0)
		ally.set_meta("alive", true)
		ally.set_meta("ally", true)
		ally.set_meta("bot_slot", source_slot)
		ally.set_meta("health", float(bot_data.get("max_health", 100.0)))
		ally.set_meta("max_health", float(bot_data.get("max_health", 100.0)))
		ally.set_meta("damage", 8.0 + float(bot_data.get("power", 10.0)) * 0.35)
		ally.set_meta("move_speed", 2.4 + float(bot_data.get("agility", 10.0)) * 0.06)
		ally.set_meta("attack_cooldown", 0.0)
		ally.set_meta("blocking", false)
		var mesh = MeshInstance3D.new()
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.48
		capsule.height = 1.6
		mesh.mesh = capsule
		var material = StandardMaterial3D.new()
		var bot_color = bot_data.get("color", Color(0.2, 0.7, 1.0))
		material.albedo_color = bot_color
		mesh.material_override = material
		ally.add_child(mesh)
		var collider = CollisionShape3D.new()
		var shape = CapsuleShape3D.new()
		shape.radius = 0.48
		shape.height = 1.6
		collider.shape = shape
		ally.add_child(collider)
		_create_facing_indicator(ally, bot_color)
		_create_ally_health_bar(ally)
		add_child(ally)
		allied_bots.append(ally)

func _create_ally_health_bar(ally: CharacterBody3D) -> void:
	var root = Node3D.new()
	root.name = "HealthBar"
	root.position = Vector3(0.0, 2.05, 0.0)

	var bg = MeshInstance3D.new()
	var bg_mesh = BoxMesh.new()
	bg_mesh.size = Vector3(1.25, 0.14, 0.04)
	bg.mesh = bg_mesh
	var bg_material = StandardMaterial3D.new()
	bg_material.albedo_color = Color(0.1, 0.1, 0.1, 0.9)
	bg.material_override = bg_material
	root.add_child(bg)

	var fill = MeshInstance3D.new()
	var fill_mesh = BoxMesh.new()
	fill_mesh.size = Vector3(1.15, 0.09, 0.03)
	fill.mesh = fill_mesh
	var fill_material = StandardMaterial3D.new()
	fill_material.albedo_color = Color(0.2, 0.85, 0.35, 1.0)
	fill.material_override = fill_material
	fill.position = Vector3(-0.025, 0.0, 0.02)
	root.add_child(fill)

	ally.add_child(root)
	ally.set_meta("health_bar_root", root)
	ally.set_meta("health_bar_fill", fill)
	_update_ally_health_bar(ally)

func _update_ally_health_bar(ally: CharacterBody3D) -> void:
	if ally == null or not is_instance_valid(ally):
		return
	var root = ally.get_meta("health_bar_root", null)
	var fill = ally.get_meta("health_bar_fill", null)
	if root == null or fill == null:
		return
	var current_health = float(ally.get_meta("health", 100.0))
	var max_health = float(ally.get_meta("max_health", 100.0))
	var ratio = clamp(current_health / max_health, 0.0, 1.0)
	fill.scale.x = ratio
	var fill_material = fill.material_override as StandardMaterial3D
	if fill_material != null:
		fill_material.albedo_color = Color(0.15, 0.85, 0.35, 1.0) if ratio > 0.4 else Color(0.9, 0.6, 0.2, 1.0)
	
	if root.is_inside_tree():
		root.look_at(player.global_position + Vector3(0.0, 1.5, 0.0), Vector3.UP)
		root.rotation_degrees.x = 0.0
		root.rotation_degrees.y = root.rotation_degrees.y + 180.0

func _spawn_health_orb(orb_position: Vector3, heal_amount: int = 40) -> void:
	var orb = RigidBody3D.new()
	orb.name = "HealOrb"
	orb.position = orb_position
	orb.gravity_scale = 1.0
	orb.freeze = false
	orb.can_sleep = false
	orb.set_meta("heal_amount", heal_amount)
	orb.set_meta("active", true)

	var mesh = MeshInstance3D.new()
	var cube = BoxMesh.new()
	cube.size = Vector3(0.8, 0.8, 0.8)
	mesh.mesh = cube
	var orb_material = StandardMaterial3D.new()
	orb_material.albedo_color = Color(0.2, 0.65, 0.95)
	orb_material.emission_enabled = true
	orb_material.emission = Color(0.2, 0.65, 0.95)
	mesh.material_override = orb_material
	orb.add_child(mesh)

	var shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(0.8, 0.8, 0.8)
	shape.shape = box_shape
	orb.add_child(shape)
	add_child(orb)
	health_orbs.append({"node": orb, "amount": heal_amount, "active": true})

func _handle_health_orbs() -> void:
	if health_orbs.is_empty() or player == null:
		return
	for orb_data in health_orbs:
		if orb_data == null or not orb_data.get("active", false):
			continue
		var orb = orb_data.get("node", null)
		if orb == null or not is_instance_valid(orb):
			continue
		var heal_amount = int(orb_data.get("amount", 40))
		var targets: Array = [player] + allied_bots
		for target in targets:
			if target == null or not is_instance_valid(target):
				continue
			if target.global_position.distance_to(orb.global_position) > 1.6:
				continue
			var max_health = float(target.get_meta("max_health", player_max_health if target == player else 100.0))
			var current_health = float(target.get_meta("health", max_health))
			var next_health = min(max_health, current_health + heal_amount)
			target.set_meta("health", next_health)
			if target == player:
				player_health = next_health
			orb.queue_free()
			orb_data["active"] = false
			break

func _spawn_horde() -> void:
	_start_wave()

func _create_hud() -> void:
	hud_canvas = CanvasLayer.new()
	add_child(hud_canvas)

	var root = MarginContainer.new()
	root.offset_left = 20
	root.offset_top = 20
	root.offset_right = -20
	root.offset_bottom = -20
	hud_canvas.add_child(root)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vbox)

	objective_label = Label.new()
	objective_label.text = "Derrota a los invasores"
	objective_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(objective_label)

	var battle_row = HBoxContainer.new()
	battle_row.add_theme_constant_override("separation", 20)
	vbox.add_child(battle_row)

	var player_box = VBoxContainer.new()
	player_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_box.add_theme_constant_override("separation", 6)
	var player_label = Label.new()
	player_label.text = "Jugador"
	player_box.add_child(player_label)
	player_health_bar = ProgressBar.new()
	player_health_bar.max_value = player_max_health
	player_health_bar.value = player_health
	player_health_bar.custom_minimum_size = Vector2(220, 20)
	player_box.add_child(player_health_bar)
	player_health_value_label = Label.new()
	player_health_value_label.add_theme_font_size_override("font_size", 14)
	player_box.add_child(player_health_value_label)
	battle_row.add_child(player_box)

	var enemy_box = VBoxContainer.new()
	enemy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_box.add_theme_constant_override("separation", 6)
	var enemy_label = Label.new()
	enemy_label.text = "Oleada"
	enemy_box.add_child(enemy_label)
	enemy_health_bar = ProgressBar.new()
	enemy_health_bar.max_value = float(MISSION_KILL_TARGET)
	enemy_health_bar.value = 0.0
	enemy_health_bar.custom_minimum_size = Vector2(220, 20)
	enemy_box.add_child(enemy_health_bar)
	enemy_health_value_label = Label.new()
	enemy_health_value_label.add_theme_font_size_override("font_size", 14)
	enemy_box.add_child(enemy_health_value_label)
	battle_row.add_child(enemy_box)

	status_label = Label.new()
	status_label.text = "Derrota a los invasores"
	status_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(status_label)

	result_panel = PanelContainer.new()
	result_panel.visible = false
	result_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_panel.custom_minimum_size = Vector2(260, 120)
	vbox.add_child(result_panel)

	var result_vbox = VBoxContainer.new()
	result_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_panel.add_child(result_vbox)

	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 24)
	result_vbox.add_child(result_label)

	return_button = Button.new()
	return_button.text = "Volver al lobby"
	return_button.visible = false
	return_button.pressed.connect(_on_return_to_lobby)
	result_vbox.add_child(return_button)

	var retry_button = Button.new()
	retry_button.text = "Reintentar"
	retry_button.visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	result_vbox.add_child(retry_button)
	result_panel.set_meta("retry_button", retry_button)

func _on_return_to_lobby() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.lobby_bot_slots.clear() # Limpiamos los bots para poder seleccionarlos de nuevo
		
	if ResourceLoader.exists("res://scenes/Campaign/Lobby.tscn"):
		get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_retry_pressed() -> void:
	var target_scene = "res://scenes/Gameplay/Game.tscn"
	if current_mission_id == "bastion" and ResourceLoader.exists("res://scenes/Gameplay/BastionLevel.tscn"):
		target_scene = "res://scenes/Gameplay/BastionLevel.tscn"
	elif current_mission_id == "gharok" and ResourceLoader.exists("res://scenes/Gameplay/GharokLevel.tscn"):
		target_scene = "res://scenes/Gameplay/GharokLevel.tscn"
	elif current_mission_id == "temple" and ResourceLoader.exists("res://scenes/Gameplay/TempleLevel.tscn"):
		target_scene = "res://scenes/Gameplay/TempleLevel.tscn"
		
	if ResourceLoader.exists(target_scene):
		get_tree().change_scene_to_file(target_scene)

func _handle_fallen_entities() -> void:
	if player != null and player.global_position.y < -12.0:
		defeat = true
		world_label.text = "Misión fallida"
		status_label.text = "Derrota"
		_result_message("Misión fallida")
		return
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.global_position.y < -10.0:
			if enemy.has_meta("alive") and enemy.get_meta("alive", false):
				if enemy.get_meta("boss", false):
					enemy.set_meta("defeated_by_player", true)
					enemy.set_meta("fell", true)
				else:
					enemies_killed += 1
					wave_kills += 1
			enemy.set_meta("alive", false)
			enemy.visible = false
			enemy.position.y = -100.0
			
			# Corrección: si el enemigo que cayó o murió es el jefe actual (sea Gharok o Ritual), 
			# limpiamos las variables globales de control de forma correcta.
			if boss_enemy == enemy:
				boss_enemy = null
				boss_spawner_active = false

func _register_occlusion_walls() -> void:
	wall_targets.clear()
	wall_base_alpha.clear()
	for child in get_children():
		if child is CSGBox3D and child.name != "Floor" and child.name != "Flag":
			wall_targets.append(child)
			var material: StandardMaterial3D = StandardMaterial3D.new()
			if child.material is StandardMaterial3D:
				material = child.material
			child.material = material
			wall_base_alpha[child] = float(material.albedo_color.a)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = clamp(material.albedo_color.a, 0.2, 1.0)
			if child.name.begins_with("Gharok"):
				wall_base_alpha[child] = 0.95

func _update_wall_occlusion() -> void:
	if player == null or camera_3d == null:
		return
	var camera_position = camera_3d.global_position
	var player_position = player.global_position
	var space_state = get_world_3d().direct_space_state
	for wall in wall_targets:
		if wall == null or not is_instance_valid(wall):
			continue
		var wall_material = wall.material
		if wall_material == null or not wall_material is StandardMaterial3D:
			continue
		var wall_center = wall.global_position
		var query = PhysicsRayQueryParameters3D.create(camera_position, wall_center)
		var excluded_rids: Array = []
		if player != null and player.has_method("get_rid"):
			excluded_rids.append(player.get_rid())
		for enemy in enemies:
			if enemy != null and is_instance_valid(enemy) and enemy.has_method("get_rid"):
				excluded_rids.append(enemy.get_rid())
		query.exclude = excluded_rids
		var result = space_state.intersect_ray(query)
		var hit_collider = result.get("collider", null)
		var should_fade = hit_collider != null and (hit_collider == wall or hit_collider == wall.get_parent())
		var target_alpha = wall_base_alpha.get(wall, 1.0)
		if should_fade:
			target_alpha = 0.25
		if wall_center.distance_to(player_position) < 8.0:
			target_alpha = 0.9
		wall_material.albedo_color.a = lerp(wall_material.albedo_color.a, target_alpha, 0.12)

func _update_hud() -> void:
	if player_health_bar != null:
		player_health_bar.max_value = player_max_health
		player_health_bar.value = player_health
	if player_health_value_label != null:
		player_health_value_label.text = "%d / %d" % [int(player_health), int(player_max_health)]
		
	if enemy_health_bar != null:
		if (current_mission_id == "gharok" or current_mission_id == "temple") and boss_enemy != null and is_instance_valid(boss_enemy):
			var boss_max = max(1.0, float(boss_enemy.get_meta("max_health", boss_enemy.get_meta("health", 180.0))))
			var boss_current = float(boss_enemy.get_meta("health", boss_max))
			enemy_health_bar.max_value = boss_max
			enemy_health_bar.value = boss_current
		else:
			enemy_health_bar.max_value = float(max(1, wave_total))
			enemy_health_bar.value = float(wave_kills)
			
	if enemy_health_value_label != null:
		if (current_mission_id == "gharok" or current_mission_id == "temple") and boss_enemy != null and is_instance_valid(boss_enemy):
			enemy_health_value_label.text = "%d / %d" % [int(float(boss_enemy.get_meta("health", boss_enemy.get_meta("max_health", 180.0)))), int(float(boss_enemy.get_meta("max_health", 180.0)))]
		else:
			enemy_health_value_label.text = "%d / %d" % [int(wave_kills), int(wave_total)]
			
	if objective_label != null:
		if current_mission_id == "gharok" or current_mission_id == "temple":
			if goal_reached and boss_enemy != null and is_instance_valid(boss_enemy):
				objective_label.text = "Objetivo: derrota la invocación | HP: %d/%d" % [int(boss_enemy.get_meta("health", 180.0)), int(boss_enemy.get_meta("max_health", 180.0))]
			else:
				objective_label.text = "Objetivo: sube la pirámide y activa el ritual"
		else:
			objective_label.text = "Oleada %d/%d | Enemigos: %d/%d" % [current_wave, _get_total_waves_for_mission(), wave_kills, wave_total]
			
	if status_label != null:
		if victory:
			status_label.text = "Misión completada"
		elif defeat:
			status_label.text = "Derrota"
		elif current_mission_id == "gharok" or current_mission_id == "temple":
			if not goal_reached:
				status_label.text = "Objetivo: llega a la zona del ritual"
			elif boss_enemy != null and is_instance_valid(boss_enemy):
				status_label.text = "Objetivo: derrota al Boss Final"
			else:
				status_label.text = "Objetivo: aguanta las oleadas"
		elif wave_transition_active:
			status_label.text = "Preparando la siguiente oleada"
		elif player_blocking:
			status_label.text = "Defensa activa"
		elif player_parry_timer > 0.0:
			status_label.text = "Parry activo"
		else:
			status_label.text = "Oleada %d - %d enemigos" % [current_wave, wave_total]


func _result_message(result: String) -> void:
	if result_panel == null:
		return
	result_panel.visible = true
	result_label.text = result
	result_label.modulate = Color(1.0, 0.85, 0.25, 1.0) if result == "Misión completada" else Color(1.0, 0.35, 0.35, 1.0)
	if return_button != null:
		return_button.visible = true
	var retry_button = result_panel.get_meta("retry_button", null)
	if retry_button != null:
		retry_button.visible = true
