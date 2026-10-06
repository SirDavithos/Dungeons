class_name Game
extends Node3D

const GameplayHUDSystem = preload("res://scripts/Gameplay/HUD/GameplayHUD.gd")
const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const GameEnemySystemScript = preload("res://scripts/Gameplay/Enemies/GameEnemySystem.gd")
const MissionFlowScript = preload("res://scripts/Gameplay/Missions/MissionFlow.gd")
const ItemCatalogResource = preload("res://scripts/Systems/Inventory/ItemCatalog.gd")
const GameVisualsScript = preload("res://scripts/Gameplay/Systems/GameVisuals.gd")

@onready var camera_3d: Camera3D = $Camera3D

const MISSION_TIME_LIMIT: float = 60.0
const MISSION_KILL_TARGET: int = 10
const CAMERA_OFFSET: Vector3 = Vector3(2.6, 6.0, 2.6)
const TOTAL_WAVES: int = 3
const FIRST_WAVE_SIZE: int = 6
const BRUTE_HEALTH_MULTIPLIER: float = 2.4
const CHARACTER_MOVE_SPEED: float = 5.5
const CHARACTER_JUMP_SPEED: float = 6.2
const ALLY_REVIVE_TIME: float = 3.0
const ALLY_INTERACTION_RANGE: float = 2.2
const HOLD_INTERACTION_RANGE: float = 2.0

@onready var world_label: Label3D = $Label3D

var player: CharacterBody3D
var enemies: Array[CharacterBody3D] = []
var allied_bots: Array[CharacterBody3D] = []
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_mana: float = 0.0
var player_max_mana: float = 0.0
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
var gameplay_hud
var enemy_system
var mission_flow
var game_visuals = GameVisualsScript.new()

var objective_label: Label
var status_label: Label
var hit_indicator: Label3D
var wall_targets: Array = []
var wall_base_alpha: Dictionary = {}
var quick_inventory_items: Array = []
var quick_inventory_message: Label
var quick_inventory_categories: Array = ["weapon_1", "weapon_2", "healing", "consumables"]
var quick_inventory_category: int = 0
var quick_consumable_index: int = 0
var quick_category_changed_at: int = 0
var bandage_active: bool = false
var bandage_progress: float = 0.0
var interaction_target: Node3D
var interaction_progress: float = 0.0
var interaction_wait_for_release: bool = false
var temporary_power_bonus: float = 0.0
var temporary_speed_bonus: float = 0.0
var temporary_buff_time: float = 0.0
var game_camera: GameCamera = GameCamera.new()
var wall_occlusion: GameWallOcclusion = GameWallOcclusion.new()
var health_orb_system: GameHealthOrbs = GameHealthOrbs.new()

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
	if world_label == null:
		world_label = Label3D.new()
		world_label.position = Vector3(0.0, 5.0, 0.0)
		world_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		world_label.font_size = 64
		add_child(world_label)
	_setup_level_geometry()
	mission_flow = MissionFlowScript.new()
	mission_flow.setup(self)
	mission_flow.setup_level_geometry()
	_apply_selected_character_stats()
	_apply_selected_character_loadout()
	_spawn_player()
	_spawn_lobby_bots()
	enemy_system = GameEnemySystemScript.new()
	enemy_system.setup(self)
	if current_mission_id != "temple":
		_start_wave()
	game_camera.setup(self, camera_3d)
	game_camera.place_at_player(player)
	wall_occlusion.setup(self, camera_3d, player, enemies)
	health_orb_system.setup(self, player, allied_bots)
	_register_occlusion_walls()
	_create_hud()
	_update_hud()
	world_label.text = current_mission_name + " - Oleada 1"
	camera_3d.position = player.position + CAMERA_OFFSET
	camera_3d.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _play_level_music(path: String) -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music(path)

func _process(delta: float) -> void:
	if player == null:
		return

	mission_timer += delta
	_update_temporary_buffs(delta)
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
	game_camera.follow(player)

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
	var max_mana_value = float(data.get("max_mana", 80))
	var power_value = float(data.get("power", 10))
	var resistance_value = float(data.get("resistance", 10))

	player_max_health = max_health_value
	player_health = clamp(float(data.get("health", max_health_value)), 0.0, player_max_health)
	player_max_mana = max_mana_value
	player_mana = clamp(float(data.get("mana", max_mana_value)), 0.0, player_max_mana)
	player_attack_power = 6.0 + (power_value * 0.8)
	player_move_speed = CHARACTER_MOVE_SPEED
	player_block_multiplier = max(0.15, 0.45 - (resistance_value * 0.02))

func _apply_selected_character_loadout() -> void:
	var data = _get_selected_character_data()
	var loadout: Dictionary = data.get("loadout", {})
	if loadout.is_empty():
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var inventory_system = controller.get_inventory_system()
	for slot_name in inventory_system.equipped.keys():
		if str(slot_name).begins_with("weapon_"):
			inventory_system.equipped[slot_name] = null
	for slot_name in loadout:
		var item = ItemCatalogResource.create_item(str(loadout[slot_name]))
		if item.is_empty() or not inventory_system.equip_item(item, str(slot_name)):
			push_warning("No se pudo equipar %s en %s" % [str(loadout[slot_name]), str(slot_name)])
	controller.notify_inventory_changed()

func _get_total_waves_for_mission() -> int:
	if current_mission_id == "temple":
		return max(4, mission_total_waves)
	return TOTAL_WAVES

func _handle_player_input(delta: float) -> void:
	_handle_quick_inventory_input()
	if _handle_bandage_input(delta):
		return
	if _handle_interaction_input(delta):
		player.velocity = Vector3.ZERO
		player.move_and_slide()
		return
	if Input.is_action_just_pressed("attack_primary"):
		_perform_attack()
	if Input.is_action_just_pressed("defend_parry"):
		_start_parry()
	if Input.is_action_just_pressed("jump") and player.is_on_floor():
		player.velocity.y = CHARACTER_JUMP_SPEED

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
	var active_speed = (player_move_speed + temporary_speed_bonus) * (0.55 if player_blocking else 1.0)
	if direction.length() > 0.01:
		player.velocity.x = direction.x * active_speed
		player.velocity.z = direction.z * active_speed
		player.look_at(player.global_position + direction, Vector3.UP)
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 10.0)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 10.0)
	player.move_and_slide()

func _handle_bandage_input(delta: float) -> bool:
	if quick_inventory_category != 2 or player_health >= player_max_health:
		bandage_active = false
		bandage_progress = 0.0
		_clear_action_progress()
		return false
	var healing_items = _get_quick_category_items(2)
	var bandage = healing_items[0] if not healing_items.is_empty() else {}
	if str(bandage.get("type", "")) != "bandage":
		bandage_active = false
		bandage_progress = 0.0
		_clear_action_progress()
		return false
	if not Input.is_action_pressed("attack_primary"):
		if bandage_active:
			bandage_active = false
			bandage_progress = 0.0
			_clear_action_progress()
		return false
	bandage_active = true
	bandage_progress += delta
	var use_time = float(bandage.get("effects", {}).get("use_time", 2.0))
	_set_action_progress("Usando venda", bandage_progress / use_time)
	if bandage_progress >= use_time:
		var heal_amount = float(bandage.get("effects", {}).get("heal", 40.0))
		player_health = min(player_max_health, player_health + heal_amount)
		_consume_quick_item(bandage)
		status_label.text = "Vendaje completado"
		bandage_active = false
		bandage_progress = 0.0
		_clear_action_progress()
	return true

func _handle_interaction_input(delta: float) -> bool:
	if not Input.is_action_pressed("interact"):
		interaction_wait_for_release = false
		_cancel_held_interaction()
		return false
	if interaction_wait_for_release:
		return true
	var target = _find_interaction_target()
	if target == null:
		_cancel_held_interaction()
		return false
	if interaction_target != target:
		_cancel_held_interaction()
		interaction_target = target
	interaction_progress += delta
	var is_ally = bool(target.get_meta("ally", false))
	var duration = ALLY_REVIVE_TIME if is_ally else maxf(0.1, float(target.get_meta("interaction_duration", 1.0)))
	var action_name = "Levantando a %s" % target.name if is_ally else str(target.get_meta("interaction_label", "Interactuando"))
	_set_action_progress(action_name, interaction_progress / duration)
	if interaction_progress >= duration:
		if is_ally:
			_revive_ally(target as CharacterBody3D)
		elif target.has_method("interact"):
			target.call("interact", player)
		_cancel_held_interaction()
		interaction_wait_for_release = true
	return true

func _find_interaction_target() -> Node3D:
	var nearest_target: Node3D
	var nearest_distance := INF
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.get_meta("downed", false):
			continue
		var distance = player.global_position.distance_to(ally.global_position)
		if distance <= ALLY_INTERACTION_RANGE and distance < nearest_distance:
			nearest_target = ally
			nearest_distance = distance
	if nearest_target != null:
		return nearest_target
	for node in get_tree().get_nodes_in_group("hold_interactables"):
		if not node is Node3D or not is_instance_valid(node) or not node.has_method("interact"):
			continue
		var distance = player.global_position.distance_to(node.global_position)
		if distance <= HOLD_INTERACTION_RANGE and distance < nearest_distance:
			nearest_target = node as Node3D
			nearest_distance = distance
	return nearest_target

func _revive_ally(ally: CharacterBody3D) -> void:
	if ally == null or not is_instance_valid(ally) or not ally.get_meta("downed", false):
		return
	ally.set_meta("downed", false)
	ally.set_meta("alive", true)
	ally.set_meta("health", maxf(1.0, float(ally.get_meta("max_health", 100.0)) * 0.35))
	ally.rotation.z = 0.0
	ally.position.y = maxf(ally.position.y, 0.9)
	ally.velocity = Vector3.ZERO
	var collider = ally.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null:
		collider.set_deferred("disabled", false)
	var body_mesh = ally.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		body_mesh.visible = true
	_update_ally_health_bar(ally)
	status_label.text = "%s vuelve al combate" % ally.name

func _cancel_held_interaction() -> void:
	interaction_target = null
	interaction_progress = 0.0
	_clear_action_progress()

func _set_action_progress(action_name: String, progress: float) -> void:
	if gameplay_hud != null:
		gameplay_hud.set_action_progress(action_name, progress)

func _clear_action_progress() -> void:
	if gameplay_hud != null:
		gameplay_hud.clear_action_progress()

func _update_temporary_buffs(delta: float) -> void:
	if temporary_buff_time <= 0.0:
		return
	temporary_buff_time = max(0.0, temporary_buff_time - delta)
	if temporary_buff_time <= 0.0:
		temporary_power_bonus = 0.0
		temporary_speed_bonus = 0.0

func _consume_quick_item(item: Dictionary) -> void:
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		var shared_inventory = controller.get_inventory_system().inventory
		var shared_index = shared_inventory.find(item)
		if shared_index >= 0:
			shared_inventory.remove_at(shared_index)
		controller.notify_inventory_changed()
	var local_index = quick_inventory_items.find(item)
	if local_index >= 0:
		quick_inventory_items.remove_at(local_index)
	quick_consumable_index = 0
	_update_quick_inventory_hud()

func _handle_quick_inventory_input() -> void:
	for index in range(4):
		if Input.is_action_just_pressed("quick_slot_%d" % (index + 1)):
			_select_quick_category(index)
	if Input.is_action_just_pressed("open_inventory"):
		get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_quick_inventory(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_quick_inventory(-1)

func _cycle_quick_inventory(direction: int) -> void:
	var now = Time.get_ticks_msec()
	var stayed_on_consumables = quick_inventory_category == 3 and now - quick_category_changed_at >= 350
	if stayed_on_consumables:
		_cycle_consumable_slot(direction)
		return
	var next_category = quick_inventory_category
	for _attempt in range(quick_inventory_categories.size()):
		next_category = wrapi(next_category + direction, 0, quick_inventory_categories.size())
		if _quick_category_has_item(next_category):
			quick_inventory_category = next_category
			quick_category_changed_at = now
			_update_quick_inventory_hud()
			return

func _select_quick_category(category_index: int) -> void:
	if category_index < 0 or category_index >= quick_inventory_categories.size():
		return
	if not _quick_category_has_item(category_index):
		return
	quick_inventory_category = category_index
	quick_category_changed_at = Time.get_ticks_msec()
	_update_quick_inventory_hud()

func _quick_category_has_item(category_index: int) -> bool:
	return not _get_quick_category_items(category_index).is_empty()

func _get_quick_category_items(category_index: int) -> Array:
	var category = quick_inventory_categories[category_index]
	if category == "weapon_1" or category == "weapon_2":
		var equipped_items: Array = []
		var controller = get_node_or_null("/root/InventoryController")
		if controller != null:
			var equipped = controller.get_inventory_system().equipped
			var slot_prefix = "weapon_1" if category == "weapon_1" else "weapon_2"
			for slot_name in equipped.keys():
				if str(slot_name).begins_with(slot_prefix) and equipped[slot_name] != null and not equipped_items.has(equipped[slot_name]):
					equipped_items.append(equipped[slot_name])
		return equipped_items
	var matching_items: Array = []
	var healing_item_taken := false
	for item in quick_inventory_items:
		var item_type = str(item.get("type", ""))
		if category == "healing" and item_type == "bandage" and not healing_item_taken:
			matching_items.append(item)
			healing_item_taken = true
		elif category == "consumables" and item_type in ["potion", "scroll"]:
			matching_items.append(item)
	return matching_items

func _cycle_consumable_slot(direction: int) -> void:
	var consumables = _get_quick_category_items(3)
	if consumables.is_empty():
		return
	quick_consumable_index = wrapi(quick_consumable_index + direction, 0, consumables.size())
	quick_category_changed_at = Time.get_ticks_msec()
	_update_quick_inventory_hud()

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

func _nearest_aimed_enemy(max_distance: float, aim_direction: Vector3) -> CharacterBody3D:
	var closest_enemy: CharacterBody3D = null
	var closest_distance: float = INF
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.get_meta("alive", false):
			continue
		var to_enemy = enemy.global_position - player.global_position
		to_enemy.y = 0.0
		var distance = to_enemy.length()
		if distance > max_distance or distance <= 0.001:
			continue
		if aim_direction.dot(to_enemy / distance) < 0.75:
			continue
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
	var active_weapon = _get_active_weapon()
	if active_weapon.is_empty():
		status_label.text = "No tienes un arma equipada"
		return
	var selected_data = _get_selected_character_data()
	var archetype = str(selected_data.get("archetype", "físico")).to_lower()
	var is_mage = archetype in ["mágico", "magical"]
	var attack_mode = str(active_weapon.get("attack_mode", "melee"))
	if attack_mode == "bow" and archetype not in ["físico", "physical"]:
		status_label.text = "El arco requiere un arquetipo físico"
		return
	var is_bow = attack_mode == "bow"
	var is_magic_ranged = attack_mode == "arcane_focus" and is_mage
	var is_ranged = is_bow or is_magic_ranged
	var attack_range = float(active_weapon.get("attack_range", 2.8)) if is_ranged else 2.8
	var aim_direction = _get_mouse_world_direction()
	var target = _nearest_aimed_enemy(attack_range, aim_direction) if is_ranged else _nearest_enemy()
	if target == null:
		status_label.text = "Apunta a un enemigo dentro del alcance" if is_ranged else "Sin objetivos"
		return
	if player.global_position.distance_to(target.global_position) > attack_range:
		status_label.text = "Fuera de rango"
		return
	if is_bow and int(active_weapon.get("ammo", 0)) <= 0:
		status_label.text = "Sin flechas"
		return
	var mana_cost = float(active_weapon.get("mana_cost", 0.0)) if is_magic_ranged else 0.0
	if player_mana < mana_cost:
		status_label.text = "No tienes maná suficiente"
		return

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
	var weapon_damage = float(active_weapon.get("damage", 0.0))
	var damage = (player_attack_power + temporary_power_bonus + weapon_damage) * _damage_multiplier_for_direction(hit_direction)
	var attack_speed = float(active_weapon.get("attack_speed", 1.0))
	if is_bow:
		active_weapon["ammo"] = int(active_weapon.get("ammo", 0)) - 1
	if mana_cost > 0.0:
		player_mana -= mana_cost
	_degrade_item(active_weapon)
	var health = float(target.get_meta("health", 12.0)) - damage
	target.set_meta("health", health)
	_show_hit_indicator(target, hit_direction, damage)
	if is_ranged:
		var projectile_color: Color = active_weapon.get("icon_color", Color.WHITE)
		_show_ranged_projectile(target, projectile_color)
	player_attack_cooldown = 0.45 / max(0.25, attack_speed)
	if is_bow:
		status_label.text = "Flecha %s | %d/%d" % [hit_direction, int(active_weapon.get("ammo", 0)), int(active_weapon.get("max_ammo", 15))]
	elif is_magic_ranged:
		status_label.text = "Hechizo %s | %.0f maná" % [hit_direction, mana_cost]
	else:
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
	_update_hud()

func _show_ranged_projectile(target: CharacterBody3D, color: Color, source: CharacterBody3D = null) -> void:
	var projectile = MeshInstance3D.new()
	var orb = SphereMesh.new()
	orb.radius = 0.14
	orb.height = 0.28
	projectile.mesh = orb
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	projectile.material_override = material
	add_child(projectile)
	var projectile_source = source if source != null else player
	projectile.global_position = projectile_source.global_position + Vector3(0.0, 1.0, 0.0)
	var target_position = target.global_position + Vector3(0.0, 1.0, 0.0)
	var tween = create_tween()
	tween.tween_property(projectile, "global_position", target_position, 0.18)
	tween.tween_callback(projectile.queue_free)

func _get_active_weapon() -> Dictionary:
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return {}
	var equipped = controller.get_inventory_system().equipped
	var category = quick_inventory_categories[quick_inventory_category]
	if category != "weapon_1" and category != "weapon_2":
		category = "weapon_1"
	for slot_name in equipped.keys():
		if str(slot_name).begins_with(category) and equipped[slot_name] != null:
			return equipped[slot_name]
	return {}

func _get_equipped_armor_value() -> float:
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return 0.0
	var total_armor := 0.0
	var counted_items: Array = []
	for item in controller.get_inventory_system().equipped.values():
		if item != null and str(item.get("type", "")) in ["armor", "shield"] and not counted_items.has(item):
			total_armor += float(item.get("armor", 0.0))
			counted_items.append(item)
	return total_armor

func _degrade_equipped_armor() -> void:
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var degraded_items: Array = []
	for item in controller.get_inventory_system().equipped.values():
		if item != null and str(item.get("type", "")) in ["armor", "shield"] and not degraded_items.has(item):
			_degrade_item(item)
			degraded_items.append(item)

func _degrade_item(item: Dictionary) -> void:
	if item == null or int(item.get("max_durability", 0)) <= 0:
		return
	item["durability"] = max(0, int(item.get("durability", 0)) - 1)
	if item["durability"] == 0:
		item["damage"] = 0.0
		item["armor"] = 0.0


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
			if mesh.name == "WeaponColorCube":
				continue
			if mesh.material_override is StandardMaterial3D:
				var material = mesh.material_override as StandardMaterial3D
				material.albedo_color = target_color
				material.emission_enabled = true
				material.emission = target_color
	_update_weapon_visual()

func _update_weapon_visual() -> void:
	if player == null:
		return
	var weapon_cube = player.get_node_or_null("WeaponColorCube") as MeshInstance3D
	if weapon_cube == null:
		return
	var active_weapon = _get_active_weapon()
	weapon_cube.visible = not active_weapon.is_empty()
	if active_weapon.is_empty():
		return
	var weapon_color = active_weapon.get("icon_color", Color(0.2, 0.7, 1.0))
	if player_attack_cooldown > 0.0:
		weapon_color = Color(1.0, 0.18, 0.08)
	var material = weapon_cube.material_override as StandardMaterial3D
	if material == null:
		material = StandardMaterial3D.new()
		weapon_cube.material_override = material
	material.albedo_color = weapon_color
	material.emission_enabled = true
	material.emission = weapon_color

func _get_enemy_avoidance_direction(enemy: CharacterBody3D, desired_dir: Vector3) -> Vector3:
	return enemy_system.get_enemy_avoidance_direction(enemy, desired_dir) if enemy_system != null else Vector3.ZERO

func _handle_allied_ai(_delta: float) -> void:
	if enemy_system != null:
		enemy_system.handle_allied_ai(_delta)

func _handle_enemy_ai(_delta: float) -> void:
	if enemy_system != null:
		enemy_system.handle_enemy_ai(_delta)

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
		incoming_damage_to_player *= max(0.25, 1.0 - _get_equipped_armor_value() * 0.02)
		_degrade_equipped_armor()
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
	if target.get_meta("ally", false):
		if target.get_meta("downed", false):
			return
		target.set_meta("health", maxf(0.0, target_health))
		if target_health <= 0.0:
			target.set_meta("alive", false)
			target.set_meta("downed", true)
			target.velocity = Vector3.ZERO
			target.rotation.z = PI * 0.5
			target.position.y = 0.5
			var collider = target.get_node_or_null("CollisionShape3D") as CollisionShape3D
			if collider != null:
				collider.set_deferred("disabled", true)
			status_label.text = "%s ha caído; mantén E para levantarlo" % target.name
			_update_ally_health_bar(target)
	else:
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
	if mission_flow != null:
		mission_flow.update_objective()
		if player != null and not bool(get("goal_reached")):
			return
		if bool(get("goal_reached")) and get("boss_enemy") == null:
			_spawn_final_boss()
		return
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
	if enemy_system != null:
		enemy_system.spawn_final_boss()

func _get_enemy_spawn_position(index: int) -> Vector3:
	return enemy_system.get_enemy_spawn_position(index) if enemy_system != null else Vector3.ZERO

func _spawn_enemy(is_brute: bool, index: int, is_blocker: bool = false) -> CharacterBody3D:
	return enemy_system.spawn_enemy(is_brute, index, is_blocker) if enemy_system != null else null

func _set_enemy_color(enemy: CharacterBody3D, color: Color) -> void:
	if enemy_system != null:
		enemy_system.set_enemy_color(enemy, color)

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
	var player_scale = _get_character_visual_scale(character_data)
	if not character_data.is_empty():
		if character_data.has("color"):
			player_color = character_data["color"]
		if character_data.has("scale"):
			player_scale = character_data["scale"]

	var mesh = MeshInstance3D.new()
	mesh.name = "BodyMesh"
	var capsule = CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 1.6
	mesh.mesh = capsule
	var material = StandardMaterial3D.new()
	material.albedo_color = player_color
	mesh.material_override = material
	mesh.scale = player_scale
	player.add_child(mesh)

	var weapon_cube = MeshInstance3D.new()
	weapon_cube.name = "WeaponColorCube"
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.28, 0.28, 0.28)
	weapon_cube.mesh = box_mesh
	weapon_cube.position = Vector3(0.58, 0.0, -0.3)
	player.add_child(weapon_cube)
	player.set_meta("weapon_visual", weapon_cube)

	var collider = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.6
	collider.shape = shape
	player.add_child(collider)
	_create_facing_indicator(player, player_color)
	add_child(player)
	_update_player_equipment_visuals()
	_update_player_visual_state()
	_update_weapon_visual()
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null and not controller.inventory_changed.is_connected(_on_inventory_changed):
		controller.inventory_changed.connect(_on_inventory_changed)

func _on_inventory_changed() -> void:
	_update_player_equipment_visuals()
	_update_weapon_visual()
	_update_quick_inventory_hud()

func _update_player_equipment_visuals() -> void:
	if player == null or not is_instance_valid(player):
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var inventory_system = controller.get_inventory_system()
	game_visuals.update_player_equipment_visuals(player, inventory_system.equipped, inventory_system.inventory)

func _get_character_visual_scale(character_data: Dictionary) -> Vector3:
	if character_data.has("scale"):
		return character_data["scale"]
	match str(character_data.get("race", "humano")):
		"elfo":
			return Vector3(1.25, 1.25, 1.25)
		"enano":
			return Vector3(0.8, 0.8, 0.8)
		_:
			return Vector3.ONE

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
		ally.set_meta("downed", false)
		ally.set_meta("bot_slot", source_slot)
		ally.set_meta("health", float(bot_data.get("max_health", 100.0)))
		ally.set_meta("max_health", float(bot_data.get("max_health", 100.0)))
		ally.set_meta("damage", 8.0 + float(bot_data.get("power", 10.0)) * 0.35)
		ally.set_meta("move_speed", CHARACTER_MOVE_SPEED)
		ally.set_meta("attack_cooldown", 0.0)
		ally.set_meta("blocking", false)
		ally.set_meta("archetype", str(bot_data.get("archetype", "físico")).to_lower())
		ally.set_meta("mana", float(bot_data.get("mana", bot_data.get("max_mana", 0.0))))
		var ranged_weapon: Dictionary = {}
		for item_id in bot_data.get("loadout", {}).values():
			var bot_weapon = ItemCatalogResource.create_item(str(item_id))
			if str(bot_weapon.get("attack_mode", "")) in ["bow", "arcane_focus"]:
				ranged_weapon = bot_weapon
				break
		ally.set_meta("ranged_weapon", ranged_weapon)
		var mesh = MeshInstance3D.new()
		mesh.name = "BodyMesh"
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.48
		capsule.height = 1.6
		mesh.mesh = capsule
		var material = StandardMaterial3D.new()
		var bot_color = bot_data.get("color", Color(0.2, 0.7, 1.0))
		material.albedo_color = bot_color
		mesh.material_override = material
		mesh.scale = _get_character_visual_scale(bot_data)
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
		var bot_equipped: Dictionary = {}
		for slot_name in bot_data.get("loadout", {}):
			var bot_item = ItemCatalogResource.create_item(str(bot_data["loadout"][slot_name]))
			if not bot_item.is_empty():
				bot_equipped[slot_name] = bot_item
		game_visuals.update_player_equipment_visuals(ally, bot_equipped, bot_data.get("inventory", []))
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
	health_orb_system.spawn(orb_position, heal_amount)
	health_orbs = health_orb_system.orbs

func _handle_health_orbs() -> void:
	health_orb_system.player = player
	health_orb_system.allied_bots = allied_bots
	health_orb_system.orbs = health_orbs
	health_orb_system.process_pickups()
	health_orbs = health_orb_system.orbs

func _spawn_horde() -> void:
	_start_wave()

func _create_hud() -> void:
	gameplay_hud = GameplayHUDSystem.new()
	gameplay_hud.setup(self, MISSION_KILL_TARGET)

func _update_quick_inventory_hud() -> void:
	if gameplay_hud != null:
		gameplay_hud.update_quick_inventory()

func _use_quick_inventory_item(index: int) -> void:
	if index < 0 or index >= quick_inventory_categories.size():
		return
	var category_items = _get_quick_category_items(index)
	if category_items.is_empty():
		quick_inventory_message.text = "Ese espacio está vacío"
		return
	var selected_item_index = quick_consumable_index if index == 3 else 0
	if selected_item_index >= category_items.size():
		selected_item_index = 0
	var item = category_items[selected_item_index]
	var item_type = str(item.get("type", ""))
	if item_type not in ["potion", "scroll"]:
		quick_inventory_message.text = "Espacio seleccionado: %s" % item.get("name", "Arma")
		return
	_apply_temporary_item(item)
	_consume_quick_item(item)
	quick_inventory_message.text = "Usaste %s" % item.get("name", "Objeto")

func _apply_temporary_item(item: Dictionary) -> void:
	var effects = item.get("effects", {})
	temporary_power_bonus = float(effects.get("power", 0.0))
	temporary_speed_bonus = float(effects.get("agility", 0.0)) * 0.15
	temporary_buff_time = float(effects.get("duration", 0.0))
	status_label.text = "Efecto activo: %s (%.0f s)" % [item.get("name", "Poción"), temporary_buff_time]

func _on_return_to_lobby() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.lobby_bot_slots.clear() # Limpiamos los bots para poder seleccionarlos de nuevo
		
	if ResourceLoader.exists("res://scenes/Campaign/Lobby.tscn"):
		get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_next_mission_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var next_mission = CampaignRouterSystem.advance_to_next_mission(game_state)
	if next_mission == null or next_mission.scene == null:
		return
	get_tree().change_scene_to_packed(next_mission.scene)

func _on_retry_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var mission = CampaignRouterSystem.get_current_mission(game_state)
	if mission != null and mission.scene != null:
		get_tree().change_scene_to_packed(mission.scene)
	elif ResourceLoader.exists("res://scenes/Gameplay/Game.tscn"):
		get_tree().change_scene_to_file("res://scenes/Gameplay/Game.tscn")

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
	wall_occlusion.setup(self, camera_3d, player, enemies)
	wall_occlusion.register_walls()

func _update_wall_occlusion() -> void:
	wall_occlusion.player = player
	wall_occlusion.enemies = enemies
	wall_occlusion.update_occlusion()

func _update_hud() -> void:
	if gameplay_hud != null:
		gameplay_hud.refresh()


func _result_message(result: String) -> void:
	if gameplay_hud != null:
		gameplay_hud.show_result(result)
