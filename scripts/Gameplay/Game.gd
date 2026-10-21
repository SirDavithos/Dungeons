class_name Game
extends Node3D

const GameplayHUDSystem = preload("res://scripts/Gameplay/HUD/GameplayHUD.gd")
const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const GameEnemySystemScript = preload("res://scripts/Gameplay/Enemies/GameEnemySystem.gd")
const MissionFlowScript = preload("res://scripts/Gameplay/Missions/MissionFlow.gd")
const ItemCatalogResource = preload("res://scripts/Systems/Inventory/ItemCatalog.gd")
const GameVisualsScript = preload("res://scripts/Gameplay/Systems/GameVisuals.gd")

@onready var camera_3d: Camera3D = $Camera3D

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
const MAX_LOBBY_ALLIES: int = 3
const PARTY_MEMBER_REVIVE_HEALTH_RATIO: float = 0.35
const PARTY_MEMBER_MAX_FALLS: int = 3
const VOID_FALL_THRESHOLD: float = -10.0

@onready var world_label: Label3D = $Label3D

var player: CharacterBody3D
var enemies: Array[CharacterBody3D] = []
var allied_bots: Array[CharacterBody3D] = []
var remote_players: Dictionary = {}
var network_player_sync_timer: float = 0.0
var network_enemies: Dictionary = {}
var next_network_enemy_id: int = 0
var last_session_state: Dictionary = {}
var network_session_state_timer: float = 0.0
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
var bandage_target: CharacterBody3D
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
	var inventory_controller = get_node_or_null("/root/InventoryController")
	if inventory_controller != null and game_state != null and game_state.selected_character_slot >= 0:
		if not inventory_controller.activate_selected_character():
			push_error("Cannot start mission: selected character inventory could not be activated.")
	_apply_selected_character_loadout()
	_spawn_player()
	_spawn_lobby_bots()
	_sync_network_party_players()
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_network_game():
		if not room_manager.room_players_changed.is_connected(_sync_network_party_players):
			room_manager.room_players_changed.connect(_sync_network_party_players)
	enemy_system = GameEnemySystemScript.new()
	enemy_system.setup(self)
	if current_mission_id != "temple" and _simulates_enemies():
		_start_wave()
	game_camera.setup(self, camera_3d)
	game_camera.place_at_player(player)
	wall_occlusion.setup(self, camera_3d, player, enemies)
	health_orb_system.setup(self, player, allied_bots)
	_register_occlusion_walls()
	_create_hud()
	_update_hud()
	world_label.text = "%s - %s" % [_localized_mission_title(), tr("UI_WAVE_NUMBER") % 1]
	camera_3d.position = player.position + CAMERA_OFFSET
	camera_3d.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _play_level_music(path: String) -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music(path)

func _localized_mission_title() -> String:
	match current_mission_id:
		"bastion":
			return tr("UI_MISSION_BASTION")
		"gharok":
			return tr("UI_MISSION_GHAROK")
		"temple":
			return tr("UI_TEMPLE_RITUAL_PYRAMID")
	return current_mission_name

func _is_network_game() -> bool:
	var game_state = get_node_or_null("/root/GameState")
	var room_manager = get_node_or_null("/root/RoomManager")
	return (
		game_state != null
		and game_state.current_mode == "multiplayer"
		and room_manager != null
		and room_manager.is_session_active()
	)

# Los enemigos solo se simulan en el anfitrión. Los clientes reciben réplicas.
func _simulates_enemies() -> bool:
	return not _is_network_game() or multiplayer.is_server()

func _process(delta: float) -> void:
	if player == null:
		return

	_update_network_player_sync(delta)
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

	_update_party_safe_positions()
	if _simulates_enemies() and current_mission_id == "gharok":
		_update_gharok_objective()
	_handle_fallen_entities()
	_handle_health_orbs()
	
	if _simulates_enemies() and wave_transition_active:
		wave_transition_timer -= delta
		if wave_transition_timer <= 0.0:
			wave_transition_active = false
			if current_wave >= _get_total_waves_for_mission():
				victory = true
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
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
		if _simulates_enemies():
			_handle_allied_ai(delta)
		_update_player_visual_state()
		if _simulates_enemies():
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
	if player.get_meta("downed", false) or player.get_meta("dead", false):
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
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
	if quick_inventory_category != 2:
		_reset_bandage_progress()
		return false
	var healing_items = _get_quick_category_items(2)
	var bandage = healing_items[0] if not healing_items.is_empty() else {}
	if str(bandage.get("type", "")) != "bandage":
		_reset_bandage_progress()
		return false

	var target: CharacterBody3D
	if Input.is_action_pressed("defend_parry"):
		target = _find_nearby_wounded_ally()
	elif Input.is_action_pressed("attack_primary") and not player.get_meta("downed", false) and player_health < player_max_health:
		target = player
	if target == null:
		_reset_bandage_progress()
		return false

	if bandage_target != target:
		_reset_bandage_progress()
		bandage_target = target
	bandage_active = true
	bandage_progress += delta
	var use_time = float(bandage.get("effects", {}).get("use_time", 2.0))
	_set_action_progress("UI_ACTION_USING_BANDAGE", bandage_progress / use_time)
	if bandage_progress >= use_time:
		var heal_amount = float(bandage.get("effects", {}).get("heal", 40.0))
		if target == player:
			player_health = min(player_max_health, player_health + heal_amount)
			player.set_meta("health", player_health)
		else:
			target.set_meta("health", minf(
				float(target.get_meta("max_health", 100.0)),
				float(target.get_meta("health", 0.0)) + heal_amount
			))
			_update_ally_health_bar(target)
		_consume_quick_item(bandage)
		status_label.text = tr("UI_BANDAGE_COMPLETED")
		_reset_bandage_progress()
	return true

func _find_nearby_wounded_ally() -> CharacterBody3D:
	var nearest_ally: CharacterBody3D
	var nearest_distance := ALLY_INTERACTION_RANGE
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		if not ally.get_meta("alive", false) or ally.get_meta("downed", false) or ally.get_meta("dead", false):
			continue
		var health := float(ally.get_meta("health", 100.0))
		if health >= float(ally.get_meta("max_health", 100.0)):
			continue
		var distance := player.global_position.distance_to(ally.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_ally = ally
	return nearest_ally

func _reset_bandage_progress() -> void:
	bandage_active = false
	bandage_progress = 0.0
	bandage_target = null
	_clear_action_progress()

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
	var action_key = "UI_ACTION_REVIVING_ALLY" if is_ally else str(target.get_meta("interaction_label", "UI_ACTION_INTERACTING"))
	var action_args: Array = [target.name] if is_ally else []
	_set_action_progress(action_key, interaction_progress / duration, action_args)
	if interaction_progress >= duration:
		if is_ally:
			_revive_party_member(target as CharacterBody3D)
		elif target.has_method("interact"):
			target.call("interact", player)
		_cancel_held_interaction()
		interaction_wait_for_release = true
	return true

func _find_interaction_target() -> Node3D:
	var nearest_target: Node3D
	var nearest_distance := INF
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.get_meta("downed", false) or ally.get_meta("dead", false):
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

func _revive_party_member(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member) or not member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("alive", true)
	var restored_health := maxf(
		1.0,
		float(member.get_meta("max_health", player_max_health if member == player else 100.0)) * PARTY_MEMBER_REVIVE_HEALTH_RATIO
	)
	if member == player:
		player_health = restored_health
		member.set_meta("health", restored_health)
	else:
		member.set_meta("health", restored_health)
	member.rotation.z = 0.0
	member.position.y = maxf(member.position.y, 0.9)
	member.velocity = Vector3.ZERO
	if member == player:
		player_blocking = false
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null:
		collider.set_deferred("disabled", false)
	var body_mesh = member.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh != null:
		body_mesh.visible = true
	_update_ally_health_bar(member)
	status_label.text = tr("UI_ALLY_REVIVED") % member.get_meta("display_name", member.name)

func _try_bot_rescue_party_member(rescuer: CharacterBody3D, delta: float) -> bool:
	if rescuer == null or not is_instance_valid(rescuer) or not rescuer.get_meta("alive", false):
		return false
	var rescue_target: CharacterBody3D
	if player != null and player.get_meta("downed", false) and not player.get_meta("dead", false):
		rescue_target = player
	else:
		var nearest_distance := INF
		for candidate in allied_bots:
			if candidate == null or not is_instance_valid(candidate) or candidate == rescuer:
				continue
			if not candidate.get_meta("downed", false) or candidate.get_meta("dead", false):
				continue
			var distance := rescuer.global_position.distance_to(candidate.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				rescue_target = candidate
	if rescue_target == null:
		rescuer.set_meta("rescue_progress", 0.0)
		return false

	var nearest_rescuer: CharacterBody3D
	var nearest_rescuer_distance := INF
	for candidate in allied_bots:
		if candidate == null or not is_instance_valid(candidate) or not candidate.get_meta("alive", false):
			continue
		var distance := candidate.global_position.distance_to(rescue_target.global_position)
		if distance < nearest_rescuer_distance:
			nearest_rescuer_distance = distance
			nearest_rescuer = candidate
	if nearest_rescuer != rescuer:
		rescuer.set_meta("rescue_progress", 0.0)
		return false

	var rescue_offset := rescue_target.global_position - rescuer.global_position
	rescue_offset.y = 0.0
	if rescue_offset.length() > ALLY_INTERACTION_RANGE:
		rescuer.set_meta("rescue_progress", 0.0)
		var direction := rescue_offset.normalized()
		rescuer.velocity.x = direction.x * float(rescuer.get_meta("move_speed", CHARACTER_MOVE_SPEED))
		rescuer.velocity.z = direction.z * float(rescuer.get_meta("move_speed", CHARACTER_MOVE_SPEED))
		rescuer.velocity.y -= 18.0 * delta
		if rescuer.is_on_floor() and rescuer.velocity.y < 0.0:
			rescuer.velocity.y = 0.0
		rescuer.look_at(rescue_target.global_position, Vector3.UP)
		rescuer.move_and_slide()
		return true

	rescuer.velocity = Vector3.ZERO
	rescuer.move_and_slide()
	var rescue_progress := float(rescuer.get_meta("rescue_progress", 0.0)) + delta
	rescuer.set_meta("rescue_progress", rescue_progress)
	_set_action_progress(
		"UI_ACTION_REVIVING_ALLY",
		rescue_progress / ALLY_REVIVE_TIME,
		[str(rescue_target.get_meta("display_name", rescue_target.name))]
	)
	if rescue_progress >= ALLY_REVIVE_TIME:
		_revive_party_member(rescue_target)
		rescuer.set_meta("rescue_progress", 0.0)
		_clear_action_progress()
	return true

func _cancel_held_interaction() -> void:
	interaction_target = null
	interaction_progress = 0.0
	_clear_action_progress()

func _set_action_progress(action_key: String, progress: float, format_args: Array = []) -> void:
	if gameplay_hud != null:
		gameplay_hud.set_action_progress(action_key, progress, format_args)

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
	hit_indicator.text = tr(_hit_direction_key(direction_name)) + " x%.1f" % damage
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
		status_label.text = tr("UI_NO_EQUIPPED_WEAPON")
		return
	var selected_data = _get_selected_character_data()
	var archetype = str(selected_data.get("archetype", "físico")).to_lower()
	var is_mage = archetype in ["mágico", "magical"]
	var attack_mode = str(active_weapon.get("attack_mode", "melee"))
	if attack_mode == "bow" and archetype not in ["físico", "physical"]:
		status_label.text = tr("UI_BOW_REQUIRES_PHYSICAL")
		return
	var is_bow = attack_mode == "bow"
	var is_magic_ranged = attack_mode == "arcane_focus" and is_mage
	var is_ranged = is_bow or is_magic_ranged
	var attack_range = float(active_weapon.get("attack_range", 2.8)) if is_ranged else 2.8
	var aim_direction = _get_mouse_world_direction()
	var target = _nearest_aimed_enemy(attack_range, aim_direction) if is_ranged else _nearest_enemy()
	if target == null:
		status_label.text = tr("UI_AIM_ENEMY_IN_RANGE") if is_ranged else tr("UI_NO_TARGETS")
		return
	if player.global_position.distance_to(target.global_position) > attack_range:
		status_label.text = tr("UI_OUT_OF_RANGE")
		return
	if is_bow and int(active_weapon.get("ammo", 0)) <= 0:
		status_label.text = tr("UI_NO_ARROWS")
		return
	var mana_cost = float(active_weapon.get("mana_cost", 0.0)) if is_magic_ranged else 0.0
	if player_mana < mana_cost:
		status_label.text = tr("UI_NOT_ENOUGH_MANA")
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
	if _simulates_enemies():
		target.set_meta("health", health)
	else:
		# El cliente no aplica daño: lo solicita al anfitrión, dueño de los enemigos.
		var target_network_id := int(target.get_meta("network_enemy_id", -1))
		if target_network_id >= 0:
			_request_enemy_damage.rpc_id(1, target_network_id, damage)
	_show_hit_indicator(target, hit_direction, damage)
	if is_ranged:
		var projectile_color: Color = active_weapon.get("icon_color", Color.WHITE)
		_show_ranged_projectile(target, projectile_color)
	player_attack_cooldown = 0.45 / max(0.25, attack_speed)
	if is_bow:
		status_label.text = tr("UI_ARROW_ATTACK_STATUS") % [
			tr(_hit_direction_key(hit_direction)),
			int(active_weapon.get("ammo", 0)),
			int(active_weapon.get("max_ammo", 15)),
		]
	elif is_magic_ranged:
		status_label.text = tr("UI_SPELL_ATTACK_STATUS") % [tr(_hit_direction_key(hit_direction)), mana_cost]
	else:
		status_label.text = tr("UI_MELEE_HIT_STATUS") % tr(_hit_direction_key(hit_direction))
	if _simulates_enemies() and health <= 0.0:
		target.set_meta("alive", false)
		target.visible = false
		target.position.y = -100.0
		enemies_killed += 1
		wave_kills += 1
		status_label.text = tr("UI_ENEMY_FALLEN")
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
	status_label.text = tr("UI_PARRY_ACTIVE")

func _hit_direction_key(direction_name: String) -> String:
	match direction_name:
		"Frontal":
			return "UI_HIT_DIRECTION_FRONT"
		"Trasero":
			return "UI_HIT_DIRECTION_BACK"
		"Lateral":
			return "UI_HIT_DIRECTION_SIDE"
	return direction_name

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
	if target.get_meta("downed", false) or target.get_meta("dead", false):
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
			status_label.text = tr("UI_PERFECT_PARRY")
			if next_health <= 0.0:
				enemy.set_meta("alive", false)
				enemy.visible = false
				enemy.position.y = -100.0
				enemies_killed += 1
				wave_kills += 1
				status_label.text = tr("UI_ENEMY_FALLEN")
			return

		var incoming_damage_to_player: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(attack_direction)
		if enemy.get_meta("boss", false):
			var pattern = enemy.get_meta("attack_pattern", "slam")
			if pattern == "charge":
				incoming_damage_to_player *= 1.35
				status_label.text = tr("UI_GHAROK_CHARGE_ATTACK")
			elif pattern == "sweep":
				incoming_damage_to_player *= 1.2
				status_label.text = tr("UI_GHAROK_SWEEP_ATTACK")
			else:
				status_label.text = tr("UI_GHAROK_SLAM_ATTACK")
			incoming_damage_to_player *= 1.4
		incoming_damage_to_player *= max(0.25, 1.0 - _get_equipped_armor_value() * 0.02)
		_degrade_equipped_armor()
		if player_blocking and attack_direction == "Frontal":
			incoming_damage_to_player *= player_block_multiplier
			status_label.text = tr("UI_BLOCKING")
		else:
			if not enemy.get_meta("boss", false):
				status_label.text = tr("UI_DAMAGE_RECEIVED_DIRECTION") % tr(_hit_direction_key(attack_direction))

		_apply_party_member_damage(player, incoming_damage_to_player)
		enemy_attack_timer = 1.0
		return

	var target_attack_direction = _relative_hit_direction(enemy, target)
	var incoming_damage_to_target: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(target_attack_direction)
	if target.get_meta("ally", false):
		_apply_party_member_damage(target, incoming_damage_to_target)
	else:
		var target_health = float(target.get_meta("health", 100.0)) - incoming_damage_to_target
		target.set_meta("health", target_health)
		if target_health <= 0.0:
			target.set_meta("alive", false)
			target.visible = false
			target.position.y = -100.0
	enemy_attack_timer = 1.0

func _apply_party_member_damage(member: CharacterBody3D, damage: float) -> void:
	if member == null or not is_instance_valid(member) or member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if damage > 0.0:
		_interrupt_party_rescue(member)
	var is_controlled_player := member == player
	var health := player_health if is_controlled_player else float(member.get_meta("health", 100.0))
	health = maxf(0.0, health - damage)
	if is_controlled_player:
		player_health = health
		member.set_meta("health", health)
	else:
		member.set_meta("health", health)
	if health <= 0.0:
		_down_party_member(member)

func _interrupt_party_rescue(rescuer: CharacterBody3D) -> void:
	if rescuer == player:
		if interaction_target != null and is_instance_valid(interaction_target) and interaction_target.get_meta("ally", false) and interaction_target.get_meta("downed", false):
			_cancel_held_interaction()
		return
	if not rescuer.has_meta("rescue_progress") or float(rescuer.get_meta("rescue_progress", 0.0)) <= 0.0:
		return
	rescuer.set_meta("rescue_progress", 0.0)
	_clear_action_progress()

func _down_party_member(member: CharacterBody3D) -> void:
	var fall_count := int(member.get_meta("fall_count", 0)) + 1
	member.set_meta("fall_count", fall_count)
	member.velocity = Vector3.ZERO
	if member == player:
		player_health = 0.0
		member.set_meta("health", 0.0)
		player_blocking = false
		_reset_bandage_progress()
		_cancel_held_interaction()
	else:
		member.set_meta("health", 0.0)
	if fall_count >= PARTY_MEMBER_MAX_FALLS:
		member.set_meta("downed", false)
		member.set_meta("critical", false)
		member.set_meta("alive", false)
		member.set_meta("dead", true)
		member.visible = false
		member.position.y = -100.0
		var dead_collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if dead_collider != null:
			dead_collider.set_deferred("disabled", true)
		if _is_party_wiped():
			_end_mission_in_defeat()
		return

	member.set_meta("alive", false)
	member.set_meta("downed", true)
	member.set_meta("critical", fall_count == PARTY_MEMBER_MAX_FALLS - 1)
	member.set_meta("dead", false)
	member.rotation.z = PI * 0.5
	member.position.y = maxf(member.position.y, 0.9)
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null and member != player:
		collider.set_deferred("disabled", true)
	status_label.text = tr("UI_ALLY_DOWNED_HOLD_INTERACT") % str(member.get_meta("display_name", member.name))
	_update_ally_health_bar(member)
	if _is_party_wiped():
		_end_mission_in_defeat()

func _is_party_wiped() -> bool:
	if player != null and is_instance_valid(player):
		if player.get_meta("alive", false) and not player.get_meta("downed", false) and not player.get_meta("dead", false):
			return false
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally):
			if ally.get_meta("alive", false) and not ally.get_meta("downed", false) and not ally.get_meta("dead", false):
				return false
	return true

func _end_mission_in_defeat() -> void:
	if defeat:
		return
	defeat = true
	world_label.text = tr("UI_MISSION_FAILED")
	status_label.text = tr("UI_DEFEAT")
	_result_message("Misión fallida")

func _check_mission_end() -> void:
	if victory or defeat or wave_transition_active:
		return
		
	# Regla exclusiva para las Minas de Gharok
	if current_mission_id == "gharok":
		if goal_reached and boss_enemy != null and is_instance_valid(boss_enemy):
			if not boss_enemy.get_meta("alive", false) and (boss_enemy.get_meta("defeated_by_player", true) or boss_enemy.get_meta("fell", false)):
				victory = true
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
				_result_message("Misión completada")
			return
		return

	# Regla para la Pirámide del Ritual en su oleada final (Jefe)
	if current_mission_id == "temple" and current_wave >= _get_total_waves_for_mission():
		if boss_enemy != null and is_instance_valid(boss_enemy):
			if not boss_enemy.get_meta("alive", false) or boss_enemy.position.y < -10.0:
				victory = true
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
				_result_message("Misión completada")
			return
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
				world_label.text = tr("UI_MISSION_COMPLETED")
				status_label.text = tr("UI_MISSION_COMPLETED")
				_result_message("Misión completada")
			return
			
		wave_transition_active = true
		wave_transition_timer = 2.2
		world_label.text = tr("UI_WAVE_COMPLETED") % current_wave
		status_label.text = tr("UI_PREPARING_NEXT_WAVE")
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
		status_label.text = tr("UI_GHAROK_FINAL_ROOM_BOSS")
		_spawn_final_boss()
		return
	if not goal_reached:
		status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
		world_label.text = "%s - %s" % [_localized_mission_title(), tr("UI_GHAROK_ACCESS_CORRIDOR")]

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
	world_label.text = "%s - %s" % [_localized_mission_title(), tr("UI_GHAROK_ACCESS_CORRIDOR")]
	if status_label != null:
		status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
	if objective_label != null:
		objective_label.text = tr("UI_GHAROK_REACH_FINAL_ROOM")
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
	player.set_meta("alive", true)
	player.set_meta("ally", true)
	player.set_meta("downed", false)
	player.set_meta("critical", false)
	player.set_meta("dead", false)
	player.set_meta("fall_count", 0)
	player.set_meta("health", player_health)
	player.set_meta("max_health", player_max_health)
	player.set_meta("last_safe_position", player.position)

	var character_data = _get_selected_character_data()
	player.set_meta("character_data", character_data.duplicate(true))
	player.set_meta("character_name", str(character_data.get("name", "Player")))
	player.set_meta("archetype", str(character_data.get("archetype", "físico")).to_lower())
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
	var room_manager = get_node_or_null("/root/RoomManager")
	var network_session: bool = _is_network_game()
	# Los clientes no simulan a los aliados del anfitrión: sus posiciones y su
	# combate son autoritativos del host, así que aquí no se crean bots.
	if network_session and not multiplayer.is_server():
		return
	var bot_entries: Array[Dictionary] = []
	if network_session:
		bot_entries = room_manager.get_party_bot_profiles()
	else:
		for bot_slot_index in range(game_state.lobby_bot_slots.size()):
			var source_slot := int(game_state.lobby_bot_slots[bot_slot_index])
			var bot_data = manager.get_character(source_slot)
			if bot_data == null:
				continue
			bot_entries.append({
				"party_slot": bot_slot_index + 1,
				"source_slot": source_slot,
				"character_data": bot_data,
			})

	var spawned_character_slots: Array[int] = []
	for bot_entry in bot_entries:
		var source_slot := int(bot_entry.get("source_slot", -1))
		var party_slot_index := int(bot_entry.get("party_slot", -1))
		var bot_data: Dictionary = bot_entry.get("character_data", {})
		if bot_data.is_empty():
			continue
		if not network_session and (source_slot < 0 or source_slot >= manager.MAX_SLOTS):
			continue
		if (not network_session and source_slot == game_state.selected_character_slot) or source_slot in spawned_character_slots:
			continue
		if spawned_character_slots.size() >= MAX_LOBBY_ALLIES:
			continue
		spawned_character_slots.append(source_slot)
		var ally = CharacterBody3D.new()
		ally.name = "LobbyBot_%d" % party_slot_index
		ally.position = player.position + Vector3(1.6 + party_slot_index * 1.6, 1.2, 0.0)
		ally.set_meta("alive", true)
		ally.set_meta("ally", true)
		ally.set_meta("downed", false)
		ally.set_meta("critical", false)
		ally.set_meta("dead", false)
		ally.set_meta("fall_count", 0)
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
		ally.set_meta("last_safe_position", ally.global_position)
		var bot_equipped: Dictionary = {}
		for slot_name in bot_data.get("loadout", {}):
			var bot_item = ItemCatalogResource.create_item(str(bot_data["loadout"][slot_name]))
			if not bot_item.is_empty():
				bot_equipped[slot_name] = bot_item
		game_visuals.update_player_equipment_visuals(ally, bot_equipped, bot_data.get("inventory", []))
		allied_bots.append(ally)

func _sync_network_party_players() -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if player == null:
		return
	_prune_invalid_allies()
	var local_peer_id := multiplayer.get_unique_id()
	var active_peer_ids: Array[int] = []
	if _is_network_game():
		for player_info in room_manager.room_players:
			var peer_id := int(player_info.get("peer_id", -1))
			if peer_id == local_peer_id:
				continue
			active_peer_ids.append(peer_id)
			var remote_actor_valid: bool = remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id])
			if not remote_actor_valid:
				var character_data: Dictionary = player_info.get("character_data", {})
				if character_data.is_empty():
					continue
				_spawn_remote_player(peer_id, player_info, character_data)
			elif is_instance_valid(remote_players[peer_id]):
				var remote_actor := remote_players[peer_id] as CharacterBody3D
				remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	for peer_id in remote_players.keys():
		if int(peer_id) in active_peer_ids:
			continue
		var remote_actor := remote_players[peer_id] as CharacterBody3D
		if is_instance_valid(remote_actor):
			allied_bots.erase(remote_actor)
			remote_actor.queue_free()
		remote_players.erase(peer_id)

func _prune_invalid_allies() -> void:
	for index in range(allied_bots.size() - 1, -1, -1):
		var ally := allied_bots[index]
		if ally == null or not is_instance_valid(ally):
			allied_bots.remove_at(index)

func _spawn_remote_player(peer_id: int, player_info: Dictionary, character_data: Dictionary) -> void:
	var party_slot := int(player_info.get("party_slot", 1))
	var remote_actor := CharacterBody3D.new()
	remote_actor.name = "RemotePlayer_%d" % peer_id
	remote_actor.position = player.position + Vector3(1.6 + party_slot * 1.6, 1.2, 0.0)
	remote_actor.set_meta("alive", true)
	remote_actor.set_meta("ally", true)
	remote_actor.set_meta("network_player", true)
	remote_actor.set_meta("peer_id", peer_id)
	remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	remote_actor.set_meta("downed", false)
	remote_actor.set_meta("critical", false)
	remote_actor.set_meta("dead", false)
	remote_actor.set_meta("fall_count", 0)
	remote_actor.set_meta("health", float(character_data.get("max_health", 100.0)))
	remote_actor.set_meta("max_health", float(character_data.get("max_health", 100.0)))

	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.5
	capsule.height = 1.6
	body_mesh.mesh = capsule
	var player_color: Color = character_data.get("color", Color(0.2, 0.7, 1.0))
	var material := StandardMaterial3D.new()
	material.albedo_color = player_color
	body_mesh.material_override = material
	body_mesh.scale = _get_character_visual_scale(character_data)
	remote_actor.add_child(body_mesh)

	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.6
	collider.shape = shape
	remote_actor.add_child(collider)
	_create_facing_indicator(remote_actor, player_color)
	_create_ally_health_bar(remote_actor)
	add_child(remote_actor)
	remote_actor.set_meta("last_safe_position", remote_actor.global_position)
	remote_players[peer_id] = remote_actor
	allied_bots.append(remote_actor)

func _update_network_player_sync(delta: float) -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if not _is_network_game():
		return
	network_player_sync_timer -= delta
	if network_player_sync_timer > 0.0:
		return
	network_player_sync_timer = 0.1
	_sync_network_party_players()
	if multiplayer.is_server():
		_send_enemy_snapshot()
		network_session_state_timer += 0.1
		if network_session_state_timer >= 1.0:
			# Reenvío periódico: el cliente puede no haber cargado la escena aún.
			network_session_state_timer = 0.0
			last_session_state = {}
		_send_session_state()
	var local_peer_id := multiplayer.get_unique_id()
	if room_manager.is_host:
		_broadcast_player_transform.rpc(local_peer_id, player.global_position, player.rotation.y)
	else:
		_submit_player_transform.rpc_id(1, local_peer_id, player.global_position, player.rotation.y)

func _send_enemy_snapshot() -> void:
	var snapshot: Array = []
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		var enemy_id := _ensure_network_enemy_id(enemy)
		var enemy_position := enemy.global_position
		snapshot.append({
			"id": enemy_id,
			"kind": _network_enemy_kind(enemy),
			"p": [enemy_position.x, enemy_position.y, enemy_position.z],
			"h": float(enemy.get_meta("health", 0.0)),
			"mh": float(enemy.get_meta("max_health", 0.0)),
			"a": bool(enemy.get_meta("alive", false)),
		})
	_sync_enemy_snapshot.rpc(snapshot)

func _ensure_network_enemy_id(enemy: CharacterBody3D) -> int:
	if enemy.has_meta("network_enemy_id"):
		return int(enemy.get_meta("network_enemy_id"))
	next_network_enemy_id += 1
	enemy.set_meta("network_enemy_id", next_network_enemy_id)
	return next_network_enemy_id

func _network_enemy_kind(enemy: CharacterBody3D) -> String:
	var explicit_kind := str(enemy.get_meta("network_kind", ""))
	if not explicit_kind.is_empty():
		return explicit_kind
	if enemy.get_meta("boss", false):
		if str(enemy.get_meta("attack_pattern", "")) == "ritual":
			return "ritual_boss"
		return "boss"
	return str(enemy.get_meta("type", "raider"))

@rpc("authority", "call_remote", "unreliable")
func _sync_enemy_snapshot(snapshot: Array) -> void:
	if not _is_network_game() or multiplayer.is_server():
		return
	var seen: Dictionary = {}
	for entry in snapshot:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var enemy_id := int(entry.get("id", -1))
		if enemy_id < 0:
			continue
		seen[enemy_id] = true
		var is_new := false
		var enemy := network_enemies.get(enemy_id) as CharacterBody3D
		if enemy == null or not is_instance_valid(enemy):
			enemy = _spawn_enemy_replica(str(entry.get("kind", "raider")))
			if enemy == null:
				continue
			is_new = true
			enemy.set_meta("network_enemy_id", enemy_id)
			enemy.set_meta("network_replica", true)
			enemy.name = "NetworkEnemy_%d" % enemy_id
			network_enemies[enemy_id] = enemy
			enemies.append(enemy)
			if enemy.get_meta("boss", false):
				boss_enemy = enemy
		var alive := bool(entry.get("a", true))
		var packed = entry.get("p", [])
		if packed is Array and packed.size() == 3:
			var target_position := Vector3(float(packed[0]), float(packed[1]), float(packed[2]))
			if alive and not is_new:
				enemy.global_position = enemy.global_position.lerp(target_position, 0.35)
			else:
				# Primera aparición o muerte: posición exacta, sin interpolar.
				enemy.global_position = target_position
		enemy.set_meta("health", float(entry.get("h", 0.0)))
		var reported_max_health := float(entry.get("mh", 0.0))
		if reported_max_health > 0.0:
			enemy.set_meta("max_health", reported_max_health)
		enemy.set_meta("alive", alive)
		enemy.visible = alive
		if not alive and boss_enemy == enemy:
			boss_enemy = null
	for enemy_id in network_enemies.keys():
		if seen.has(enemy_id):
			continue
		var stale := network_enemies[enemy_id] as CharacterBody3D
		if stale != null and is_instance_valid(stale):
			enemies.erase(stale)
			if boss_enemy == stale:
				boss_enemy = null
			stale.queue_free()
		network_enemies.erase(enemy_id)

func _spawn_enemy_replica(kind: String) -> CharacterBody3D:
	return enemy_system.spawn_replica(kind) if enemy_system != null else null

func _send_session_state() -> void:
	var state := {
		"wave": current_wave,
		"total": wave_total,
		"kills": wave_kills,
		"total_kills": enemies_killed,
		"goal": goal_reached,
		"world": world_label.text if world_label != null else "",
		"status": status_label.text if status_label != null else "",
		"objective": objective_label.text if objective_label != null else "",
		"victory": victory,
		"defeat": defeat,
	}
	if state == last_session_state:
		return
	last_session_state = state.duplicate(true)
	_sync_session_state.rpc(state)

@rpc("authority", "call_remote", "reliable")
func _sync_session_state(state: Dictionary) -> void:
	if not _is_network_game() or multiplayer.is_server():
		return
	current_wave = int(state.get("wave", current_wave))
	wave_total = int(state.get("total", wave_total))
	wave_kills = int(state.get("kills", wave_kills))
	enemies_killed = int(state.get("total_kills", enemies_killed))
	goal_reached = bool(state.get("goal", goal_reached))
	if world_label != null:
		world_label.text = str(state.get("world", world_label.text))
	if status_label != null:
		status_label.text = str(state.get("status", status_label.text))
	if objective_label != null:
		objective_label.text = str(state.get("objective", objective_label.text))
	if bool(state.get("victory", false)) and not victory:
		victory = true
		_result_message("Misión completada")
	if bool(state.get("defeat", false)) and not defeat:
		defeat = true
		_result_message("Misión fallida")

func _find_enemy_by_network_id(enemy_id: int) -> CharacterBody3D:
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if int(enemy.get_meta("network_enemy_id", -1)) == enemy_id:
			return enemy
	return null

@rpc("any_peer", "call_remote", "reliable")
func _request_enemy_damage(enemy_id: int, damage: float) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() <= 1:
		return
	var enemy := _find_enemy_by_network_id(enemy_id)
	if enemy == null or not enemy.get_meta("alive", false):
		return
	var applied := clampf(damage, 0.0, 250.0)
	var health := float(enemy.get_meta("health", 12.0)) - applied
	enemy.set_meta("health", health)
	_show_hit_indicator(enemy, "Frontal", applied)
	if health > 0.0:
		return
	enemy.set_meta("alive", false)
	enemy.visible = false
	enemy.position.y = -100.0
	enemies_killed += 1
	wave_kills += 1
	if boss_enemy == enemy:
		boss_enemy.set_meta("alive", false)
		_check_mission_end()

@rpc("any_peer", "call_remote", "unreliable")
func _submit_player_transform(peer_id: int, new_position: Vector3, yaw: float) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	_apply_remote_player_transform(peer_id, new_position, yaw)
	_broadcast_player_transform.rpc(peer_id, new_position, yaw)

@rpc("authority", "call_remote", "unreliable")
func _broadcast_player_transform(peer_id: int, new_position: Vector3, yaw: float) -> void:
	_apply_remote_player_transform(peer_id, new_position, yaw)

func _apply_remote_player_transform(peer_id: int, new_position: Vector3, yaw: float) -> void:
	if not remote_players.has(peer_id):
		return
	var remote_actor := remote_players[peer_id] as CharacterBody3D
	if remote_actor == null or not is_instance_valid(remote_actor):
		return
	if not remote_actor.is_inside_tree() or remote_actor.is_queued_for_deletion():
		return
	remote_actor.global_position = new_position
	remote_actor.rotation.y = yaw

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
	if not ally.has_meta("health_bar_root") or not ally.has_meta("health_bar_fill"):
		return
	var root = ally.get_meta("health_bar_root") as Node3D
	var fill = ally.get_meta("health_bar_fill") as MeshInstance3D
	if root == null or fill == null:
		return
	var current_health = float(ally.get_meta("health", 100.0))
	var max_health = float(ally.get_meta("max_health", 100.0))
	var ratio = clamp(current_health / maxf(1.0, max_health), 0.0, 1.0)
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
		quick_inventory_message.text = tr("UI_QUICK_SLOT_EMPTY_MESSAGE")
		return
	var selected_item_index = quick_consumable_index if index == 3 else 0
	if selected_item_index >= category_items.size():
		selected_item_index = 0
	var item = category_items[selected_item_index]
	var item_type = str(item.get("type", ""))
	if item_type not in ["potion", "scroll"]:
		quick_inventory_message.text = tr("UI_QUICK_SLOT_SELECTED") % _localized_item_name(item)
		return
	_apply_temporary_item(item)
	_consume_quick_item(item)
	quick_inventory_message.text = tr("UI_QUICK_ITEM_USED") % _localized_item_name(item)

func _localized_item_name(item: Dictionary) -> String:
	var translation_key = ItemCatalog.get_item_name_translation_key(str(item.get("id", "")))
	if translation_key.is_empty():
		return str(item.get("name", tr("UI_ITEM_UNKNOWN")))
	return tr(translation_key)

func _apply_temporary_item(item: Dictionary) -> void:
	var effects = item.get("effects", {})
	temporary_power_bonus = float(effects.get("power", 0.0))
	temporary_speed_bonus = float(effects.get("agility", 0.0)) * 0.15
	temporary_buff_time = float(effects.get("duration", 0.0))
	status_label.text = tr("UI_TEMPORARY_EFFECT_ACTIVE") % [
		_localized_item_name(item),
		temporary_buff_time,
	]

func _on_return_to_lobby() -> void:
	if _is_network_game() and not multiplayer.is_server():
		# Un cliente no puede volver al lobby por su cuenta: abandona la sesión.
		var room_manager = get_node_or_null("/root/RoomManager")
		if room_manager != null:
			room_manager.leave_room()
		get_tree().call_deferred("change_scene_to_file", "res://scenes/Menu/MainMenu.tscn")
		return
	if not _can_control_session_flow():
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.lobby_bot_slots.clear() # Limpiamos los bots para poder seleccionarlos de nuevo
	_change_session_scene("res://scenes/Campaign/Lobby.tscn")

func _on_next_mission_pressed() -> void:
	if not _can_control_session_flow():
		return
	var game_state = get_node_or_null("/root/GameState")
	var next_mission = CampaignRouterSystem.advance_to_next_mission(game_state)
	if next_mission == null or next_mission.scene == null:
		return
	_change_session_scene(next_mission.scene.resource_path)

func _on_retry_pressed() -> void:
	if not _can_control_session_flow():
		return
	var game_state = get_node_or_null("/root/GameState")
	var mission = CampaignRouterSystem.get_current_mission(game_state)
	if mission != null and mission.scene != null:
		_change_session_scene(mission.scene.resource_path)
	else:
		_change_session_scene("res://scenes/Gameplay/Game.tscn")

func _can_control_session_flow() -> bool:
	return not _is_network_game() or multiplayer.is_server()

func _change_session_scene(target_path: String) -> void:
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		return
	if not _is_network_game():
		get_tree().change_scene_to_file(target_path)
		return
	if not multiplayer.is_server():
		return
	_sync_session_scene.rpc(target_path)
	_change_session_scene_locally(target_path)

@rpc("authority", "call_remote", "reliable")
func _sync_session_scene(target_path: String) -> void:
	_change_session_scene_locally(target_path)

func _change_session_scene_locally(target_path: String) -> void:
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		return
	if get_tree() != null:
		get_tree().paused = false
	get_tree().change_scene_to_file(target_path)

func _handle_fallen_entities() -> void:
	_handle_void_fall(player)
	if not _simulates_enemies():
		return
	for ally in allied_bots:
		_handle_void_fall(ally)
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

func _update_party_safe_positions() -> void:
	if player != null and is_instance_valid(player):
		_update_member_safe_position(player)
	for ally in allied_bots:
		_update_member_safe_position(ally)

func _update_member_safe_position(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	if not member.get_meta("alive", false) or member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if member.global_position.y < VOID_FALL_THRESHOLD or not member.is_on_floor():
		return
	member.set_meta("last_safe_position", member.global_position)

func _handle_void_fall(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	if not member.get_meta("alive", false) or member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if member.global_position.y >= VOID_FALL_THRESHOLD:
		return

	var safe_position: Vector3 = member.get_meta("last_safe_position", member.global_position)
	member.global_position = safe_position
	member.velocity = Vector3.ZERO
	_down_party_member(member)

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
