class_name Game
extends Node3D

const GameplayHUDScene = preload("res://scenes/Gameplay/HUD/GameplayHUD.tscn")
const DebugCommandsScene = preload("res://scenes/Gameplay/Systems/DebugCommands.tscn")
const PartyActorScene = preload("res://scenes/Gameplay/Actors/PartyActor.tscn")
const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const GameEnemySystemScript = preload("res://scripts/Gameplay/Enemies/GameEnemySystem.gd")
const MissionFlowScript = preload("res://scripts/Gameplay/Missions/MissionFlow.gd")
const GameVisualsScript = preload("res://scripts/Gameplay/Systems/GameVisuals.gd")
const NoiseSystemScript = preload("res://scripts/Gameplay/Systems/NoiseSystem.gd")

@onready var camera_3d: Camera3D = $Camera3D

const MISSION_KILL_TARGET: int = 10
const TOTAL_WAVES: int = 3
const FIRST_WAVE_SIZE: int = 6
const CHARACTER_MOVE_SPEED: float = 5.5
const CHARACTER_JUMP_SPEED: float = 6.2
const HOLD_INTERACTION_RANGE: float = 2.0
const DEFAULT_BLOCK_COST_FACTOR: float = 0.8
const NO_SHIELD_BLOCK_COST_FACTOR: float = 0.5
const GUARD_BREAK_DURATION: float = 0.0
# El MTU de ENet es de 1392 bytes: los paquetes mayores se fragmentan y pierden
# información, así que las instantáneas (enemigos y party) van por trozos.
const INVENTORY_SCENE_PATH: String = "res://scenes/Gameplay/Inventory.tscn"
# Al cerrar con la misma tecla que abre, evitamos que el nivel reabra el
# inventario en el mismo fotograma al reanudarse.
const INVENTORY_REOPEN_GUARD_MS: int = 250

@onready var world_label: Label3D = get_node_or_null("Label3D")

var player: CharacterBody3D
var enemies: Array[CharacterBody3D] = []
var allied_bots: Array[CharacterBody3D] = []
var remote_players: Dictionary = {}
var remote_inventories: Dictionary = {}
var network_inventory_receive_states: Dictionary = {}
var network_inventory_transfer_id: int = 0
var network_authoritative_inventory_transfer_id: int = 0
var network_inventory_retry_timer: float = 0.0
var network_inventory_ready: bool = false
var applying_network_inventory_state: bool = false
var bot_replicas: Dictionary = {}
var network_player_sync_timer: float = 0.0
# Canal aparte para el estado de la party (salud, derribado/crítico/muerto y
# posición de los bots). Se numera por separado del canal de enemigos para que
# un lote perdido de uno no descarte los del otro.
var network_party_batch: int = 0
var network_party_batch_received: int = -1
var network_party_chunks: Dictionary = {}
var network_party_seen: Dictionary = {}
var network_enemies: Dictionary = {}
var next_network_enemy_id: int = 0
var network_snapshot_batch: int = 0
var network_snapshot_batch_received: int = -1
var network_snapshot_chunks: Dictionary = {}
var network_snapshot_seen: Dictionary = {}
# Última petición de daño aceptada por peer, para limitar la cadencia.
var network_attack_times: Dictionary = {}
var network_push_times: Dictionary = {}
var network_parry_times: Dictionary = {}
var last_session_state: Dictionary = {}
var network_session_state_timer: float = 0.0
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_mana: float = 0.0
var player_max_mana: float = 0.0
var player_energy: float = 100.0
var player_max_energy: float = 100.0
var player_resource_kind: String = "energy"
var player_mana_regen_delay: float = 0.0
var player_energy_regen_delay: float = 0.0
var player_attack_power: float = 5.0
var player_move_speed: float = 5.5
var player_talent_bonuses: Dictionary = {}
var learned_abilities: Array = []
var assigned_abilities: Array = ["", "", "", ""]
var player_attack_cooldown: float = 0.0
var player_push_cooldown: float = 0.0
var boss_attack_timer: float = 0.0
var player_parry_timer: float = 0.0
var enemy_stagger_timer: float = 0.0
var player_blocking: bool = false
var player_guard_broken: bool = false
var player_block_cost_factor: float = NO_SHIELD_BLOCK_COST_FACTOR
var victory: bool = false
var defeat: bool = false
# Refugio: aliados vivos que aún no han entrado en la salida. Lo rellena el
# nivel para que el HUD explique por qué no se cierra la misión.
var saferoom_waiting: int = 0
var saferoom_downed_outside: bool = false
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
@onready var goal_marker: MeshInstance3D = get_node_or_null("GoalMarker")
var goal_position: Vector3 = Vector3(0.0, 1.2, -18.0)
var goal_reached: bool = false
var boss_enemy: CharacterBody3D
var boss_spawner_active: bool = false
var boss_defeated: bool = false
var gameplay_hud
var enemy_system
var noise_system
var mission_flow
var game_visuals = GameVisualsScript.new()
var status_effects: StatusEffects = StatusEffects.new()
var equipment: ActorEquipment = ActorEquipment.new()
var actor_resources: ActorResources = ActorResources.new()
var party_lifecycle: PartyLifecycle = PartyLifecycle.new()
var world_loot: WorldLoot = WorldLoot.new()
var quick_inventory: QuickInventory = QuickInventory.new()
var enemy_attacks: EnemyAttacks = EnemyAttacks.new()
var player_combat: PlayerCombat = PlayerCombat.new()
var ability_executor: AbilityExecutor = AbilityExecutor.new()
var party_spawn: PartySpawn = PartySpawn.new()
var debug_commands: DebugCommands
var party_sync: PartySync = PartySync.new()
var enemy_sync: EnemySync = EnemySync.new()
var inventory_sync: InventorySync = InventorySync.new()
var remote_player_sync: RemotePlayers = RemotePlayers.new()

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
var inventory_overlay: CanvasLayer
var inventory_overlay_screen: Control
var inventory_open: bool = false
## Menú de pausa abierto. En red no pausa el árbol, solo bloquea la entrada
## del jugador local; el anfitrión sigue simulando el mundo.
var pause_menu_open: bool = false
var inventory_reopen_guard_until: int = 0

func _ready() -> void:
	var scene_name = String(name)
	var game_state = get_node_or_null("/root/GameState")
	if scene_name == "GharokLevel":
		current_mission_id = "gharok"
		_play_level_music("res://extras/music/th06_08.wav")
	elif scene_name == "BastionLevel":
		current_mission_id = "bastion"
		_play_level_music("res://extras/music/th06_06.wav")
	elif scene_name == "TempleLevel":
		current_mission_id = "temple"
		_play_level_music("res://extras/music/th06_12.wav")
	elif game_state != null and current_mission_id == "bastion":
		current_mission_id = game_state.selected_mission_id if game_state.selected_mission_id != "" else current_mission_id
		current_mission_name = game_state.selected_mission_name
	current_mission_name = _resolve_mission_name(current_mission_id, current_mission_name)
	mission_total_waves = 4 if current_mission_id == "temple" else TOTAL_WAVES
	mission_flow = MissionFlowScript.new()
	mission_flow.setup(self)
	status_effects.setup(self)
	equipment.setup(self, NO_SHIELD_BLOCK_COST_FACTOR)
	actor_resources.setup(self)
	party_lifecycle.setup(self, CHARACTER_MOVE_SPEED)
	world_loot.setup(self)
	quick_inventory.setup(self)
	enemy_attacks.setup(self)
	player_combat.setup(self)
	ability_executor.setup(self)
	party_spawn.setup(self, CHARACTER_MOVE_SPEED, NO_SHIELD_BLOCK_COST_FACTOR)
	debug_commands = DebugCommandsScene.instantiate() as DebugCommands
	add_child(debug_commands)
	debug_commands.setup(self)
	party_sync.setup(self)
	enemy_sync.setup(self)
	inventory_sync.setup(self)
	remote_player_sync.setup(self)
	_apply_selected_character_stats()
	var inventory_controller = get_node_or_null("/root/InventoryController")
	if game_state != null:
		# La partida siempre usa el personaje jugable, no el que se administraba.
		game_state.managed_character_slot = -1
	if inventory_controller != null and game_state != null and game_state.selected_character_slot >= 0:
		if not inventory_controller.activate_selected_character():
			push_error("Cannot start mission: selected character inventory could not be activated.")
		else:
			# Mantiene el HUD y los visuales sincronizados con el inventario
			# activo; el equipo ya no se reaplica aquí.
			inventory_controller.notify_inventory_changed()
	party_spawn.spawn_player()
	party_spawn.spawn_lobby_bots()
	party_spawn.sync_network_players()
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_network_game():
		if not room_manager.room_players_changed.is_connected(party_spawn.sync_network_players):
			room_manager.room_players_changed.connect(party_spawn.sync_network_players)
	noise_system = NoiseSystemScript.new()
	enemy_system = GameEnemySystemScript.new()
	enemy_system.setup(self, noise_system)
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

func _play_level_music(path: String) -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_music"):
		audio_manager.play_music(path)

func _localized_mission_title() -> String:
	return _resolve_mission_name(current_mission_id, current_mission_name)

## El nombre visible de la misión sale de su `MissionDefinition`; así una
## campaña nueva no necesita entradas en `Game.gd`.
func _resolve_mission_name(mission_id: String, fallback: String) -> String:
	var mission := CampaignCatalogSystem.get_mission(StringName(mission_id))
	var localized := CampaignCatalogSystem.mission_name(mission)
	return localized if not localized.is_empty() else fallback

func _is_network_game() -> bool:
	if not is_inside_tree():
		return false
	var game_state = get_node_or_null("/root/GameState")
	var room_manager = get_node_or_null("/root/RoomManager")
	return (
		game_state != null
		and game_state.current_mode == "multiplayer"
		and room_manager != null
		and room_manager.is_session_active()
	)

func _is_dev_console_open() -> bool:
	var console := get_node_or_null("/root/DevConsole")
	return console != null and console.has_method("is_console_open") and bool(console.is_console_open())

# Cuando el nodo sale del árbol (cambio de escena, cierre de partida) la
# propiedad `multiplayer` devuelve null y leerla o usarla lanza errores. Lo
# mismo ocurre si la sesión ya se cerró y el peer se liberó. Los paquetes que
# llegan tarde deben cortarse antes de tocar el estado de red.
func _network_api() -> MultiplayerAPI:
	if not is_inside_tree():
		return null
	var api := multiplayer
	if api == null or not api.has_multiplayer_peer():
		return null
	return api

func _is_network_server() -> bool:
	var api := _network_api()
	return api != null and api.is_server()

# Los enemigos solo se simulan en el anfitrión. Los clientes reciben réplicas.
# Los hazards de fuego siguen la misma autoridad: solo tickean en el anfitrión.
func simulates_hazards() -> bool:
	return not _is_network_game() or _is_network_server()

func _simulates_enemies() -> bool:
	return simulates_hazards()

func _process(delta: float) -> void:
	# En red ningún menú pausa: el anfitrión debe seguir simulando el mundo
	# aunque el menú de botín o el de pausa estén abiertos.
	if inventory_open and not _is_network_game():
		return
	# Durante un cambio de escena el nivel puede recibir un último fotograma
	# fuera del árbol. El jugador y su mundo ya no son válidos: no simular.
	if not is_inside_tree() or player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return

	remote_player_sync.update_network_player_sync(delta)
	inventory_sync.update_network_inventory_sync(delta)
	status_effects.update_temporary_buffs(delta)
	if _simulates_enemies():
		actor_resources.update_player(delta)
	status_effects.update_all(delta)
	ability_executor.update(delta)
	player_attack_cooldown = max(0.0, player_attack_cooldown - delta)
	player_push_cooldown = maxf(0.0, player_push_cooldown - delta)
	player_parry_timer = max(0.0, player_parry_timer - delta)
	enemy_stagger_timer = max(0.0, enemy_stagger_timer - delta)
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally):
			var ally_cooldown = float(ally.get_meta("attack_cooldown", 0.0))
			ally.set_meta("attack_cooldown", max(0.0, ally_cooldown - delta))
			if _simulates_enemies() and not ally.get_meta("bot_replica", false):
				actor_resources.update_actor(ally, delta)
			if ally.has_meta("blocking"):
				ally.set_meta("blocking", bool(ally.get_meta("blocking", false)))
			var parry_timer := maxf(0.0, float(ally.get_meta("parry_timer", 0.0)) - delta)
			ally.set_meta("parry_timer", parry_timer)

	if _simulates_enemies():
		party_lifecycle.update_bleed(delta)
	party_lifecycle.update_safe_positions()
	if _simulates_enemies() and current_mission_id == "gharok":
		mission_flow.update_objective()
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
		game_camera.follow(player, delta)
		_update_hud()
		return

	if not victory and not defeat:
		_handle_player_input(delta)
		if game_camera.death_cam_active:
			game_camera.handle_death_cam_input()
		if _simulates_enemies():
			if enemy_system != null:
				enemy_system.handle_allied_ai(delta)
		_update_player_visual_state()
		if _simulates_enemies():
			if noise_system != null:
				noise_system.emit_party_noise(self, delta)
			if enemy_system != null:
				enemy_system.handle_enemy_ai(delta)
			_check_mission_end()
	else:
		_update_player_visual_state()
	_update_wall_occlusion()
	game_camera.follow(player, delta)
	_update_hud()

func _get_selected_character_data() -> Dictionary:
	if not is_inside_tree():
		return {}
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
	var stats := TalentCatalog.effective_stats(data)
	var max_health_value = float(stats.get("max_health", 100))
	var max_mana_value = float(stats.get("max_mana", 80))
	var max_energy_value = float(stats.get("max_energy", 100))
	var power_value = float(stats.get("power", 10))
	var archetype = str(data.get("archetype", "físico")).to_lower()
	player_talent_bonuses = TalentCatalog.get_bonuses(data.get("unlocked_talents", []))
	learned_abilities = TalentCatalog.get_learned_abilities(data)
	assigned_abilities = TalentCatalog.sanitize_assigned_abilities(data)

	player_resource_kind = "mana" if archetype in ["mágico", "magical"] else "energy"
	player_max_health = max_health_value
	player_health = clamp(float(stats.get("health", max_health_value)), 0.0, player_max_health)
	player_max_mana = max_mana_value
	player_mana = clamp(float(stats.get("mana", max_mana_value)), 0.0, player_max_mana)
	player_max_energy = max_energy_value
	player_energy = clamp(float(stats.get("energy", max_energy_value)), 0.0, player_max_energy)
	player_mana_regen_delay = 0.0
	player_energy_regen_delay = 0.0
	player_attack_power = power_value * 0.2
	player_move_speed = CHARACTER_MOVE_SPEED * (1.0 + float(player_talent_bonuses.get("move_speed_pct", 0.0)) / 100.0)
	player_guard_broken = false
	equipment.update_player_block_cost_factor()

func _get_total_waves_for_mission() -> int:
	if current_mission_id == "temple":
		return max(4, mission_total_waves)
	return TOTAL_WAVES

func _handle_player_input(delta: float) -> void:
	if not is_inside_tree() or player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	if inventory_open or pause_menu_open:
		# El menú no pausa en red: el jugador sigue cayendo pero no se mueve,
		# no gira hacia el ratón ni ataca.
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	if _is_dev_console_open():
		# La consola captura el teclado: el jugador no debe moverse ni atacar.
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	if player.get_meta("downed", false) or player.get_meta("dead", false):
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	if player.get_meta("pounced", false):
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	if float(player.get_meta("slow_timer", 0.0)) > 0.0 and float(player.get_meta("slow_factor", 1.0)) <= 0.01:
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	if ability_executor.is_channeling_local():
		# Canalizando una curación: como la venda, no camina ni ataca.
		player.velocity.x = move_toward(player.velocity.x, 0.0, 10.0)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 10.0)
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0
		player.move_and_slide()
		return
	_update_player_facing()
	quick_inventory.handle_input()
	for slot_index in range(4):
		if Input.is_action_just_pressed(AbilityExecutor.SLOT_ACTIONS[slot_index]):
			ability_executor.try_cast_local(slot_index)
	var push_requested := Input.is_action_pressed("defend_parry") and Input.is_action_just_pressed("attack_primary")
	if push_requested:
		player_combat.perform_push()
	elif _handle_bandage_input(delta):
		return
	if not push_requested and _handle_interaction_input(delta):
		player.velocity = Vector3.ZERO
		player.move_and_slide()
		return
	if Input.is_action_just_pressed("attack_primary") and not push_requested:
		player_combat.perform_attack()
	if Input.is_action_just_pressed("defend_parry") and not push_requested:
		_start_parry()
	if Input.is_action_just_pressed("jump") and player.is_on_floor():
		player.velocity.y = CHARACTER_JUMP_SPEED

	equipment.update_player_block_cost_factor()
	var block_pressed = Input.is_action_pressed("defend_parry") and not victory and not defeat and not player_guard_broken
	if player_parry_timer > 0.0:
		player_blocking = false
	else:
		player_blocking = block_pressed and not player_guard_broken

	if player.get_meta("noclip", false):
		# Noclip de depuración: sin gravedad ni suelo; salto sube, parry baja.
		player.velocity.y = 0.0
		if Input.is_action_pressed("jump"):
			player.velocity.y = CHARACTER_JUMP_SPEED
		elif Input.is_action_pressed("defend_parry"):
			player.velocity.y = -CHARACTER_JUMP_SPEED
	else:
		player.velocity.y -= 18.0 * delta
		if player.is_on_floor() and player.velocity.y < 0.0:
			player.velocity.y = 0.0

	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# WASD relativo a la cámara isométrica: W avanza hacia arriba en pantalla.
	var camera_basis := camera_3d.global_transform.basis
	var camera_right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
	var camera_forward := Vector3(-camera_basis.z.x, 0.0, -camera_basis.z.z).normalized()
	var direction := (camera_right * move_input.x - camera_forward * move_input.y).normalized()
	var slow_factor := float(player.get_meta("slow_factor", 1.0)) if float(player.get_meta("slow_timer", 0.0)) > 0.0 else 1.0
	var active_speed = (player_move_speed + temporary_speed_bonus) * (0.55 if player_blocking else 1.0) * clampf(slow_factor, 0.0, 1.0)
	if direction.length() > 0.01:
		player.velocity.x = direction.x * active_speed
		player.velocity.z = direction.z * active_speed
	else:
		player.velocity.x = move_toward(player.velocity.x, 0.0, 10.0)
		player.velocity.z = move_toward(player.velocity.z, 0.0, 10.0)
	var pounce_knockback := _consume_pounce_knockback(player, delta)
	player.velocity.x += pounce_knockback.x
	player.velocity.z += pounce_knockback.z
	player.move_and_slide()

func _handle_bandage_input(delta: float) -> bool:
	if quick_inventory_category != 2:
		_reset_bandage_progress()
		return false
	var healing_items = quick_inventory.get_category_items(2)
	var bandage: ItemInstance = healing_items[0] if not healing_items.is_empty() else null
	if bandage == null or bandage.get_item_type() != "bandage":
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
	var effect := bandage.get_effect()
	var use_time := effect.use_time if effect != null and effect.use_time > 0.0 else 2.0
	_set_action_progress("UI_ACTION_USING_BANDAGE", bandage_progress / use_time)
	if bandage_progress >= use_time:
		var heal_amount := effect.heal if effect != null and effect.heal > 0.0 else 40.0
		if _is_network_game() and not _is_network_server():
			var target_uid := party_sync.member_uid(target)
			if not target_uid.is_empty():
				_request_bandage_use.rpc_id(1, target_uid)
		else:
			_heal_party_member(target, heal_amount)
			_consume_quick_item(bandage)
		status_label.text = tr("UI_BANDAGE_COMPLETED")
		_reset_bandage_progress()
	return true

func _find_nearby_wounded_ally() -> CharacterBody3D:
	var nearest_ally: CharacterBody3D
	var nearest_distance := PartyLifecycle.ALLY_INTERACTION_RANGE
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
	var duration = PartyLifecycle.ALLY_REVIVE_TIME if is_ally else maxf(0.1, float(target.get_meta("interaction_duration", 1.0)))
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
		if distance <= PartyLifecycle.ALLY_INTERACTION_RANGE and distance < nearest_distance:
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

## Envoltorio: el cliente pide la reanimación por RPC; el anfitrión delega en `PartyLifecycle`.
func _revive_party_member(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member) or not member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if _is_network_game() and not _is_network_server():
		var target_uid := party_sync.member_uid(member)
		if not target_uid.is_empty():
			_request_party_revive.rpc_id(1, target_uid)
		return
	party_lifecycle.revive_member(member)

## Envoltorio: `GameEnemySystem` rescata bots por `call()`.
func _try_bot_rescue_party_member(rescuer: CharacterBody3D, delta: float) -> bool:
	return party_lifecycle.try_bot_rescue(rescuer, delta)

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

func _consume_quick_item(item: ItemInstance) -> void:
	quick_inventory.consume_item(item)

# El inventario se abre encima del nivel y lo pausa. Cambiar de escena desde
# `_process` dejaba al nivel procesando fuera del árbol y además perdía la
# partida al volver. La pantalla comparte el mismo `Inventory.tscn` del lobby.
func _open_inventory_overlay(loot: Array[ItemInstance] = [], on_pick: Callable = Callable()) -> void:
	if inventory_open or not is_inside_tree():
		return
	if Time.get_ticks_msec() < inventory_reopen_guard_until:
		return
	var scene := load(INVENTORY_SCENE_PATH) as PackedScene
	if scene == null:
		push_error("No se pudo cargar el inventario: %s" % INVENTORY_SCENE_PATH)
		return
	var overlay = scene.instantiate()
	if overlay == null:
		return
	if overlay.has_method("setup_gameplay_overlay"):
		overlay.call("setup_gameplay_overlay", Callable(self, "_close_inventory_overlay"), loot, on_pick)
	var layer := CanvasLayer.new()
	layer.name = "InventoryOverlay"
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(overlay)
	add_child(layer)
	inventory_overlay = layer
	inventory_overlay_screen = overlay as Control
	inventory_open = true
	# En red no se pausa el árbol: el resto de jugadores sigue jugando.
	if not _is_network_game():
		var tree := get_tree()
		if tree != null:
			tree.paused = true

func _close_inventory_overlay() -> void:
	if not inventory_open:
		return
	inventory_open = false
	world_loot.loot_container = null
	world_loot.loot_items.clear()
	inventory_reopen_guard_until = Time.get_ticks_msec() + INVENTORY_REOPEN_GUARD_MS
	if inventory_overlay != null and is_instance_valid(inventory_overlay):
		inventory_overlay.queue_free()
	inventory_overlay = null
	inventory_overlay_screen = null
	var tree := get_tree()
	if tree != null:
		tree.paused = false
	_on_inventory_changed()

func _exit_tree() -> void:
	inventory_open = false
	world_loot.loot_container = null
	world_loot.loot_items.clear()
	if inventory_overlay != null and is_instance_valid(inventory_overlay):
		inventory_overlay.queue_free()
	inventory_overlay = null
	inventory_overlay_screen = null
	var tree := get_tree()
	if tree != null:
		tree.paused = false

func _unhandled_input(event: InputEvent) -> void:
	if inventory_open or pause_menu_open or _is_dev_console_open():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			quick_inventory.cycle(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			quick_inventory.cycle(-1)

## Envoltorio: `GameplayHUD` lee las categorías del inventario rápido por `call()`.
func _get_quick_category_items(category_index: int) -> Array:
	return quick_inventory.get_category_items(category_index)

## La cara sigue al ratón, no a la dirección de movimiento: se puede retroceder
## o rodear mirando al objetivo.
func _update_player_facing() -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var aim_direction := _get_mouse_world_direction()
	if aim_direction.length_squared() < 0.0001:
		return
	player.look_at(player.global_position + aim_direction, Vector3.UP)

func _get_mouse_world_direction() -> Vector3:
	var viewport = get_viewport()
	if viewport == null:
		return Vector3.FORWARD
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

## Envoltorio: lo invoca la resolución de ataques remotos en el anfitrión.
func _apply_melee_swing(source: CharacterBody3D, aim_direction: Vector3, damage: float, damage_type_id: String, attack_range: float, attack_arc: float, max_targets: int) -> Array[CharacterBody3D]:
	return player_combat.apply_melee_swing(source, aim_direction, damage, damage_type_id, attack_range, attack_arc, max_targets)

## Envoltorio: lo invoca la petición de empuje remoto en el anfitrión.
func _execute_player_push(source: CharacterBody3D, aim_direction: Vector3, settings: Dictionary) -> void:
	player_combat.execute_push(source, aim_direction, settings)

## Envoltorio: lo usan `GameEnemySystem` y `EnemyAttacks` por `call()`.
func _relative_hit_direction(attacker: CharacterBody3D, target: CharacterBody3D) -> String:
	return player_combat.relative_hit_direction(attacker, target)

func _damage_multiplier_for_direction(direction_name: String) -> float:
	return player_combat.damage_multiplier_for_direction(direction_name)

## Envoltorio: lo muestra la resolución de ataques remotos en el anfitrión.
func _show_hit_indicator(enemy: CharacterBody3D, direction_name: String, damage: float) -> void:
	player_combat.show_hit_indicator(enemy, direction_name, damage)

## Envoltorio: lo usa la petición de empuje remoto en el anfitrión.
func _push_settings(weapon: ItemInstance, shield: ItemInstance) -> Dictionary:
	return player_combat.push_settings(weapon, shield)

## Envoltorio: `EnemyAttacks` y la resolución remota crean proyectiles por `call()`.
func _spawn_projectile(source: CharacterBody3D, target_position: Vector3, color: Color, speed: float, max_distance: float, on_hit: Callable = Callable()) -> Projectile:
	return player_combat.spawn_projectile(source, target_position, color, speed, max_distance, on_hit)

func _broadcast_projectile_visual(from_position: Vector3, to_position: Vector3, color: Color, speed: float, max_distance: float, shooter_peer_id: int = 0) -> void:
	if not _is_network_game() or not _is_network_server():
		return
	var origin := from_position
	var direction := to_position - origin
	_sync_projectile_visual.rpc(origin, direction, color, speed, max_distance, shooter_peer_id)

## `PlayerCombat` pide las acciones remotas por llamada local; los `.rpc_id` salen de aquí.
func _rpc_request_player_push(aim_direction: Vector3, weapon_slot: String) -> void:
	_request_player_push.rpc_id(1, aim_direction, weapon_slot)

func _rpc_request_ranged_shot(aim_direction: Vector3, weapon_slot: String) -> void:
	_request_ranged_shot.rpc_id(1, aim_direction, weapon_slot)

func _rpc_request_ability_cast(slot_index: int, aim_direction: Vector3, weapon_slot: String) -> void:
	_request_ability_cast.rpc_id(1, slot_index, aim_direction, weapon_slot)

func _rpc_request_melee_swing(aim_direction: Vector3, weapon_slot: String) -> void:
	_request_melee_swing.rpc_id(1, aim_direction, weapon_slot)

## `PlayerCombat` difunde el impacto por llamada local; el `.rpc` sale de aquí.
func _broadcast_attack_visual(enemy_id: int, direction: String, damage: float) -> void:
	_sync_attack_visual.rpc(enemy_id, direction, damage)

@rpc("authority", "call_remote", "unreliable")
func _sync_projectile_visual(origin: Vector3, direction: Vector3, color: Color, speed: float, max_distance: float, shooter_peer_id: int) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	if shooter_peer_id > 0 and shooter_peer_id == api.get_unique_id():
		# El tirador ya dibujó su proyectil al disparar.
		return
	player_combat.create_visual_projectile(origin, direction, color, speed, max_distance)

## Envoltorio: los callbacks de impacto de `EnemyAttacks` y de la resolución remota apuntan aquí.
func _on_party_projectile_hit(collider: Object, damage: float, damage_type_id: String, is_ranged: bool, by_player: bool, source: CharacterBody3D) -> void:
	player_combat.on_party_projectile_hit(collider, damage, damage_type_id, is_ranged, by_player, source)

## Envoltorio: el callback de impacto de `EnemyAttacks` apunta aquí.
func _on_enemy_projectile_hit(collider: Object, enemy: CharacterBody3D, raw_damage: float, damage_type_id: String) -> void:
	player_combat.on_enemy_projectile_hit(collider, enemy, raw_damage, damage_type_id)

## Único cierre de un enemigo derrotado: oculta el cuerpo, cuenta la baja y
## suelta su equipo como cadáver saqueable.
## Envoltorio: `GameEnemySystem` mata enemigos por `call()`.
func _kill_enemy(target: CharacterBody3D, defeated_by_player: bool) -> void:
	world_loot.kill_enemy(target, defeated_by_player)

## Envoltorio: `EnemyCorpse.interact()` localiza el nivel por `has_method("_loot_corpse")`.
func _loot_corpse(corpse: EnemyCorpse, _actor: CharacterBody3D) -> void:
	world_loot.loot_corpse(corpse, _actor)

## Envoltorio: lo pasa `WorldLoot` como callback del menú; el cliente pide el cambio por RPC.
func _pick_loot(slot_name: String, item_index: int) -> void:
	if item_index < 0 or item_index >= world_loot.loot_items.size() or world_loot.loot_container == null:
		return
	var item_id := world_loot.loot_items[item_index].definition_id
	if _is_network_game() and not _is_network_server():
		_request_loot_swap.rpc_id(1, world_loot.loot_container.loot_id, item_id, slot_name)
		return
	world_loot.pick_loot_local(slot_name, item_index)

func _local_inventory_system() -> InventorySystem:
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return null
	return controller.get_inventory_system()

func _notify_inventory_changed() -> void:
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		controller.notify_inventory_changed()

@rpc("authority", "call_remote", "reliable")
func _spawn_corpse_visual(loot_id: int, spawn_position: Vector3, color: Color, item_ids: PackedStringArray) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	world_loot.spawn_corpse_visual(loot_id, spawn_position, color, item_ids)

## `WorldLoot` replica por llamada local; el `.rpc` solo puede salir de aquí.
func _broadcast_corpse_visual(loot_id: int, spawn_position: Vector3, color: Color, item_ids: PackedStringArray) -> void:
	_spawn_corpse_visual.rpc(loot_id, spawn_position, color, item_ids)

@rpc("authority", "call_remote", "reliable")
func _sync_container_contents(loot_id: int, item_ids: PackedStringArray) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	world_loot.sync_container_contents(loot_id, item_ids)

func _broadcast_container_contents(loot_id: int, item_ids: PackedStringArray) -> void:
	_sync_container_contents.rpc(loot_id, item_ids)

@rpc("authority", "call_remote", "reliable")
func _remove_loot_container_visual(loot_id: int) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	world_loot.remove_container_visual(loot_id)

func _broadcast_remove_container_visual(loot_id: int) -> void:
	_remove_loot_container_visual.rpc(loot_id)

@rpc("any_peer", "call_remote", "reliable")
func _request_loot_swap(loot_id: int, item_id: String, slot_name: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server():
		return
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1:
		return
	var system := remote_inventories.get(sender_id) as InventorySystem
	if system == null:
		return
	var sender_actor := remote_players.get(sender_id) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor) or not sender_actor.is_inside_tree():
		return
	if not bool(sender_actor.get_meta("alive", false)) or bool(sender_actor.get_meta("downed", false)) or bool(sender_actor.get_meta("dead", false)):
		return
	if not slot_name in InventorySystem.EQUIPMENT_SLOTS:
		return
	var container := world_loot.find_container(loot_id)
	if container == null:
		return
	if sender_actor.global_position.distance_to(container.global_position) > HOLD_INTERACTION_RANGE + 2.0:
		return
	if not world_loot.swap_into_slot(container, system, item_id, slot_name):
		_loot_swap_failed.rpc_id(sender_id, "UI_LOOT_SWAP_FAILED")
		return
	equipment.update_remote_actor_equipment(sender_actor)
	_send_authoritative_inventory(sender_id)

@rpc("authority", "call_remote", "reliable")
func _loot_swap_failed(translation_key: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	world_loot.show_message(translation_key)

## Envoltorio: `GroundWeapon.interact()` localiza el nivel por `has_method("_take_ground_weapon")`.
func _take_ground_weapon(ground: GroundWeapon, _actor: CharacterBody3D) -> void:
	if ground == null or not is_instance_valid(ground):
		return
	# En un cliente `ground.item` es null: solo conoce el id.
	if _is_network_game() and not _is_network_server():
		_request_ground_weapon_swap.rpc_id(1, ground.loot_id, _active_weapon_slot_group())
		return
	world_loot.take_ground_weapon(ground)

@rpc("authority", "call_remote", "reliable")
func _spawn_ground_weapon_visual(loot_id: int, spawn_position: Vector3, item_id: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	world_loot.spawn_ground_weapon_visual(loot_id, spawn_position, item_id)

func _broadcast_ground_weapon_visual(loot_id: int, spawn_position: Vector3, item_id: String) -> void:
	_spawn_ground_weapon_visual.rpc(loot_id, spawn_position, item_id)

@rpc("any_peer", "call_remote", "reliable")
func _request_ground_weapon_swap(loot_id: int, set_group: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server():
		return
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1:
		return
	var system := remote_inventories.get(sender_id) as InventorySystem
	if system == null:
		return
	var sender_actor := remote_players.get(sender_id) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor) or not sender_actor.is_inside_tree():
		return
	if not bool(sender_actor.get_meta("alive", false)) or bool(sender_actor.get_meta("downed", false)) or bool(sender_actor.get_meta("dead", false)):
		return
	var ground := world_loot.find_container(loot_id) as GroundWeapon
	if ground == null or ground.item == null:
		return
	if sender_actor.global_position.distance_to(ground.global_position) > HOLD_INTERACTION_RANGE + 2.0:
		return
	if not world_loot.swap_ground_weapon(ground, system, set_group):
		_loot_swap_failed.rpc_id(sender_id, "UI_WEAPON_SWAP_FAILED")
		return
	equipment.update_remote_actor_equipment(sender_actor)
	_send_authoritative_inventory(sender_id)

func _get_active_weapon() -> ItemInstance:
	if not is_inside_tree():
		return null
	return _get_inventory_weapon(_local_inventory_system(), _active_weapon_slot_group())

func _active_weapon_slot_group() -> String:
	var category := str(quick_inventory_categories[quick_inventory_category])
	return category if category in ["weapon_1", "weapon_2"] else "weapon_1"

func _get_inventory_weapon(system: InventorySystem, slot_group: String) -> ItemInstance:
	var slot_name := world_loot.get_inventory_weapon_slot(system, slot_group)
	if slot_name.is_empty():
		return null
	return system.equipped.get(slot_name) as ItemInstance


func _start_parry() -> void:
	if victory or defeat:
		return
	if player_guard_broken:
		return
	player_parry_timer = 0.18
	player_blocking = false
	if _is_network_game() and not _is_network_server():
		_request_player_parry.rpc_id(1)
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

## Envoltorio: el estado visual por frame vive en `GameVisuals`.
func _update_player_visual_state() -> void:
	game_visuals.update_player_visual_state(self)

## Envoltorio: el cubo del arma vive en `GameVisuals`.
func _update_weapon_visual() -> void:
	game_visuals.update_player_weapon_visual(self)

## Envoltorio: `GameEnemySystem` ataca por `call()`.
func _enemy_attack(enemy: CharacterBody3D, target: CharacterBody3D = null) -> void:
	enemy_attacks.enemy_attack(enemy, target)

## Envoltorio: `GameEnemySystem` aplica el daño del pounce por `call()`.
func _apply_enemy_pounce_damage(enemy: CharacterBody3D, target: CharacterBody3D, damage: float) -> void:
	enemy_attacks.apply_pounce_damage(enemy, target, damage)

## Envoltorio: `GameEnemySystem` empuja por el pounce por `call()`.
func _apply_pounce_knockback(actor: CharacterBody3D, direction: Vector3, strength: float) -> void:
	enemy_attacks.apply_pounce_knockback(actor, direction, strength)

## Envoltorio: el movimiento del jugador y los bots consume el empuje por `call()`.
func _consume_pounce_knockback(actor: CharacterBody3D, delta: float) -> Vector3:
	return enemy_attacks.consume_pounce_knockback(actor, delta)

## `EnemyAttacks` replica el empuje a un par por llamada local; el `.rpc_id` sale de aquí.
func _rpc_pounce_knockback(peer_id: int, direction: Vector3, strength: float) -> void:
	_sync_pounce_knockback.rpc_id(peer_id, direction, strength)

@rpc("authority", "call_remote", "reliable")
func _sync_pounce_knockback(direction: Vector3, strength: float) -> void:
	var api := _network_api()
	if api == null or api.is_server() or not _is_network_game():
		return
	if player == null or not is_instance_valid(player) or player.get_meta("dead", false) or player.get_meta("downed", false):
		return
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.0001:
		return
	enemy_attacks.queue_pounce_knockback(player, flat_direction.normalized() * strength)

## Envoltorio: `GameEnemySystem` dispara los arcos de bot por `call()`.
func _fire_ally_projectile(ally: CharacterBody3D, target: CharacterBody3D, damage: float, damage_type_id: String, color: Color, speed: float, max_distance: float, is_magic: bool = false) -> void:
	enemy_attacks.fire_ally_projectile(ally, target, damage, damage_type_id, color, speed, max_distance, is_magic)

## Envoltorio: `GharokLevel` sobreescribe esta función y llama a `super`.
func _check_mission_end() -> void:
	mission_flow.check_mission_end()

func _get_enemy_spawn_position(index: int) -> Vector3:
	return enemy_system.get_enemy_spawn_position(index) if enemy_system != null else Vector3.ZERO

func _spawn_enemy(enemy_id: String, index: int, spawn_position: Vector3 = Vector3.INF) -> CharacterBody3D:
	return enemy_system.spawn_enemy(enemy_id, index, true, spawn_position) if enemy_system != null else null

# Comandos de la consola de desarrollo. Solo se ejecutan donde se simulan los
# enemigos (anfitrión o partida local); los clientes no pueden invocarlos.
# La lógica vive en la escena `DebugCommands`; aquí quedan los envoltorios que
# `DevConsole` localiza por nombre en el nivel.
func debug_spawn_enemy(kind: String, count: int = 1) -> int:
	return debug_commands.spawn_enemy(kind, count)

func debug_kill_all_enemies() -> int:
	return debug_commands.kill_all_enemies()

func debug_heal_party() -> int:
	return debug_commands.heal_party()

func debug_awareness_summary() -> String:
	return debug_commands.awareness_summary()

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
	boss_defeated = false
	boss_enemy = null
	var corridor_enemies = [Vector3(0.0, 1.2, 8.0), Vector3(-2.0, 1.2, 3.5), Vector3(2.0, 1.2, -2.0)]
	for index in range(corridor_enemies.size()):
		var enemy = _spawn_enemy("goblin_warrior" if index == 1 else "goblin_melee", index)
		enemy.position = corridor_enemies[index]
		enemies.append(enemy)
	world_label.text = "%s - %s" % [_localized_mission_title(), tr("UI_GHAROK_ACCESS_CORRIDOR")]
	if status_label != null:
		status_label.text = tr("UI_GHAROK_CORRIDOR_STATUS")
	if objective_label != null:
		objective_label.text = tr("UI_GHAROK_REACH_FINAL_ROOM")
	goal_reached = false
	return

func _on_inventory_changed() -> void:
	if not is_inside_tree():
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		quick_inventory_items = controller.get_inventory_system().get_quick_consumables()
	quick_consumable_index = 0
	_update_player_equipment_visuals()
	_update_weapon_visual()
	_update_quick_inventory_hud()
	if not applying_network_inventory_state:
		inventory_sync.send_inventory_layout_update()

func _update_player_equipment_visuals() -> void:
	if player == null or not is_instance_valid(player):
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var inventory_system = controller.get_inventory_system()
	game_visuals.update_player_equipment_visuals(player, inventory_system.equipped)

# --- Estado autoritativo de la party (anfitrión -> clientes) -----------------
#
# El anfitrión simula el combate, así que es la única autoridad sobre la salud y
# el estado (derribado/crítico/muerto) de todos los miembros: su jugador, sus
# bots y los avatares de los clientes. Cada entrada incluye identidad, salud,
# posición, recursos, defensa y buffs; uid es "peer:<id>" o "bot:<party_slot>".
# flags es un bitmask:
# 1 = derribado, 2 = crítico, 4 = muerto, 8 = inmovilizado por pounce.

## Envoltorio: `PartySpawn` y `ActorEquipment` preguntan los nombres por `call()`.
func _local_player_display_name() -> String:
	return party_sync.local_player_display_name()

func _party_bot_display_name(bot_data: Dictionary, party_slot: int) -> String:
	return party_sync.bot_display_name(bot_data, party_slot)

@rpc("authority", "call_remote", "unreliable")
func _sync_party_state(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	party_sync.receive_party_chunk(batch_id, chunk_index, chunk_count, entries)

## `PartySync` difunde el lote por llamada local; el `.rpc` sale de aquí.
func _rpc_party_state_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	_sync_party_state.rpc(batch_id, chunk_index, chunk_count, entries)

## Envoltorio: `ActorResources` cura a remotos por `call()`.
func _apply_party_member_heal(member: CharacterBody3D, amount: float) -> void:
	party_lifecycle.apply_heal(member, amount)

# La curación y la reanimación son autoritativas del anfitrión: en un cliente
# se envían como petición y el resultado llega por _sync_party_state.
func _heal_party_member(member: CharacterBody3D, amount: float) -> void:
	if member == null or not is_instance_valid(member) or amount <= 0.0:
		return
	if _is_network_game() and not _is_network_server():
		push_warning("Clients must request healing through a validated consumable action.")
		return
	party_lifecycle.apply_heal(member, amount)

@rpc("any_peer", "call_remote", "reliable")
func _request_bandage_use(target_uid: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var peer_id := api.get_remote_sender_id()
	var sender := remote_players.get(peer_id) as CharacterBody3D
	var system := remote_inventories.get(peer_id) as InventorySystem
	var target := party_sync.find_member_by_uid(target_uid)
	if sender == null or system == null or target == null:
		return
	if not sender.get_meta("alive", false) or sender.get_meta("downed", false) or sender.get_meta("dead", false):
		return
	if not target.get_meta("alive", false) or target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	if sender.global_position.distance_to(target.global_position) > PartyLifecycle.ALLY_INTERACTION_RANGE:
		return
	var target_health := player_health if target == player else float(target.get_meta("health", 0.0))
	var target_max_health := player_max_health if target == player else float(target.get_meta("max_health", 100.0))
	if target_health >= target_max_health:
		return
	var bandage: ItemInstance
	for item in system.get_quick_consumables():
		if item != null and item.get_item_type() == ItemDefinition.TYPE_BANDAGE:
			bandage = item
			break
	if bandage == null:
		return
	var effect := bandage.get_effect()
	var heal_amount := effect.heal if effect != null and effect.heal > 0.0 else 40.0
	if not system.consume_pouch_item(bandage):
		return
	_apply_party_member_heal(target, heal_amount)
	_send_authoritative_inventory(peer_id)
	party_sync.send_party_state()

@rpc("any_peer", "call_remote", "reliable")
func _request_party_revive(uid: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var member := party_sync.find_member_by_uid(uid)
	if member == null or not member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	var sender_actor := remote_players.get(api.get_remote_sender_id()) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor):
		return
	if not sender_actor.get_meta("alive", false):
		return
	if sender_actor.global_position.distance_to(member.global_position) > PartyLifecycle.ALLY_INTERACTION_RANGE * 2.0:
		return
	_revive_party_member(member)

# El cliente recoloca su cuerpo al caer al vacío, pero es el anfitrión quien
# decide si eso lo derriba: su réplica del avatar puede no haber visto la caída.
## `PartyLifecycle` avisa la caída al vacío por llamada local; el `.rpc_id` sale de aquí.
func _rpc_party_fall() -> void:
	_request_party_fall.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _request_party_fall() -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var actor := remote_players.get(api.get_remote_sender_id()) as CharacterBody3D
	if actor == null or not is_instance_valid(actor):
		return
	if not actor.get_meta("alive", false) or actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	actor.global_position = actor.get_meta("last_safe_position", actor.global_position)
	actor.velocity = Vector3.ZERO
	party_lifecycle.down_member(actor)

## Envoltorio: el equipo remoto y las peticiones de botín reenvían el inventario por `call()`.
func _send_authoritative_inventory(peer_id: int) -> void:
	inventory_sync.send_authoritative_inventory(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func _request_inventory_snapshot(transfer_id: int, chunk_index: int, chunk_count: int, initial: bool, chunk: PackedByteArray) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1 or not remote_players.has(sender_id):
		return
	inventory_sync.handle_snapshot_chunk(sender_id, transfer_id, chunk_index, chunk_count, initial, chunk)

## `InventorySync` envía trozos por llamada local; los `.rpc_id` salen de aquí.
func _rpc_request_inventory_snapshot(peer_id: int, transfer_id: int, chunk_index: int, chunk_count: int, initial: bool, chunk: PackedByteArray) -> void:
	_request_inventory_snapshot.rpc_id(peer_id, transfer_id, chunk_index, chunk_count, initial, chunk)

@rpc("authority", "call_remote", "reliable")
func _inventory_sync_ack(accepted: bool, reason: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	inventory_sync.apply_inventory_sync_ack(accepted, reason)

func _rpc_inventory_sync_ack(peer_id: int, accepted: bool, reason: String) -> void:
	_inventory_sync_ack.rpc_id(peer_id, accepted, reason)

@rpc("authority", "call_remote", "reliable")
func _receive_inventory_snapshot(transfer_id: int, chunk_index: int, chunk_count: int, chunk: PackedByteArray) -> void:
	var api := _network_api()
	if api == null or api.is_server() or not _is_network_game():
		return
	inventory_sync.receive_authoritative_snapshot(transfer_id, chunk_index, chunk_count, chunk)

func _rpc_receive_inventory_snapshot(peer_id: int, transfer_id: int, chunk_index: int, chunk_count: int, chunk: PackedByteArray) -> void:
	_receive_inventory_snapshot.rpc_id(peer_id, transfer_id, chunk_index, chunk_count, chunk)

## Envoltorio: `PlayerCombat` numera impactos para la instantánea por `call()`.
func _ensure_network_enemy_id(enemy: CharacterBody3D) -> int:
	return enemy_sync.ensure_network_enemy_id(enemy)

@rpc("authority", "call_remote", "unreliable")
func _sync_enemy_snapshot(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	enemy_sync.receive_snapshot_chunk(batch_id, chunk_index, chunk_count, entries)

## `EnemySync` difunde el lote por llamada local; el `.rpc` sale de aquí.
func _rpc_enemy_snapshot_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	_sync_enemy_snapshot.rpc(batch_id, chunk_index, chunk_count, entries)

@rpc("authority", "call_remote", "reliable")
func _sync_session_state(state: Dictionary) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	enemy_sync.apply_session_state(state)

## `EnemySync` difunde el estado de sesión por llamada local; el `.rpc` sale de aquí.
func _rpc_session_state(state: Dictionary) -> void:
	_sync_session_state.rpc(state)

@rpc("any_peer", "call_remote", "reliable")
func _request_player_push(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := remote_player_sync.validated_attack_sender()
	if sender_actor == null:
		return
	remote_player_sync.handle_player_push(sender_actor, aim_direction, weapon_slot)

## Petición de golpe melee de un cliente. El anfitrión resuelve el cono con su
## propia simulación y deriva alcance, daño y coste desde el inventario.
@rpc("any_peer", "call_remote", "reliable")
func _request_melee_swing(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := remote_player_sync.validated_attack_sender()
	if sender_actor == null:
		return
	remote_player_sync.resolve_remote_player_attack(sender_actor, aim_direction, weapon_slot, false)

## Petición de disparo de un cliente. Es fuego libre: el anfitrión simula el
## proyectil real y deriva sus propiedades desde el inventario.
@rpc("any_peer", "call_remote", "reliable")
func _request_ranged_shot(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := remote_player_sync.validated_attack_sender()
	if sender_actor == null:
		return
	remote_player_sync.resolve_remote_player_attack(sender_actor, aim_direction, weapon_slot, true)

## Petición de casteo de un cliente. El anfitrión deriva habilidad, equipo,
## recurso y cooldown de su estado autoritativo del remitente.
@rpc("any_peer", "call_remote", "reliable")
func _request_ability_cast(slot_index: int, aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := remote_player_sync.validated_attack_sender()
	if sender_actor == null:
		return
	ability_executor.cast_remote(sender_actor, slot_index, aim_direction, weapon_slot)

@rpc("authority", "call_remote", "unreliable")
func _sync_attack_visual(enemy_id: int, direction: String, damage: float) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	remote_player_sync.apply_attack_visual(enemy_id, direction, damage)

@rpc("any_peer", "call_remote", "unreliable")
func _submit_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or api.get_remote_sender_id() != peer_id:
		return
	remote_player_sync.submit_player_transform_received(peer_id, new_position, yaw, blocking)

@rpc("authority", "call_remote", "unreliable")
func _broadcast_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool, parrying: bool) -> void:
	remote_player_sync.apply_remote_player_transform(peer_id, new_position, yaw, blocking, parrying)

@rpc("any_peer", "call_remote", "reliable")
func _request_player_parry() -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	remote_player_sync.handle_player_parry(api.get_remote_sender_id())

## `RemotePlayers` difunde/envía transformaciones por llamada local; los `.rpc` salen de aquí.
func _rpc_broadcast_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool, parrying: bool) -> void:
	_broadcast_player_transform.rpc(peer_id, new_position, yaw, blocking, parrying)

func _rpc_submit_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool) -> void:
	_submit_player_transform.rpc_id(1, peer_id, new_position, yaw, blocking)

## Envoltorio: las barras de salud viven en `GameVisuals`.
func _update_ally_health_bar(ally: CharacterBody3D) -> void:
	game_visuals.update_ally_health_bar(self, ally)

func _spawn_health_orb(orb_position: Vector3, heal_amount: int = 40) -> void:
	health_orb_system.spawn(orb_position, heal_amount)
	health_orbs = health_orb_system.orbs

func _handle_health_orbs() -> void:
	health_orb_system.player = player
	health_orb_system.allied_bots = allied_bots
	health_orb_system.orbs = health_orbs
	health_orb_system.process_pickups()
	health_orbs = health_orb_system.orbs

func _create_hud() -> void:
	gameplay_hud = GameplayHUDScene.instantiate()
	gameplay_hud.setup(self, MISSION_KILL_TARGET)

func _update_quick_inventory_hud() -> void:
	if gameplay_hud != null:
		gameplay_hud.update_quick_inventory()

## Envoltorio: `GameplayHUD` usa los accesos rápidos por `call()`.
func _use_quick_inventory_item(index: int) -> void:
	quick_inventory.use_item(index)

## `QuickInventory` pide el consumo remoto por llamada local; el `.rpc` sale de aquí.
func _request_quick_consumable(definition_id: String) -> void:
	_request_consumable_use.rpc_id(1, definition_id)

func _localized_item_name(item: ItemInstance) -> String:
	return item.get_display_name()

@rpc("any_peer", "call_remote", "reliable")
func _request_consumable_use(definition_id: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var peer_id := api.get_remote_sender_id()
	var actor := remote_players.get(peer_id) as CharacterBody3D
	var system := remote_inventories.get(peer_id) as InventorySystem
	if actor == null or system == null or actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	var consumable: ItemInstance
	for item in system.get_quick_consumables():
		if item != null and item.definition_id == definition_id and item.get_item_type() in ["potion", "scroll"]:
			consumable = item
			break
	if consumable == null or not actor_resources.apply_remote_consumable_effect(actor, consumable):
		return
	if not system.consume_pouch_item(consumable):
		push_error("Validated remote consumable was no longer present in its pouch.")
		return
	_send_authoritative_inventory(peer_id)
	party_sync.send_party_state()

## Envoltorio: el panel de resultado llama por nombre en el nivel.
func _on_return_to_lobby() -> void:
	mission_flow.on_return_to_lobby()

func _on_next_mission_pressed() -> void:
	mission_flow.on_next_mission_pressed()

func _on_retry_pressed() -> void:
	mission_flow.on_retry_pressed()

func _can_control_session_flow() -> bool:
	return mission_flow.can_control_session_flow()

## `MissionFlow` difunde el cambio de escena por llamada local; el `.rpc` sale de aquí.
func _rpc_sync_session_scene(target_path: String) -> void:
	_sync_session_scene.rpc(target_path)

@rpc("authority", "call_remote", "reliable")
func _sync_session_scene(target_path: String) -> void:
	mission_flow.change_session_scene_locally(target_path)

func _handle_fallen_entities() -> void:
	party_lifecycle.handle_void_fall(player)
	if not _simulates_enemies():
		return
	for ally in allied_bots:
		party_lifecycle.handle_void_fall(ally)
	enemy_attacks.handle_fallen_enemies()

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
	mission_flow.result_message(result)


# --- Damage/resistance/bloqueo/fuego (data-driven) ----------------------------

func _apply_damage_context(context: DamageContext) -> DamageResult:
	if context == null or context.target == null or not is_instance_valid(context.target):
		return DamageResult.new()
	var target_actor := context.target as CharacterBody3D
	var profile := equipment.get_actor_combat_profile(target_actor)
	var defense := equipment.build_actor_defense(target_actor)
	return DamageResolver.resolve(context, profile, defense)

## Único punto que muta salud/energía a partir de un `DamageResult`. El resolver
## no toca nodos para poder probarse aislado.
## Escudo de mago sostenido: el maná absorbe el daño final antes que la vida
## (`shield_mana_per_damage` por punto); al agotarse el maná la barrera cae y
## el resto del golpe pasa a salud. Devuelve el daño que llega a la vida.
func _absorb_with_mage_shield(target_actor: CharacterBody3D, final_damage: float) -> float:
	if not bool(target_actor.get_meta("mage_shield_active", false)):
		return final_damage
	var ratio := float(target_actor.get_meta("mage_shield_ratio", 1.0))
	if ratio <= 0.0:
		ratio = 1.0
	var is_player := target_actor == player
	var mana := player_mana if is_player else float(target_actor.get_meta("mana", 0.0))
	if mana <= 0.0:
		target_actor.set_meta("mage_shield_active", false)
		return final_damage
	var absorbed := minf(final_damage, mana / ratio)
	var spent := absorbed * ratio
	if is_player:
		player_mana = maxf(0.0, mana - spent)
	else:
		target_actor.set_meta("mana", maxf(0.0, mana - spent))
	actor_resources.notify_spent(target_actor, "mana")
	var mana_after := player_mana if is_player else float(target_actor.get_meta("mana", 0.0))
	if mana_after <= 0.0:
		target_actor.set_meta("mage_shield_active", false)
	return final_damage - absorbed

func _apply_damage_result(target_actor: CharacterBody3D, result: DamageResult) -> void:
	if target_actor == null or not is_instance_valid(target_actor) or result == null:
		return
	if result.parried:
		return
	if result.energy_spent > 0.0 or result.guard_broken:
		if target_actor == player:
			player_energy = maxf(0.0, result.energy_after)
			player_energy_regen_delay = ActorResources.RESOURCE_REGEN_DELAY
			if result.guard_broken:
				player_guard_broken = true
				player_energy = 0.0
				if status_label != null:
					status_label.text = tr("UI_GUARD_BROKEN")
		elif target_actor.get_meta("ally", false):
			target_actor.set_meta("energy", maxf(0.0, result.energy_after))
			target_actor.set_meta("energy_regen_delay", ActorResources.RESOURCE_REGEN_DELAY)
			if result.guard_broken:
				target_actor.set_meta("guard_broken", true)
				target_actor.set_meta("energy", 0.0)
				target_actor.set_meta("blocking", false)
				target_actor.set_meta("parry_timer", 0.0)
		elif target_actor.has_meta("energy"):
			target_actor.set_meta("energy", maxf(0.0, result.energy_after))
			if result.guard_broken:
				target_actor.set_meta("guard_broken", true)
				target_actor.set_meta("energy", 0.0)
	if result.final_damage <= 0.0:
		if result.blocked and target_actor == player and status_label != null:
			status_label.text = tr("UI_BLOCKING")
		return
	if target_actor == player:
		var remaining := _absorb_with_mage_shield(player, result.final_damage)
		if remaining > 0.0:
			party_lifecycle.apply_damage(player, remaining)
	elif target_actor.get_meta("ally", false):
		if target_actor.get_meta("network_player", false):
			equipment.degrade_actor_equipment(target_actor)
		var remaining := _absorb_with_mage_shield(target_actor, result.final_damage)
		if remaining > 0.0:
			party_lifecycle.apply_damage(target_actor, remaining)
	else:
		var health := float(target_actor.get_meta("health", 12.0)) - result.final_damage
		target_actor.set_meta("health", health)

## Envoltorio: `GameEnemySystem` y `PlayerCombat` aplican daño al enemigo por `call()`.
func _apply_player_damage_to_enemy(target: CharacterBody3D, raw_damage: float, damage_type_id: String, direction: String, is_ranged: bool, source: CharacterBody3D = null, is_magic: bool = false) -> float:
	return player_combat.apply_player_damage_to_enemy(target, raw_damage, damage_type_id, direction, is_ranged, source, is_magic)

## Envoltorio: `EnemyAttacks` aplica su daño por `call()`.
func _apply_enemy_damage_to_player(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	enemy_attacks.apply_enemy_damage_to_player(enemy, target, raw_damage, direction)

func _apply_enemy_damage_to_actor(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	enemy_attacks.apply_enemy_damage_to_actor(enemy, target, raw_damage, direction)

## Envoltorio: `FireHazard` localiza el nivel por `has_method("apply_on_fire")`.
func apply_on_fire(actor: CharacterBody3D, damage_per_tick: float, tick_interval: float, linger_duration: float) -> void:
	status_effects.apply_on_fire(actor, damage_per_tick, tick_interval, linger_duration)

## Envoltorio: `GameEnemySystem` avisa del gasto de maná de los bots por `call()`.
func _notify_actor_resource_spent(actor: CharacterBody3D, resource_kind: String) -> void:
	actor_resources.notify_spent(actor, resource_kind)
