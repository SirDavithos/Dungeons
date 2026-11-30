class_name Game
extends Node3D

const GameplayHUDSystem = preload("res://scripts/Gameplay/HUD/GameplayHUD.gd")
const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const GameEnemySystemScript = preload("res://scripts/Gameplay/Enemies/GameEnemySystem.gd")
const EnemyCatalogScript = preload("res://scripts/Gameplay/Enemies/EnemyCatalog.gd")
const EnemyCorpseScript = preload("res://scripts/Gameplay/Enemies/EnemyCorpse.gd")
const GroundWeaponScript = preload("res://scripts/Gameplay/Items/GroundWeapon.gd")
const MissionFlowScript = preload("res://scripts/Gameplay/Missions/MissionFlow.gd")
const GameVisualsScript = preload("res://scripts/Gameplay/Systems/GameVisuals.gd")
const DamageTypeCatalog = preload("res://scripts/Gameplay/Combat/DamageTypeCatalog.gd")
const ActorCombatProfile = preload("res://scripts/Gameplay/Combat/ActorCombatProfile.gd")
const DamageContext = preload("res://scripts/Gameplay/Combat/DamageContext.gd")
const CurrencySystem = preload("res://scripts/Systems/CurrencySystem.gd")
const DamageResolver = preload("res://scripts/Gameplay/Combat/DamageResolver.gd")
const ProjectileScript = preload("res://scripts/Gameplay/Combat/Projectile.gd")
const DamageResult = preload("res://scripts/Gameplay/Combat/DamageResult.gd")
const FireHazard = preload("res://scripts/Gameplay/Systems/FireHazard.gd")
const NoiseSystemScript = preload("res://scripts/Gameplay/Systems/NoiseSystem.gd")

@onready var camera_3d: Camera3D = $Camera3D

const MISSION_KILL_TARGET: int = 10
const CAMERA_OFFSET: Vector3 = Vector3(2.6, 6.0, 2.6)
const TOTAL_WAVES: int = 3
const FIRST_WAVE_SIZE: int = 6
const CHARACTER_MOVE_SPEED: float = 5.5
const CHARACTER_JUMP_SPEED: float = 6.2
const ALLY_REVIVE_TIME: float = 3.0
const ALLY_INTERACTION_RANGE: float = 2.2
const HOLD_INTERACTION_RANGE: float = 2.0
# Validación básica de ataques de clientes en el anfitrión. El alcance real
# depende del arma; este límite evita peticiones desde el otro extremo del mapa.
const NETWORK_MAX_ATTACK_RANGE: float = 24.0
const NETWORK_MIN_ATTACK_INTERVAL_MSEC: int = 100
const MAX_LOBBY_ALLIES: int = 3
const PARTY_MEMBER_REVIVE_HEALTH_RATIO: float = 0.35
const PARTY_MEMBER_MAX_FALLS: int = 3
# Un derribado pierde 240 puntos de sangrado a 2 por segundo: dos minutos antes
# de morir si nadie lo levanta. Los golpes que le llegan también lo consumen.
const PARTY_MEMBER_BLEED_HEALTH: float = 240.0
const PARTY_MEMBER_BLEED_PER_SECOND: float = 2.0
const VOID_FALL_THRESHOLD: float = -10.0
# La cámara de muerte sube y se aleja en un segundo; después sigue al aliado
# espectado con ese mismo encuadre amplio.
const DEATH_CAM_OFFSET: Vector3 = Vector3(5.0, 12.0, 5.0)
const DEATH_CAM_RISE_TIME: float = 1.0
# Valores provisionales de recuperación de recurso: la regeneración espera un
# margen tras gastar y se detiene al llenar la barra. Ajustar con pruebas.
const RESOURCE_REGEN_DELAY: float = 2.0
const MANA_REGEN_PER_SECOND: float = 10.0
const ENERGY_REGEN_PER_SECOND: float = 10.0
const DEFAULT_BLOCK_COST_FACTOR: float = 0.8
const NO_SHIELD_BLOCK_COST_FACTOR: float = 0.5
const GUARD_BREAK_DURATION: float = 0.0
const ON_FIRE_TICK_INTERVAL: float = 1.0
const ON_FIRE_LINGER_DURATION: float = 4.0
# Ruido provisional: el peso de la armadura separa a un pícaro de un caballero.
# Los valores se ajustan con pruebas y el módulo admitirá más fuentes.
const NOISE_EMIT_INTERVAL: float = 0.25
const MOVE_NOISE_BASE: float = 3.0
const MOVE_NOISE_PER_WEIGHT: float = 0.4
const IDLE_NOISE_RADIUS: float = 1.5
const ATTACK_NOISE_RADIUS: float = 12.0
# El MTU de ENet es de 1392 bytes: los paquetes mayores se fragmentan y pierden
# información, así que las instantáneas (enemigos y party) van por trozos.
const NETWORK_SNAPSHOT_CHUNK_BYTES: int = 1000
const NETWORK_INVENTORY_CHUNK_BYTES: int = 800
const NETWORK_INVENTORY_MAX_CHUNKS: int = 256
# Margen para detectar que el contador de lotes del anfitrión se reinició.
const SNAPSHOT_BATCH_RESET_THRESHOLD: int = 1000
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
var player_attack_cooldown: float = 0.0
var player_push_cooldown: float = 0.0
var boss_attack_timer: float = 0.0
var player_parry_timer: float = 0.0
var enemy_stagger_timer: float = 0.0
var player_blocking: bool = false
var player_guard_broken: bool = false
var player_block_cost_factor: float = NO_SHIELD_BLOCK_COST_FACTOR
var _active_statuses: Dictionary = {}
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
var goal_marker: MeshInstance3D
var goal_position: Vector3 = Vector3(0.0, 1.2, -18.0)
var goal_reached: bool = false
var boss_enemy: CharacterBody3D
var boss_spawner_active: bool = false
var boss_defeated: bool = false
var gameplay_hud
var enemy_system
var noise_system
var noise_emit_timer: float = 0.0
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
var loot_sequence: int = 0
## Contenedor del mundo cuyo botín está abierto en el menú de equipo.
var loot_container: Node3D = null
var loot_items: Array[ItemInstance] = []
var temporary_power_bonus: float = 0.0
var temporary_speed_bonus: float = 0.0
var temporary_buff_time: float = 0.0
var game_camera: GameCamera = GameCamera.new()
var death_cam_active: bool = false
var death_cam_timer: float = 0.0
var death_cam_origin: Vector3 = Vector3.ZERO
var death_cam_target: CharacterBody3D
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
	_spawn_player()
	_spawn_lobby_bots()
	_sync_network_party_players()
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_network_game():
		if not room_manager.room_players_changed.is_connected(_sync_network_party_players):
			room_manager.room_players_changed.connect(_sync_network_party_players)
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
	camera_3d.position = player.position + CAMERA_OFFSET
	camera_3d.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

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
func _simulates_enemies() -> bool:
	return not _is_network_game() or _is_network_server()

func _process(delta: float) -> void:
	# En red ningún menú pausa: el anfitrión debe seguir simulando el mundo
	# aunque el menú de botín o el de pausa estén abiertos.
	if inventory_open and not _is_network_game():
		return
	# Durante un cambio de escena el nivel puede recibir un último fotograma
	# fuera del árbol. El jugador y su mundo ya no son válidos: no simular.
	if not is_inside_tree() or player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return

	_update_network_player_sync(delta)
	_update_network_inventory_sync(delta)
	_update_temporary_buffs(delta)
	if _simulates_enemies():
		_update_player_resources(delta)
	_update_all_status_effects(delta)
	player_attack_cooldown = max(0.0, player_attack_cooldown - delta)
	player_push_cooldown = maxf(0.0, player_push_cooldown - delta)
	player_parry_timer = max(0.0, player_parry_timer - delta)
	enemy_stagger_timer = max(0.0, enemy_stagger_timer - delta)
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally):
			var ally_cooldown = float(ally.get_meta("attack_cooldown", 0.0))
			ally.set_meta("attack_cooldown", max(0.0, ally_cooldown - delta))
			if _simulates_enemies() and not ally.get_meta("bot_replica", false):
				_update_actor_resources(ally, delta)
			if ally.has_meta("blocking"):
				ally.set_meta("blocking", bool(ally.get_meta("blocking", false)))
			var parry_timer := maxf(0.0, float(ally.get_meta("parry_timer", 0.0)) - delta)
			ally.set_meta("parry_timer", parry_timer)

	if _simulates_enemies():
		_update_party_bleed(delta)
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
		if death_cam_active:
			_handle_death_cam_input()
		if _simulates_enemies():
			_handle_allied_ai(delta)
		_update_player_visual_state()
		if _simulates_enemies():
			_emit_party_noise(delta)
			_handle_enemy_ai(delta)
			_check_mission_end()
	else:
		_update_player_visual_state()
	_update_wall_occlusion()
	_follow_camera()
	_update_hud()

func _update_player_resources(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.get_meta("downed", false) or player.get_meta("dead", false):
		return
	player_mana_regen_delay = maxf(0.0, player_mana_regen_delay - delta)
	player_energy_regen_delay = maxf(0.0, player_energy_regen_delay - delta)
	if player_mana_regen_delay <= 0.0 and player_mana < player_max_mana:
		player_mana = minf(player_max_mana, player_mana + MANA_REGEN_PER_SECOND * delta)
	if player_energy_regen_delay <= 0.0 and player_energy < player_max_energy:
		player_energy = minf(player_max_energy, player_energy + ENERGY_REGEN_PER_SECOND * delta)
		if player_guard_broken and player_energy >= player_max_energy - 0.001:
			player_guard_broken = false
			player_energy = player_max_energy
	if player_guard_broken and player_energy < 0.0:
		player_energy = 0.0

func _update_actor_resources(actor: CharacterBody3D, delta: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	var mana_delay := maxf(0.0, float(actor.get_meta("mana_regen_delay", 0.0)) - delta)
	actor.set_meta("mana_regen_delay", mana_delay)
	var mana := float(actor.get_meta("mana", 0.0))
	var max_mana := float(actor.get_meta("max_mana", 0.0))
	if mana_delay <= 0.0 and mana < max_mana:
		actor.set_meta("mana", minf(max_mana, mana + MANA_REGEN_PER_SECOND * delta))
	var buff_time := maxf(0.0, float(actor.get_meta("temporary_buff_time", 0.0)) - delta)
	actor.set_meta("temporary_buff_time", buff_time)
	if buff_time <= 0.0:
		actor.set_meta("temporary_power_bonus", 0.0)
		actor.set_meta("temporary_speed_bonus", 0.0)
	var energy_delay := maxf(0.0, float(actor.get_meta("energy_regen_delay", 0.0)) - delta)
	actor.set_meta("energy_regen_delay", energy_delay)
	var energy := float(actor.get_meta("energy", 0.0))
	var max_energy := float(actor.get_meta("max_energy", 0.0))
	if energy_delay <= 0.0 and energy < max_energy:
		energy = minf(max_energy, energy + ENERGY_REGEN_PER_SECOND * delta)
		actor.set_meta("energy", energy)
		if bool(actor.get_meta("guard_broken", false)) and energy >= max_energy - 0.001:
			actor.set_meta("guard_broken", false)
			actor.set_meta("energy", max_energy)

func _notify_actor_resource_spent(actor: CharacterBody3D, resource_kind: String) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor == player:
		if resource_kind == "mana":
			player_mana_regen_delay = RESOURCE_REGEN_DELAY
		elif resource_kind == "energy":
			player_energy_regen_delay = RESOURCE_REGEN_DELAY
		return
	actor.set_meta("%s_regen_delay" % resource_kind, RESOURCE_REGEN_DELAY)

func _follow_camera() -> void:
	if not death_cam_active:
		game_camera.follow(player)
		return
	if not _can_spectate(death_cam_target):
		death_cam_target = _nearest_spectate_target(death_cam_origin)
	death_cam_timer = minf(death_cam_timer + get_process_delta_time(), DEATH_CAM_RISE_TIME)
	var focus := death_cam_origin
	if death_cam_timer >= DEATH_CAM_RISE_TIME and death_cam_target != null:
		focus = death_cam_target.position
	var blend := smoothstep(0.0, 1.0, death_cam_timer / DEATH_CAM_RISE_TIME)
	game_camera.frame_at(focus, CAMERA_OFFSET.lerp(DEATH_CAM_OFFSET, blend))

## Al morir el jugador local, la cámara se aleja desde arriba sobre el cuerpo y
## queda libre para espectar aliados vivos. En solo la derrota llega a la vez.
func _start_death_camera(origin: Vector3) -> void:
	death_cam_active = true
	death_cam_timer = 0.0
	death_cam_origin = origin
	death_cam_target = _nearest_spectate_target(origin)

func _handle_death_cam_input() -> void:
	if _is_dev_console_open():
		return
	if Input.is_action_just_pressed("attack_primary"):
		_cycle_spectate_target(1)
	elif Input.is_action_just_pressed("defend_parry"):
		_cycle_spectate_target(-1)

func _can_spectate(actor: CharacterBody3D) -> bool:
	return (
		actor != null
		and is_instance_valid(actor)
		and actor.is_inside_tree()
		and actor.get_meta("alive", false)
		and not actor.get_meta("downed", false)
		and not actor.get_meta("dead", false)
	)

func _nearest_spectate_target(origin: Vector3) -> CharacterBody3D:
	var nearest: CharacterBody3D
	var nearest_distance := INF
	for ally in allied_bots:
		if not _can_spectate(ally):
			continue
		var distance := ally.position.distance_to(origin)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = ally
	return nearest

## Clic izquierdo avanza y clic derecho retrocede en la lista de aliados vivos.
func _cycle_spectate_target(direction: int) -> void:
	var previous := death_cam_target
	var candidates: Array[CharacterBody3D] = []
	for ally in allied_bots:
		if _can_spectate(ally):
			candidates.append(ally)
	if candidates.is_empty():
		death_cam_target = null
		return
	var current_index := candidates.find(previous)
	if current_index < 0:
		death_cam_target = candidates[0]
		return
	death_cam_target = candidates[posmod(current_index + direction, candidates.size())]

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
	var resistance_value = float(stats.get("resistance", 10))
	var archetype = str(data.get("archetype", "físico")).to_lower()
	player_talent_bonuses = TalentCatalog.get_bonuses(data.get("unlocked_talents", []))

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
	_update_player_block_cost_factor()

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
	_update_player_facing()
	_handle_quick_inventory_input()
	var push_requested := Input.is_action_pressed("defend_parry") and Input.is_action_just_pressed("attack_primary")
	if push_requested:
		_perform_push()
	elif _handle_bandage_input(delta):
		return
	if not push_requested and _handle_interaction_input(delta):
		player.velocity = Vector3.ZERO
		player.move_and_slide()
		return
	if Input.is_action_just_pressed("attack_primary") and not push_requested:
		_perform_attack()
	if Input.is_action_just_pressed("defend_parry") and not push_requested:
		_start_parry()
	if Input.is_action_just_pressed("jump") and player.is_on_floor():
		player.velocity.y = CHARACTER_JUMP_SPEED

	_update_player_block_cost_factor()
	var block_pressed = Input.is_action_pressed("defend_parry") and not victory and not defeat and not player_guard_broken
	if player_parry_timer > 0.0:
		player_blocking = false
	else:
		player_blocking = block_pressed and not player_guard_broken

	player.velocity.y -= 18.0 * delta
	if player.is_on_floor() and player.velocity.y < 0.0:
		player.velocity.y = 0.0

	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# WASD relativo a la cámara isométrica: W avanza hacia arriba en pantalla.
	var camera_basis := camera_3d.global_transform.basis
	var camera_right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
	var camera_forward := Vector3(-camera_basis.z.x, 0.0, -camera_basis.z.z).normalized()
	var direction := (camera_right * move_input.x - camera_forward * move_input.y).normalized()
	var active_speed = (player_move_speed + temporary_speed_bonus) * (0.55 if player_blocking else 1.0)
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
	var healing_items = _get_quick_category_items(2)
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
			var target_uid := _party_member_uid(target)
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
	if _is_network_game() and not _is_network_server():
		var target_uid := _party_member_uid(member)
		if not target_uid.is_empty():
			_request_party_revive.rpc_id(1, target_uid)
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

func _consume_quick_item(item: ItemInstance) -> void:
	if _is_network_game() and not _is_network_server():
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		controller.get_inventory_system().consume_pouch_item(item)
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
		_open_inventory_overlay()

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
	loot_container = null
	loot_items.clear()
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
	loot_container = null
	loot_items.clear()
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
	for entry in _get_quick_consumables():
		var item := entry as ItemInstance
		if item == null:
			continue
		var item_type := item.get_item_type()
		if category == "healing" and item_type == "bandage":
			matching_items.append(item)
		elif category == "consumables" and item_type in ["potion", "scroll"]:
			matching_items.append(item)
	return matching_items

## El inventario rápido solo ve consumibles cargados en faltiqueras equipadas.
func _get_quick_consumables() -> Array:
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		return controller.get_inventory_system().get_quick_consumables()
	return quick_inventory_items

func _cycle_consumable_slot(direction: int) -> void:
	var consumables = _get_quick_category_items(3)
	if consumables.is_empty():
		return
	quick_consumable_index = wrapi(quick_consumable_index + direction, 0, consumables.size())
	quick_category_changed_at = Time.get_ticks_msec()
	_update_quick_inventory_hud()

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

## Cuerpos que un golpe melee puede alcanzar: enemigos vivos y aliados (bots,
## jugadores remotos y el jugador local). El atacante nunca se incluye.
func _party_actors(source: CharacterBody3D) -> Array[CharacterBody3D]:
	var actors: Array[CharacterBody3D] = []
	var candidates: Array = []
	candidates.append_array(enemies)
	candidates.append_array(allied_bots)
	candidates.append_array(remote_players.values())
	if player != null:
		candidates.append(player)
	for candidate in candidates:
		var actor := candidate as CharacterBody3D
		if actor == null or actor == source or not is_instance_valid(actor) or not actor.is_inside_tree():
			continue
		if actor.get_meta("downed", false) or actor.get_meta("dead", false):
			continue
		if not actor.get_meta("alive", false) and not actor.get_meta("ally", false):
			continue
		actors.append(actor)
	return actors

## Cono horizontal del golpe: radio `attack_range` y apertura `attack_arc`.
func _is_in_melee_cone(origin: Vector3, target: Vector3, aim_direction: Vector3, attack_range: float, attack_arc: float) -> bool:
	var to_target := target - origin
	to_target.y = 0.0
	var distance := to_target.length()
	if distance > attack_range:
		return false
	if distance < 0.05:
		return true
	return aim_direction.angle_to(to_target / distance) <= deg_to_rad(attack_arc) * 0.5

## Cuerpos alcanzados por el cono, del más cercano al más lejano y limitados
## por `max_targets`. No aplica daño: el cliente solo predice el mensaje.
func _melee_targets(source: CharacterBody3D, aim_direction: Vector3, attack_range: float, attack_arc: float, max_targets: int) -> Array[CharacterBody3D]:
	var origin := source.global_position
	var hits: Array[CharacterBody3D] = []
	for actor in _party_actors(source):
		if _is_in_melee_cone(origin, actor.global_position, aim_direction, attack_range, attack_arc):
			hits.append(actor)
	hits.sort_custom(func(a: CharacterBody3D, b: CharacterBody3D) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position)
	)
	if max_targets > 0 and hits.size() > max_targets:
		hits.resize(max_targets)
	return hits

## Aplica el golpe a todo lo que alcance el cono. Los aliados reciben fuego
## amigo: es el castigo por mal posicionamiento, no un objetivo elegido.
func _apply_melee_swing(source: CharacterBody3D, aim_direction: Vector3, damage: float, damage_type_id: String, attack_range: float, attack_arc: float, max_targets: int) -> Array[CharacterBody3D]:
	var hits := _melee_targets(source, aim_direction, attack_range, attack_arc, max_targets)
	for target in hits:
		var direction := _relative_hit_direction(source, target)
		if target.get_meta("ally", false):
			_apply_friendly_fire(source, target, damage * _damage_multiplier_for_direction(direction), damage_type_id, direction, false)
			continue
		var final_damage := maxf(0.0, _apply_player_damage_to_enemy(target, damage, damage_type_id, direction, false, source))
		_show_hit_indicator(target, direction, final_damage)
		if _is_network_game() and _is_network_server():
			_sync_attack_visual.rpc(_ensure_network_enemy_id(target), direction, final_damage)
		if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
			_kill_enemy(target, true)
	return hits

func _execute_player_push(source: CharacterBody3D, aim_direction: Vector3, settings: Dictionary) -> void:
	if source == null or not is_instance_valid(source) or not _simulates_enemies():
		return
	var affected := 0
	var rescued := 0
	var targets: Array = enemies.duplicate()
	if boss_enemy != null and is_instance_valid(boss_enemy) and not targets.has(boss_enemy):
		targets.append(boss_enemy)
	for enemy in targets:
		if enemy == null or not is_instance_valid(enemy) or not bool(enemy.get_meta("alive", false)):
			continue
		if not _is_in_melee_cone(
			source.global_position,
			enemy.global_position,
			aim_direction,
			float(settings["range"]),
			float(settings["arc"])
		):
			continue
		var was_pouncing := not str(enemy.get_meta("pounce_state", "")).is_empty()
		var knockback_direction: Vector3 = enemy.global_position - source.global_position
		knockback_direction.y = 0.0
		enemy_system.apply_push(
			enemy,
			knockback_direction,
			float(settings["knockback"]),
			float(settings["stagger"])
		)
		affected += 1
		if was_pouncing:
			rescued += 1
	if status_label == null:
		return
	if rescued > 0:
		status_label.text = tr("UI_WOLF_RESCUED")
	elif affected > 0:
		status_label.text = tr("UI_PUSH_USED") % affected
	else:
		status_label.text = tr("UI_PUSH_MISS")

## Dirección desde la que llega el golpe, medida contra la cara de quien lo
## recibe: "Trasero" es un golpe por la espalda. No sirve la cara del atacante,
## porque el ratón la fija en el objetivo y todo saldría frontal.
func _relative_hit_direction(attacker: CharacterBody3D, target: CharacterBody3D) -> String:
	if attacker == null or target == null:
		return "Frontal"
	var to_attacker := attacker.global_position - target.global_position
	to_attacker.y = 0.0
	if to_attacker.length_squared() < 0.0001:
		return "Frontal"
	var forward := -target.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return "Frontal"
	var dot := forward.normalized().dot(to_attacker.normalized())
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

func _perform_push() -> void:
	if player_push_cooldown > 0.0 or victory or defeat:
		return
	if player_guard_broken:
		status_label.text = tr("UI_GUARD_BROKEN")
		return
	var weapon := _get_active_weapon()
	var shield := _get_equipped_shield()
	var settings := _push_settings(weapon, shield)
	var aim_direction := _get_mouse_world_direction()
	if aim_direction.length_squared() < 0.0001:
		aim_direction = -player.global_transform.basis.z
	aim_direction.y = 0.0
	aim_direction = aim_direction.normalized()
	player_push_cooldown = float(settings["cooldown"])
	if _simulates_enemies():
		_execute_player_push(player, aim_direction, settings)
	else:
		_request_player_push.rpc_id(1, aim_direction, _active_weapon_slot_group())

func _push_settings(weapon: ItemInstance, shield: ItemInstance) -> Dictionary:
	var source := weapon if weapon != null else shield
	if source == null:
		return {
			"range": 2.8,
			"arc": 90.0,
			"cooldown": 1.2,
			"knockback": 6.0,
			"stagger": 0.55,
		}
	return {
		"range": source.get_push_range(),
		"arc": shield.get_push_arc() if shield != null else source.get_push_arc(),
		"cooldown": source.get_push_cooldown(),
		"knockback": source.get_push_knockback(),
		"stagger": source.get_push_stagger_duration(),
	}

func _perform_attack() -> void:
	if player_attack_cooldown > 0.0 or victory or defeat:
		return
	var active_weapon := _get_active_weapon()
	if active_weapon == null:
		status_label.text = tr("UI_NO_EQUIPPED_WEAPON")
		return
	var selected_data = _get_selected_character_data()
	var archetype = str(selected_data.get("archetype", "físico")).to_lower()
	var is_mage = archetype in ["mágico", "magical"]
	var attack_mode := active_weapon.get_attack_mode()
	if attack_mode == "bow" and archetype not in ["físico", "physical"]:
		status_label.text = tr("UI_BOW_REQUIRES_PHYSICAL")
		return
	var is_bow = attack_mode == "bow"
	var is_magic_ranged = attack_mode == "arcane_focus" and is_mage
	var is_ranged = is_bow or is_magic_ranged
	var attack_range := active_weapon.get_attack_range()
	var aim_direction := _get_mouse_world_direction()
	if aim_direction.length_squared() < 0.0001:
		aim_direction = -player.global_transform.basis.z
		aim_direction.y = 0.0
		aim_direction = aim_direction.normalized()
	if is_bow and active_weapon.ammo <= 0:
		status_label.text = tr("UI_NO_ARROWS")
		return
	var mana_cost = active_weapon.get_mana_cost() if is_magic_ranged else 0.0
	if player_mana < mana_cost:
		status_label.text = tr("UI_NOT_ENOUGH_MANA")
		return

	var weapon_damage := active_weapon.get_damage()
	# El multiplicador por dirección se aplica al impactar el proyectil o por
	# objetivo en melee: con fuego libre no se sabe a quién se va a dar.
	# `backstab_damage_pct` se suma por objetivo cuando el golpe entra por la
	# espalda (`_apply_player_damage_to_enemy()`).
	var damage = player_attack_power + temporary_power_bonus + weapon_damage
	var damage_pct := 0.0
	if is_ranged:
		damage_pct = float(player_talent_bonuses.get("ranged_damage_pct" if is_bow else "magic_damage_pct", 0.0))
	else:
		damage_pct = float(player_talent_bonuses.get("melee_damage_pct", 0.0))
	damage *= 1.0 + damage_pct / 100.0
	var attack_speed := active_weapon.get_attack_speed()
	# El cliente predice la visual, pero solo el anfitrión consume estado mutable.
	var local_player_is_authority := not _is_network_game() or _is_network_server()
	if local_player_is_authority:
		if is_bow:
			active_weapon.consume_ammo()
		if mana_cost > 0.0:
			player_mana = maxf(0.0, player_mana - mana_cost)
			_notify_actor_resource_spent(player, "mana")
		_degrade_item(active_weapon)
	var attack_color: Color = active_weapon.get_icon_color() if is_ranged else Color.WHITE
	var weapon_type_id := active_weapon.get_damage_type_id()
	if is_magic_ranged:
		# Un foco lanzado por un mago hace daño arcano, no el tipo físico del palo.
		weapon_type_id = "arcane"
	elif weapon_type_id.is_empty():
		if active_weapon.get_attack_mode() == "bow":
			weapon_type_id = "piercing"
		else:
			weapon_type_id = "slashing"
	if is_ranged:
		# El daño viaja con el proyectil y se aplica al impactar: se puede fallar.
		var projectile_speed := active_weapon.get_projectile_speed()
		var endpoint := player.global_position + aim_direction * attack_range
		if _simulates_enemies():
			var on_hit := _on_party_projectile_hit.bind(damage, weapon_type_id, true, true, player)
			_spawn_projectile(player, endpoint, attack_color, projectile_speed, attack_range, on_hit)
			_broadcast_projectile_visual(player.global_position, endpoint, attack_color, projectile_speed, attack_range)
		else:
			# El cliente ve su proyectil al instante; el anfitrión simula el real.
			_spawn_projectile(player, endpoint, attack_color, projectile_speed, attack_range)
			_request_ranged_shot.rpc_id(1, aim_direction, _active_weapon_slot_group())
	else:
		var attack_arc := active_weapon.get_attack_arc()
		var max_targets := active_weapon.get_max_targets()
		var hits: Array[CharacterBody3D] = []
		if _simulates_enemies():
			hits = _apply_melee_swing(player, aim_direction, damage, weapon_type_id, attack_range, attack_arc, max_targets)
		else:
			# El cliente solo predice a quién alcanza para el mensaje; el daño
			# lo aplica el anfitrión, dueño de los enemigos y de la party.
			hits = _melee_targets(player, aim_direction, attack_range, attack_arc, max_targets)
			_request_melee_swing.rpc_id(1, aim_direction, _active_weapon_slot_group())
		if hits.is_empty():
			status_label.text = tr("UI_MELEE_MISS")
		elif hits.size() == 1:
			var hit_direction := _relative_hit_direction(player, hits[0])
			status_label.text = tr("UI_MELEE_HIT_STATUS") % tr(_hit_direction_key(hit_direction))
		else:
			status_label.text = tr("UI_MELEE_HIT_MULTI") % hits.size()
	if noise_system != null:
		noise_system.emit(player.global_position, ATTACK_NOISE_RADIUS, player)
	player_attack_cooldown = 0.45 / max(0.25, attack_speed)
	if is_bow:
		status_label.text = tr("UI_ARROW_ATTACK_STATUS") % [
			active_weapon.ammo,
			active_weapon.get_max_ammo(),
		]
	elif is_magic_ranged:
		status_label.text = tr("UI_SPELL_ATTACK_STATUS") % mana_cost
	_update_hud()

## Crea el proyectil en la posición del tirador. Sin callback es solo visual
## (clientes); con callback, el anfitrión aplica el daño al impactar.
func _spawn_projectile(source: CharacterBody3D, target_position: Vector3, color: Color, speed: float, max_distance: float, on_hit: Callable = Callable()) -> ProjectileScript:
	var projectile := ProjectileScript.new()
	add_child(projectile)
	# El origen y el objetivo ya son centros de cuerpo: no se les suma altura o
	# el proyectil pasa por encima de la cabeza del enemigo.
	var origin := source.global_position
	var direction := target_position - origin
	if direction.is_zero_approx():
		direction = -source.global_transform.basis.z
	projectile.setup(origin, direction, speed, max_distance, color, on_hit, [source.get_rid()])
	return projectile

func _broadcast_projectile_visual(from_position: Vector3, to_position: Vector3, color: Color, speed: float, max_distance: float, shooter_peer_id: int = 0) -> void:
	if not _is_network_game() or not _is_network_server():
		return
	var origin := from_position
	var direction := to_position - origin
	_sync_projectile_visual.rpc(origin, direction, color, speed, max_distance, shooter_peer_id)

@rpc("authority", "call_remote", "unreliable")
func _sync_projectile_visual(origin: Vector3, direction: Vector3, color: Color, speed: float, max_distance: float, shooter_peer_id: int) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	if shooter_peer_id > 0 and shooter_peer_id == api.get_unique_id():
		# El tirador ya dibujó su proyectil al disparar.
		return
	var projectile := ProjectileScript.new()
	add_child(projectile)
	projectile.setup(origin, direction, speed, max_distance, color)

## Impacto de un proyectil del grupo. Golpea al primer cuerpo: enemigos reciben
## daño normal y aliados fuego amigo; el resto de cuerpos solo detiene la flecha.
func _on_party_projectile_hit(collider: Object, damage: float, damage_type_id: String, is_ranged: bool, by_player: bool, source: CharacterBody3D) -> void:
	var target := collider as CharacterBody3D
	if target == null or not is_instance_valid(target) or source == null or not is_instance_valid(source):
		return
	if target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	var direction := _relative_hit_direction(source, target)
	if target == player or target.get_meta("ally", false):
		_apply_friendly_fire(source, target, damage * _damage_multiplier_for_direction(direction), damage_type_id, direction, is_ranged)
		return
	if not target.get_meta("alive", false):
		return
	var final_damage := maxf(0.0, _apply_player_damage_to_enemy(target, damage, damage_type_id, direction, is_ranged, source))
	_show_hit_indicator(target, direction, final_damage)
	if _is_network_game() and _is_network_server():
		_sync_attack_visual.rpc(_ensure_network_enemy_id(target), direction, final_damage)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		_kill_enemy(target, by_player)

## Impacto de un proyectil enemigo. Puede acertar a otro enemigo: es fuego amigo.
func _on_enemy_projectile_hit(collider: Object, enemy: CharacterBody3D, raw_damage: float, damage_type_id: String) -> void:
	var target := collider as CharacterBody3D
	if target == null or not is_instance_valid(target) or enemy == null or not is_instance_valid(enemy) or target == enemy:
		return
	if target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	if target == player or target.get_meta("ally", false):
		var direction := _relative_hit_direction(enemy, target)
		_apply_enemy_damage_to_player(enemy, target, raw_damage * _damage_multiplier_for_direction(direction), direction)
		return
	if not target.get_meta("alive", false):
		return
	var direction := _relative_hit_direction(enemy, target)
	var final_damage := maxf(0.0, _apply_player_damage_to_enemy(target, raw_damage, damage_type_id, direction, true, enemy))
	_show_hit_indicator(target, direction, final_damage)
	if _is_network_game() and _is_network_server():
		_sync_attack_visual.rpc(_ensure_network_enemy_id(target), direction, final_damage)
	if final_damage > 0.0 and float(target.get_meta("health", 12.0)) <= 0.0:
		_kill_enemy(target, false)

func _apply_friendly_fire(source: CharacterBody3D, target: CharacterBody3D, raw_damage: float, damage_type_id: String, direction: String, is_ranged: bool = true) -> void:
	var context := DamageContext.new()
	context.source = source
	context.target = target
	context.raw_damage = raw_damage
	context.damage_type_id = damage_type_id
	context.direction = direction
	context.is_ranged = is_ranged
	_apply_damage_result(target, _apply_damage_context(context))

## Único cierre de un enemigo derrotado: oculta el cuerpo, cuenta la baja y
## suelta su equipo como cadáver saqueable.
func _kill_enemy(target: CharacterBody3D, defeated_by_player: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	# Dos impactos en el mismo tick no deben contar la baja dos veces.
	if not target.get_meta("alive", true):
		return
	if enemy_system != null:
		enemy_system.interrupt_pounce(target)
	var corpse_position := target.global_position
	var corpse_color: Color = target.get_meta("body_color", Color(0.4, 0.5, 0.3))
	var equipped_value = target.get_meta("enemy_equipped", {})
	var equipped: Dictionary = equipped_value if equipped_value is Dictionary else {}
	# Toda arma o escudo cae al suelo; el cadáver conserva solo la ropa y el
	# equipo. Un arma de dos huecos ocupa dos ranuras con la misma instancia y
	# cae una sola vez.
	var dropped_items: Array[ItemInstance] = []
	var corpse_items: Array[ItemInstance] = []
	for slot_name in equipped:
		var item := equipped[slot_name] as ItemInstance
		if item == null or dropped_items.has(item) or corpse_items.has(item):
			continue
		if str(slot_name).begins_with("weapon"):
			dropped_items.append(item)
		else:
			corpse_items.append(item)
	target.set_meta("alive", false)
	target.visible = false
	target.position.y = -100.0
	enemies_killed += 1
	wave_kills += 1
	if status_label != null:
		status_label.text = tr("UI_ENEMY_FALLEN")
	if defeated_by_player:
		target.set_meta("defeated_by_player", true)
	if boss_enemy == target:
		# El jefe queda derrotado de forma permanente, incluso si luego
		# su cuerpo cae al vacío o lo remata un aliado.
		_mark_boss_defeated(target)
	for index in range(dropped_items.size()):
		_spawn_ground_weapon(corpse_position, dropped_items[index], index)
	if not corpse_items.is_empty():
		_spawn_corpse(corpse_position, corpse_color, corpse_items)

## Crea el cadáver en el anfitrión y replica a los clientes solo los ids.
func _spawn_corpse(spawn_position: Vector3, color: Color, items: Array[ItemInstance]) -> void:
	loot_sequence += 1
	var corpse := EnemyCorpseScript.new()
	corpse.loot_id = loot_sequence
	corpse.items = items
	for item in items:
		corpse.display_ids.append(item.definition_id)
	corpse.setup(color)
	corpse.position = Vector3(spawn_position.x, maxf(0.2, spawn_position.y - 1.0), spawn_position.z)
	add_child(corpse)
	if _is_network_game() and _is_network_server():
		_spawn_corpse_visual.rpc(corpse.loot_id, corpse.global_position, color, corpse.display_ids)

## Abre el menú de equipo con el botín de un contenedor del mundo. Nada pasa al
## cofre en partida: el jugador arrastra el objeto a una ranura y lo sustituido
## vuelve al mismo contenedor.
func _loot_corpse(corpse: EnemyCorpse, _actor: CharacterBody3D) -> void:
	_open_loot_overlay(corpse)

func _open_loot_overlay(container: Node3D) -> void:
	if container == null or not is_instance_valid(container) or inventory_open:
		return
	var items := _container_loot_items(container)
	if items.is_empty():
		return
	loot_container = container
	loot_items = items
	_open_inventory_overlay(items, Callable(self, "_pick_loot"))

## Botín del cadáver para el menú: instancias reales en el anfitrión e
## instancias de solo lectura en el cliente, que solo conoce los ids. El arma
## caída no abre menú: se cambia sola al mantener `E`.
func _container_loot_items(container: Node3D) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		if not corpse.items.is_empty():
			# Copia: el menú no debe compartir el array autoritativo del cadáver.
			for item in corpse.items:
				items.append(item)
			return items
		return _display_instances(corpse.display_ids)
	return items

func _display_instances(item_ids: PackedStringArray) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	for item_id in item_ids:
		var item := ItemCatalog.create_instance(item_id)
		if item != null:
			items.append(item)
	return items

## El jugador soltó un objeto del botín en una ranura.
func _pick_loot(slot_name: String, item_index: int) -> void:
	if item_index < 0 or item_index >= loot_items.size() or loot_container == null:
		return
	var item_id := loot_items[item_index].definition_id
	if _is_network_game() and not _is_network_server():
		_request_loot_swap.rpc_id(1, loot_container.loot_id, item_id, slot_name)
		return
	var system := _local_inventory_system()
	if system == null:
		return
	if _swap_loot_into_slot(loot_container, system, item_id, slot_name):
		_notify_inventory_changed()
	_refresh_loot_overlay()

## Mueve un objeto del contenedor a la ranura pedida y devuelve al contenedor
## lo que ocupaba. Sin objeto o sin encaje no cambia nada.
func _swap_loot_into_slot(container: Node3D, system: InventorySystem, item_id: String, slot_name: String) -> bool:
	var item := _take_container_item(container, item_id)
	if item == null:
		return false
	var removed: Variant = system.replace_in_slot(item, slot_name)
	if removed == null:
		_add_container_items(container, [item])
		return false
	_add_container_items(container, removed)
	_refresh_container(container)
	return true

func _take_container_item(container: Node3D, item_id: String) -> ItemInstance:
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		if ground.item != null and ground.item.definition_id == item_id:
			var taken := ground.item
			ground.item = null
			return taken
		return null
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for index in range(corpse.items.size()):
			if corpse.items[index].definition_id == item_id:
				var taken := corpse.items[index]
				corpse.items.remove_at(index)
				return taken
		return null
	return null

func _add_container_items(container: Node3D, items: Array) -> void:
	if items.is_empty():
		return
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		ground.item = items[0] as ItemInstance
		return
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for item in items:
			if item is ItemInstance:
				corpse.items.append(item as ItemInstance)

## Recalcula los ids visibles, los replica y retira el contenedor si queda vacío.
## Los ids salen del estado autoritativo del contenedor, no de lo que mostraba.
func _refresh_container(container: Node3D) -> void:
	if container == null or not is_instance_valid(container):
		return
	var ids := PackedStringArray()
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		if ground.item != null:
			ids.append(ground.item.definition_id)
		ground.display_ids = ids
		ground.set_display_items(ids)
	elif container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for item in corpse.items:
			ids.append(item.definition_id)
		corpse.display_ids = ids
	if ids.is_empty():
		_remove_loot_container(container)
		return
	if _is_network_game() and _is_network_server():
		_sync_container_contents.rpc(container.loot_id, ids)

func _remove_loot_container(container: Node3D) -> void:
	if container == null or not is_instance_valid(container):
		return
	var loot_id: int = container.get("loot_id")
	container.queue_free()
	if loot_container == container:
		_close_inventory_overlay()
	if _is_network_game() and _is_network_server():
		_remove_loot_container_visual.rpc(loot_id)

func _find_loot_container(loot_id: int) -> Node3D:
	for node in get_tree().get_nodes_in_group("loot_containers"):
		if node is Node3D and (node as Node3D).loot_id == loot_id:
			return node as Node3D
	return null

## Tras un intercambio, la pantalla abierta muestra lo que queda en el contenedor.
func _refresh_loot_overlay() -> void:
	if inventory_overlay_screen == null or not is_instance_valid(inventory_overlay_screen):
		return
	if loot_container == null or not is_instance_valid(loot_container):
		_close_inventory_overlay()
		return
	loot_items = _container_loot_items(loot_container)
	if loot_items.is_empty():
		_close_inventory_overlay()
		return
	inventory_overlay_screen.call("set_pending_items", loot_items)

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
	if _find_loot_container(loot_id) != null:
		return
	var corpse := EnemyCorpseScript.new()
	corpse.loot_id = loot_id
	corpse.display_ids = item_ids
	corpse.setup(color)
	add_child(corpse)
	corpse.global_position = spawn_position

@rpc("authority", "call_remote", "reliable")
func _sync_container_contents(loot_id: int, item_ids: PackedStringArray) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	var container := _find_loot_container(loot_id)
	if container == null:
		return
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		ground.display_ids = item_ids
		ground.set_display_items(item_ids)
	else:
		(container as EnemyCorpse).display_ids = item_ids
	if loot_container == container:
		_refresh_loot_overlay()

@rpc("authority", "call_remote", "reliable")
func _remove_loot_container_visual(loot_id: int) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	var container := _find_loot_container(loot_id)
	if container != null:
		container.queue_free()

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
	var container := _find_loot_container(loot_id)
	if container == null:
		return
	if sender_actor.global_position.distance_to(container.global_position) > HOLD_INTERACTION_RANGE + 2.0:
		return
	if not _swap_loot_into_slot(container, system, item_id, slot_name):
		_loot_swap_failed.rpc_id(sender_id, "UI_LOOT_SWAP_FAILED")
		return
	_update_remote_actor_equipment(sender_actor)
	_send_authoritative_inventory(sender_id)

@rpc("authority", "call_remote", "reliable")
func _loot_swap_failed(translation_key: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	_show_loot_message(translation_key)

func _show_loot_message(translation_key: String) -> void:
	if inventory_overlay_screen != null and is_instance_valid(inventory_overlay_screen):
		inventory_overlay_screen.call("show_message", translation_key)
	elif status_label != null:
		status_label.text = tr(translation_key)

## Crea el arma caída en el anfitrión y replica a los clientes solo su id.
func _spawn_ground_weapon(spawn_position: Vector3, item: ItemInstance, offset_index: int = 0) -> void:
	if item == null:
		return
	loot_sequence += 1
	var ground := GroundWeaponScript.new()
	ground.loot_id = loot_sequence
	ground.item = item
	ground.display_ids = PackedStringArray([item.definition_id])
	ground.setup(item.definition_id)
	var offset := Vector3(0.55 + 0.45 * float(offset_index), 0.0, 0.3 * float(offset_index))
	ground.position = Vector3(spawn_position.x, maxf(0.2, spawn_position.y - 1.0), spawn_position.z) + offset
	add_child(ground)
	if _is_network_game() and _is_network_server():
		_spawn_ground_weapon_visual.rpc(ground.loot_id, ground.global_position, item.definition_id)

## El arma del suelo se cambia automáticamente: el arma va a la mano principal
## del set activo y el escudo a la secundaria, para no reemplazar el arma
## principal. Lo sustituido queda en el mismo montón (o en otro al lado), nunca
## en el cofre.
func _take_ground_weapon(ground: GroundWeapon, _actor: CharacterBody3D) -> void:
	if ground == null or not is_instance_valid(ground):
		return
	# En un cliente `ground.item` es null: solo conoce el id.
	if _is_network_game() and not _is_network_server():
		_request_ground_weapon_swap.rpc_id(1, ground.loot_id, _active_weapon_slot_group())
		return
	if ground.item == null:
		return
	var system := _local_inventory_system()
	if system == null:
		return
	if not _swap_ground_weapon(ground, system):
		_show_loot_message("UI_WEAPON_SWAP_FAILED")

## Ranura destino del objeto: la secundaria para un escudo, la principal para un
## arma; si no encaja en el set pedido (el activo por defecto), prueba el otro.
func _ground_weapon_slot(system: InventorySystem, item: ItemInstance, preferred_set: String = "") -> String:
	if system == null or item == null:
		return ""
	var is_shield := item.get_item_type() == ItemDefinition.TYPE_SHIELD
	var active := preferred_set if preferred_set in ["weapon_1", "weapon_2"] else _active_weapon_slot_group()
	var sets := [active, "weapon_2" if active == "weapon_1" else "weapon_1"]
	for set_group in sets:
		var slot_name := str(set_group) + ("_2" if is_shield else "_1")
		if system.can_replace(item, slot_name):
			return slot_name
	return ""

## Coloca el objeto del suelo en su ranura y devuelve al montón lo sustituido.
## Si el objeto ocupaba dos ranuras, el segundo objeto retirado va a otro montón
## cercano para no perderlo.
func _swap_ground_weapon(ground: GroundWeapon, system: InventorySystem, preferred_set: String = "") -> bool:
	if ground == null or not is_instance_valid(ground) or ground.item == null or system == null:
		return false
	var item := ground.item
	var slot_name := _ground_weapon_slot(system, item, preferred_set)
	if slot_name.is_empty():
		return false
	var removed: Variant = system.replace_in_slot(item, slot_name)
	if removed == null:
		return false
	var ground_position := ground.global_position
	ground.item = null
	var leftovers: Array = removed
	if not leftovers.is_empty():
		ground.item = leftovers[0] as ItemInstance
		leftovers.remove_at(0)
	_refresh_container(ground)
	for index in range(leftovers.size()):
		_spawn_ground_weapon(ground_position, leftovers[index] as ItemInstance, index + 1)
	return true

func _get_inventory_weapon_slot(system: InventorySystem, slot_group: String) -> String:
	if system == null or slot_group not in ["weapon_1", "weapon_2"]:
		return ""
	for slot_name in system.equipped.keys():
		if str(slot_name).begins_with(slot_group) and system.equipped[slot_name] != null:
			return str(slot_name)
	return ""

@rpc("authority", "call_remote", "reliable")
func _spawn_ground_weapon_visual(loot_id: int, spawn_position: Vector3, item_id: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	if _find_loot_container(loot_id) != null:
		return
	var ground := GroundWeaponScript.new()
	ground.loot_id = loot_id
	ground.display_ids = PackedStringArray([item_id])
	ground.setup(item_id)
	add_child(ground)
	ground.global_position = spawn_position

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
	var ground := _find_loot_container(loot_id) as GroundWeapon
	if ground == null or ground.item == null:
		return
	if sender_actor.global_position.distance_to(ground.global_position) > HOLD_INTERACTION_RANGE + 2.0:
		return
	if not _swap_ground_weapon(ground, system, set_group):
		_loot_swap_failed.rpc_id(sender_id, "UI_WEAPON_SWAP_FAILED")
		return
	_update_remote_actor_equipment(sender_actor)
	_send_authoritative_inventory(sender_id)

func _get_active_weapon() -> ItemInstance:
	if not is_inside_tree():
		return null
	return _get_inventory_weapon(_local_inventory_system(), _active_weapon_slot_group())

func _active_weapon_slot_group() -> String:
	var category := str(quick_inventory_categories[quick_inventory_category])
	return category if category in ["weapon_1", "weapon_2"] else "weapon_1"

func _get_inventory_weapon(system: InventorySystem, slot_group: String) -> ItemInstance:
	var slot_name := _get_inventory_weapon_slot(system, slot_group)
	if slot_name.is_empty():
		return null
	return system.equipped.get(slot_name) as ItemInstance

func _degrade_equipped_armor() -> void:
	if not is_inside_tree():
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var degraded_items: Array[ItemInstance] = []
	for entry in controller.get_inventory_system().equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() in ["armor", "shield"] and not degraded_items.has(item):
			_degrade_item(item)
			degraded_items.append(item)

func _degrade_item(item: ItemInstance) -> void:
	if item == null:
		return
	item.degrade()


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
	elif player_blocking and not player_guard_broken:
		target_color = base_color.darkened(0.35)
	if player_guard_broken:
		target_color = Color(1.0, 0.18, 0.12)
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
	var active_weapon := _get_active_weapon()
	weapon_cube.visible = active_weapon != null
	if active_weapon == null:
		return
	var weapon_color := active_weapon.get_icon_color()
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

## Emite el ruido de pasos del grupo. La armadura pesa: un pícaro con ropa se
## oye a pocos metros y un caballero de placas se oye antes de ser visto.
func _emit_party_noise(delta: float) -> void:
	if noise_system == null:
		return
	noise_emit_timer -= delta
	if noise_emit_timer > 0.0:
		return
	noise_emit_timer = NOISE_EMIT_INTERVAL
	_emit_actor_noise(player)
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		if ally.get_meta("network_player", false) or ally.get_meta("bot_replica", false):
			continue
		_emit_actor_noise(ally)

func _emit_actor_noise(actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var moving := Vector2(actor.velocity.x, actor.velocity.z).length() > 0.5
	var radius := IDLE_NOISE_RADIUS
	if moving:
		radius = MOVE_NOISE_BASE + _actor_armor_weight(actor) * MOVE_NOISE_PER_WEIGHT
	noise_system.emit(actor.global_position, radius, actor)

func _actor_armor_weight(actor: CharacterBody3D) -> float:
	var equipped := _get_bot_equipped_dict(actor) if actor != player else _get_player_equipped_dict()
	var total := 0.0
	for item in equipped.values():
		if item is ItemInstance and item.get_item_type() == ItemDefinition.TYPE_ARMOR:
			total += item.get_weight()
	return total

func _enemy_attack(enemy: CharacterBody3D, target: CharacterBody3D = null) -> void:
	if victory or defeat:
		return
	if target == null:
		target = player
	if target == null:
		return
	if target.get_meta("dead", false):
		return
	# El ataque consume el cooldown del enemigo, también si lo paran o lo bloquean.
	enemy.set_meta("attack_cooldown", 1.0 / maxf(0.25, float(enemy.get_meta("attack_speed", 1.0))))
	var is_ranged_attack := str(enemy.get_meta("attack_mode", "melee")) != "melee"
	if is_ranged_attack:
		_fire_enemy_projectile(enemy, target)
		return

	if target == player:
		var attack_direction = _relative_hit_direction(enemy, player)
		if player_parry_timer > 0.0 and not player.get_meta("downed", false) and attack_direction == "Frontal":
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
				_kill_enemy(enemy, true)
			return

		var incoming_damage_to_player: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(attack_direction)
		if enemy.get_meta("boss", false):
			var pattern = enemy.get_meta("attack_pattern", "slam")
			if pattern == "charge":
				incoming_damage_to_player *= 1.35
				if status_label != null:
					status_label.text = tr("UI_GHAROK_CHARGE_ATTACK")
			elif pattern == "sweep":
				incoming_damage_to_player *= 1.2
				if status_label != null:
					status_label.text = tr("UI_GHAROK_SWEEP_ATTACK")
			else:
				if status_label != null:
					status_label.text = tr("UI_GHAROK_SLAM_ATTACK")
			incoming_damage_to_player *= 1.4
		_degrade_equipped_armor()
		_apply_enemy_damage_to_player(enemy, player, incoming_damage_to_player, attack_direction)
		return

	var target_attack_direction = _relative_hit_direction(enemy, target)
	var incoming_damage_to_target: float = float(enemy.get_meta("damage", 8.0)) * _damage_multiplier_for_direction(target_attack_direction)
	if target.get_meta("ally", false):
		_apply_enemy_damage_to_actor(enemy, target, incoming_damage_to_target, target_attack_direction)
	else:
		var target_health = float(target.get_meta("health", 100.0)) - incoming_damage_to_target
		target.set_meta("health", target_health)
		if target_health <= 0.0:
			target.set_meta("alive", false)
			target.visible = false
			target.position.y = -100.0

func _apply_enemy_pounce_damage(enemy: CharacterBody3D, target: CharacterBody3D, damage: float) -> void:
	if not _simulates_enemies() or enemy == null or target == null:
		return
	if not is_instance_valid(enemy) or not is_instance_valid(target):
		return
	if not bool(enemy.get_meta("alive", false)) or bool(target.get_meta("dead", false)):
		return
	var direction := _relative_hit_direction(enemy, target)
	_apply_enemy_damage_to_actor(enemy, target, maxf(0.0, damage), direction)
	if status_label != null:
		status_label.text = tr("UI_WOLF_PINNING")

func _apply_pounce_knockback(actor: CharacterBody3D, direction: Vector3, strength: float) -> void:
	if actor == null or not is_instance_valid(actor) or actor.get_meta("dead", false) or actor.get_meta("downed", false):
		return
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.0001:
		return
	flat_direction = flat_direction.normalized()
	if _is_network_game() and _is_network_server() and bool(actor.get_meta("network_player", false)):
		var peer_id := int(actor.get_meta("peer_id", -1))
		if peer_id > 1:
			_sync_pounce_knockback.rpc_id(peer_id, flat_direction, strength)
		return
	_queue_pounce_knockback(actor, flat_direction * strength)

func _queue_pounce_knockback(actor: CharacterBody3D, velocity: Vector3) -> void:
	var current: Vector3 = actor.get_meta("pounce_knockback_velocity", Vector3.ZERO)
	actor.set_meta("pounce_knockback_velocity", current + velocity)

func _consume_pounce_knockback(actor: CharacterBody3D, delta: float) -> Vector3:
	var velocity: Vector3 = actor.get_meta("pounce_knockback_velocity", Vector3.ZERO)
	if velocity.length_squared() <= 0.0001:
		actor.set_meta("pounce_knockback_velocity", Vector3.ZERO)
		return Vector3.ZERO
	actor.set_meta("pounce_knockback_velocity", velocity.move_toward(Vector3.ZERO, 18.0 * delta))
	return velocity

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
	_queue_pounce_knockback(player, flat_direction.normalized() * strength)

## Dispara el arma a distancia del enemigo. El daño se resuelve al impactar, así
## que el jugador puede esquivar la flecha moviéndose.
func _fire_enemy_projectile(enemy: CharacterBody3D, target: CharacterBody3D) -> void:
	var color: Color = enemy.get_meta("attack_color", Color.WHITE)
	var speed := maxf(1.0, float(enemy.get_meta("projectile_speed", 22.0)))
	var max_distance := maxf(1.0, float(enemy.get_meta("attack_range", 12.0)))
	var damage := float(enemy.get_meta("damage", 8.0))
	var damage_type := str(enemy.get_meta("damage_type", "piercing"))
	var on_hit := _on_enemy_projectile_hit.bind(enemy, damage, damage_type)
	_spawn_projectile(enemy, target.global_position, color, speed, max_distance, on_hit)
	_broadcast_projectile_visual(enemy.global_position, target.global_position, color, speed, max_distance)

## Dispara el arma a distancia de un bot aliado; el daño se resuelve al impactar.
func _fire_ally_projectile(ally: CharacterBody3D, target: CharacterBody3D, damage: float, damage_type_id: String, color: Color, speed: float, max_distance: float) -> void:
	var on_hit := _on_party_projectile_hit.bind(damage, damage_type_id, true, true, ally)
	_spawn_projectile(ally, target.global_position, color, maxf(1.0, speed), maxf(1.0, max_distance), on_hit)
	_broadcast_projectile_visual(ally.global_position, target.global_position, color, speed, max_distance)

func _apply_party_member_damage(member: CharacterBody3D, damage: float) -> void:
	if member == null or not is_instance_valid(member) or member.get_meta("dead", false):
		return
	if member.get_meta("downed", false):
		# Un derribado sigue siendo golpeable; el daño le consume el sangrado.
		_damage_downed_member(member, damage)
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
		_kill_party_member(member)
		return

	member.set_meta("alive", false)
	member.set_meta("downed", true)
	member.set_meta("critical", fall_count == PARTY_MEMBER_MAX_FALLS - 1)
	member.set_meta("dead", false)
	member.set_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH)
	member.set_meta("blocking", false)
	member.rotation.z = PI * 0.5
	member.position.y = maxf(member.position.y, 0.9)
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null and member != player:
		collider.set_deferred("disabled", true)
	status_label.text = tr("UI_ALLY_DOWNED_HOLD_INTERACT") % str(member.get_meta("display_name", member.name))
	_update_ally_health_bar(member)
	if _simulates_enemies() and _is_party_wiped():
		_end_mission_in_defeat()

## Muerte definitiva: la usan la tercera caída y el sangrado agotado.
func _kill_party_member(member: CharacterBody3D) -> void:
	if member == null or not is_instance_valid(member):
		return
	var pouncer: CharacterBody3D = (member.get_meta("pounced_by") as CharacterBody3D) if member.has_meta("pounced_by") else null
	if pouncer != null and is_instance_valid(pouncer) and enemy_system != null:
		enemy_system.interrupt_pounce(pouncer)
	if member == player:
		_start_death_camera(member.position)
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("alive", false)
	member.set_meta("dead", true)
	member.visible = false
	member.position.y = -100.0
	var collider = member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null:
		collider.set_deferred("disabled", true)
	if _simulates_enemies() and _is_party_wiped():
		_end_mission_in_defeat()

## El sangrado lleva su propia cuenta porque `health` está a 0 en el suelo.
func _update_party_bleed(delta: float) -> void:
	for member in _downed_party_members():
		_damage_downed_member(member, PARTY_MEMBER_BLEED_PER_SECOND * delta)

func _downed_party_members() -> Array[CharacterBody3D]:
	var members: Array[CharacterBody3D] = []
	if player != null and is_instance_valid(player) and player.get_meta("downed", false) and not player.get_meta("dead", false):
		members.append(player)
	for ally in allied_bots:
		if ally != null and is_instance_valid(ally) and ally.get_meta("downed", false) and not ally.get_meta("dead", false):
			members.append(ally)
	return members

func _damage_downed_member(member: CharacterBody3D, damage: float) -> void:
	var bleed := maxf(0.0, float(member.get_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH)) - maxf(0.0, damage))
	member.set_meta("bleed_health", bleed)
	_update_ally_health_bar(member)
	if bleed <= 0.0:
		_kill_party_member(member)

## Solo un jugador humano puede cerrar la misión: los bots no llegan al
## objetivo. La derrota llega cuando ningún humano sigue en pie y ninguno de los
## caídos puede ser reanimado por un aliado vivo, aunque queden bots sanos.
func _is_party_wiped() -> bool:
	var downed_human := false
	if player != null and is_instance_valid(player):
		if not player.get_meta("dead", false):
			if not player.get_meta("downed", false):
				return false
			downed_human = true
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.get_meta("network_player", false):
			continue
		if ally.get_meta("dead", false):
			continue
		if not ally.get_meta("downed", false):
			return false
		downed_human = true
	if not downed_human:
		return true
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
		var boss_down := boss_defeated
		if not boss_down and boss_enemy != null and is_instance_valid(boss_enemy):
			boss_down = (
				not boss_enemy.get_meta("alive", false)
				and (boss_enemy.get_meta("defeated_by_player", false) or boss_enemy.get_meta("fell", false))
			)
		if goal_reached and boss_down:
			victory = true
			world_label.text = tr("UI_MISSION_COMPLETED")
			status_label.text = tr("UI_MISSION_COMPLETED")
			_result_message("Misión completada")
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

func _update_gharok_objective() -> void:
	if victory or defeat or boss_defeated:
		return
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
	if boss_defeated:
		return
	if enemy_system != null:
		enemy_system.spawn_final_boss()

# Marca al jefe como derrotado de forma persistente. Así no se vuelve a invocar
# aunque su nodo se oculte, caiga al vacío o lo mate un aliado.
func _mark_boss_defeated(boss: CharacterBody3D) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if not boss.get_meta("boss", false):
		return
	boss_enemy = boss
	boss_defeated = true
	boss_spawner_active = true
	boss.set_meta("alive", false)
	boss.set_meta("defeated_by_player", true)
	boss.visible = false
	_check_mission_end()

func _get_enemy_spawn_position(index: int) -> Vector3:
	return enemy_system.get_enemy_spawn_position(index) if enemy_system != null else Vector3.ZERO

func _spawn_enemy(enemy_id: String, index: int, spawn_position: Vector3 = Vector3.INF) -> CharacterBody3D:
	return enemy_system.spawn_enemy(enemy_id, index, true, spawn_position) if enemy_system != null else null

# Comandos de la consola de desarrollo. Solo se ejecutan donde se simulan los
# enemigos (anfitrión o partida local); los clientes no pueden invocarlos.
func debug_spawn_enemy(kind: String, count: int = 1) -> int:
	if not _simulates_enemies() or player == null or enemy_system == null:
		return 0
	var normalized := kind.to_lower()
	var is_boss := normalized == "boss" or normalized == "ritual_boss"
	if not is_boss and not EnemyCatalogScript.has_definition(normalized):
		return -1
	var amount := clampi(count, 1, 20)
	var spawned := 0
	for index in range(amount):
		var enemy: CharacterBody3D = null
		if is_boss:
			enemy = enemy_system.spawn_replica(normalized)
		else:
			enemy = _spawn_enemy(normalized, enemies.size() + index)
		if enemy == null:
			break
		var angle := randf() * TAU
		var radius := randf_range(4.0, 7.0)
		if is_boss:
			radius = randf_range(6.0, 9.0)
		enemy.position = player.global_position + Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)
		enemies.append(enemy)
		spawned += 1
	return spawned

func debug_kill_all_enemies() -> int:
	if not _simulates_enemies():
		return 0
	var killed := 0
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not bool(enemy.get_meta("alive", false)):
			continue
		if enemy_system != null:
			enemy_system.interrupt_pounce(enemy)
		enemy.set_meta("alive", false)
		enemy.visible = false
		enemy.position.y = -100.0
		enemies_killed += 1
		wave_kills += 1
		killed += 1
		if boss_enemy == enemy:
			_mark_boss_defeated(enemy)
	_update_hud()
	return killed

func debug_heal_party() -> int:
	if not _simulates_enemies():
		return 0
	var healed := 0
	if player != null and is_instance_valid(player):
		_debug_heal_member(player)
		healed += 1
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally):
			continue
		_debug_heal_member(ally)
		healed += 1
	_update_hud()
	return healed

## Solo consola de desarrollo: no se muestra en el HUD para no revelar
## información que el jugador debe deducir del comportamiento enemigo.
func debug_awareness_summary() -> String:
	if enemy_system == null:
		return ""
	return enemy_system.describe_awareness()

func _debug_heal_member(member: CharacterBody3D) -> void:
	var max_health := float(member.get_meta("max_health", 100.0))
	member.set_meta("health", max_health)
	member.set_meta("downed", false)
	member.set_meta("critical", false)
	member.set_meta("dead", false)
	member.set_meta("alive", true)
	member.set_meta("fall_count", 0)
	member.visible = true
	if member == player:
		player_health = max_health
		player_mana = player_max_mana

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
	var spawn_marker := get_node_or_null("PlayerSpawn") as Marker3D
	if spawn_marker != null:
		player.position = spawn_marker.position
	else:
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
	player.set_meta("display_name", _local_player_display_name())
	player.set_meta("archetype", str(character_data.get("archetype", "físico")).to_lower())
	var player_color = Color(0.2, 0.7, 1.0)
	var player_scale = _get_character_visual_scale(character_data)
	if not character_data.is_empty():
		if character_data.has("color"):
			player_color = character_data["color"]
		if character_data.has("scale"):
			player_scale = character_data["scale"]
	player.set_meta("body_color", player_color)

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
		_send_inventory_layout_update()

func _update_player_equipment_visuals() -> void:
	if player == null or not is_instance_valid(player):
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var inventory_system = controller.get_inventory_system()
	game_visuals.update_player_equipment_visuals(player, inventory_system.equipped)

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

# Formación compacta: el pasillo de Gharok mide 8 unidades de ancho, así que
# los aliados no pueden aparecer en fila hacia un lateral.
func _get_party_spawn_offset(party_slot: int) -> Vector3:
	match party_slot:
		1:
			return Vector3(-1.5, 0.0, 0.0)
		2:
			return Vector3(1.5, 0.0, 0.0)
		3:
			return Vector3(0.0, 0.0, 1.5)
		_:
			return Vector3(0.0, 0.0, -1.5)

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
	if network_session and not _is_network_server():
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
		# Solo el anfitrión (o el modo local) llega aquí, y en ambos casos
		# `source_slot` apunta a un perfil de esta máquina: es la fuente de
		# verdad del equipo y los talentos actuales. El snapshot del lobby ya
		# trae los bonus aplicados y volver a aplicarlos los duplicaría.
		if source_slot >= 0 and source_slot < manager.MAX_SLOTS:
			var current_profile = manager.get_character(source_slot)
			if current_profile is Dictionary:
				bot_data = current_profile
		if not network_session and (source_slot < 0 or source_slot >= manager.MAX_SLOTS):
			continue
		if (not network_session and source_slot == game_state.selected_character_slot) or source_slot in spawned_character_slots:
			continue
		if spawned_character_slots.size() >= MAX_LOBBY_ALLIES:
			continue
		spawned_character_slots.append(source_slot)
		var ally = CharacterBody3D.new()
		ally.name = "LobbyBot_%d" % party_slot_index
		ally.position = player.position + _get_party_spawn_offset(party_slot_index)
		ally.set_meta("alive", true)
		ally.set_meta("ally", true)
		ally.set_meta("downed", false)
		ally.set_meta("critical", false)
		ally.set_meta("dead", false)
		ally.set_meta("fall_count", 0)
		ally.set_meta("bot_slot", source_slot)
		ally.set_meta("party_slot", party_slot_index)
		var bot_effective := TalentCatalog.effective_stats(bot_data)
		var bot_equipped := _build_bot_equipment(bot_data)
		ally.set_meta("display_name", _party_bot_display_name(bot_data, party_slot_index))
		ally.set_meta("health", float(bot_effective.get("max_health", 100.0)))
		ally.set_meta("max_health", float(bot_effective.get("max_health", 100.0)))
		ally.set_meta("damage", float(bot_effective.get("power", 10.0)) * 0.2)
		ally.set_meta("move_speed", CHARACTER_MOVE_SPEED)
		ally.set_meta("attack_cooldown", 0.0)
		ally.set_meta("blocking", false)
		var bot_archetype := str(bot_data.get("archetype", "físico")).to_lower()
		var bot_max_mana := float(bot_effective.get("max_mana", 0.0))
		var bot_max_energy := float(bot_effective.get("max_energy", 100.0))
		ally.set_meta("archetype", bot_archetype)
		ally.set_meta("resource_kind", "mana" if bot_archetype in ["mágico", "magical"] else "energy")
		ally.set_meta("max_mana", bot_max_mana)
		ally.set_meta("mana", clampf(float(bot_effective.get("mana", bot_max_mana)), 0.0, bot_max_mana))
		ally.set_meta("max_energy", bot_max_energy)
		ally.set_meta("energy", clampf(float(bot_effective.get("energy", bot_max_energy)), 0.0, bot_max_energy))
		ally.set_meta("mana_regen_delay", 0.0)
		ally.set_meta("energy_regen_delay", 0.0)
		var ranged_weapon: ItemInstance = null
		var melee_weapon: ItemInstance = null
		var equipped_shield: ItemInstance = null
		var seen_equipment: Array[ItemInstance] = []
		for bot_item in bot_equipped.values():
			var bot_weapon := bot_item as ItemInstance
			if bot_weapon == null or bot_weapon in seen_equipment:
				continue
			seen_equipment.append(bot_weapon)
			if bot_weapon.get_attack_mode() in ["bow", "arcane_focus"] and ranged_weapon == null:
				ranged_weapon = bot_weapon
			elif bot_weapon.get_item_type() == ItemDefinition.TYPE_SHIELD and equipped_shield == null:
				equipped_shield = bot_weapon
			elif bot_weapon.get_item_type() == ItemDefinition.TYPE_WEAPON and melee_weapon == null:
				melee_weapon = bot_weapon
		ally.set_meta("ranged_weapon", ranged_weapon)
		ally.set_meta("melee_weapon", melee_weapon)
		ally.set_meta("block_cost_factor", equipped_shield.get_block_cost_factor() if equipped_shield != null else NO_SHIELD_BLOCK_COST_FACTOR)
		ally.set_meta("guard_broken", false)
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
		ally.set_meta("body_color", bot_color)
		var collider = CollisionShape3D.new()
		var shape = CapsuleShape3D.new()
		shape.radius = 0.48
		shape.height = 1.6
		collider.shape = shape
		ally.add_child(collider)
		_create_facing_indicator(ally, bot_color)
		_create_ally_health_bar(ally)
		add_child(ally)
		ally.set_meta("last_safe_position", player.global_position)
		game_visuals.update_player_equipment_visuals(ally, bot_equipped)
		ally.set_meta("bot_equipped", bot_equipped)
		allied_bots.append(ally)

## Prefiere el equipo guardado del perfil (gestionado desde el lobby) y cae al
## kit de la raíz cuando el personaje aún no tiene inventario.
func _build_bot_equipment(bot_data: Dictionary) -> Dictionary:
	var saved_inventory = bot_data.get("inventory_state", {})
	if saved_inventory is Dictionary and not saved_inventory.is_empty():
		var inventory := InventorySystem.new()
		if inventory.load_save_data(saved_inventory):
			var equipped_items: Dictionary = {}
			for slot_name in InventorySystem.EQUIPMENT_SLOTS:
				var item := inventory.equipped.get(slot_name) as ItemInstance
				if item != null:
					equipped_items[slot_name] = item
			return equipped_items
	var kit_path := str(bot_data.get("starting_kit_path", ""))
	if kit_path.is_empty() or not ResourceLoader.exists(kit_path):
		return {}
	var kit := ResourceLoader.load(kit_path) as StartingKit
	if kit == null:
		return {}
	var inventory := InventorySystem.new(kit)
	var equipped_items: Dictionary = {}
	for slot_name in InventorySystem.EQUIPMENT_SLOTS:
		var item := inventory.equipped.get(slot_name) as ItemInstance
		if item != null:
			equipped_items[slot_name] = item
	return equipped_items

func _sync_network_party_players() -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if player == null:
		return
	var api := _network_api()
	if api == null:
		return
	_prune_invalid_allies()
	var local_peer_id := api.get_unique_id()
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
				# El nombre visible lo fija la instantánea de party del
				# anfitrión; aquí solo se actualiza la referencia del roster.
				remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	for peer_id in remote_players.keys():
		if int(peer_id) in active_peer_ids:
			continue
		var remote_actor := remote_players[peer_id] as CharacterBody3D
		if is_instance_valid(remote_actor):
			allied_bots.erase(remote_actor)
			remote_actor.queue_free()
		remote_players.erase(peer_id)
		remote_inventories.erase(peer_id)
		network_attack_times.erase(peer_id)
		network_push_times.erase(peer_id)
		network_parry_times.erase(peer_id)

func _prune_invalid_allies() -> void:
	for index in range(allied_bots.size() - 1, -1, -1):
		var ally := allied_bots[index]
		if ally == null or not is_instance_valid(ally):
			allied_bots.remove_at(index)

func _spawn_remote_player(peer_id: int, player_info: Dictionary, character_data: Dictionary) -> void:
	var party_slot := int(player_info.get("party_slot", 1))
	var remote_actor := CharacterBody3D.new()
	remote_actor.name = "RemotePlayer_%d" % peer_id
	remote_actor.position = player.position + _get_party_spawn_offset(party_slot)
	remote_actor.set_meta("alive", true)
	remote_actor.set_meta("ally", true)
	remote_actor.set_meta("network_player", true)
	remote_actor.set_meta("peer_id", peer_id)
	remote_actor.set_meta("player_name", str(player_info.get("name", tr("UI_PLAYER"))))
	remote_actor.set_meta("display_name", str(player_info.get("name", tr("UI_PLAYER"))))
	remote_actor.set_meta("downed", false)
	remote_actor.set_meta("critical", false)
	remote_actor.set_meta("dead", false)
	remote_actor.set_meta("fall_count", 0)
	var remote_stats: Dictionary = TalentCatalog.effective_stats(character_data)
	var remote_talent_bonuses: Dictionary = TalentCatalog.get_bonuses(character_data.get("unlocked_talents", []))
	var remote_max_health := float(remote_stats.get("max_health", 100.0))
	remote_actor.set_meta("health", remote_max_health)
	remote_actor.set_meta("max_health", remote_max_health)
	remote_actor.set_meta("resistance", float(remote_stats.get("resistance", 0.0)))
	remote_actor.set_meta("resistances", character_data.get("resistances", {}).duplicate(true))
	remote_actor.set_meta("attack_power", float(remote_stats.get("power", 10.0)) * 0.2)
	remote_actor.set_meta("talent_bonuses", remote_talent_bonuses)
	remote_actor.set_meta("attack_cooldown", 0.0)
	remote_actor.set_meta("blocking", false)
	remote_actor.set_meta("parry_timer", 0.0)
	remote_actor.set_meta("guard_broken", false)
	remote_actor.set_meta("temporary_power_bonus", 0.0)
	remote_actor.set_meta("temporary_speed_bonus", 0.0)
	remote_actor.set_meta("temporary_buff_time", 0.0)
	var remote_archetype := str(character_data.get("archetype", "físico")).to_lower()
	remote_actor.set_meta("archetype", remote_archetype)
	var remote_max_mana := float(remote_stats.get("max_mana", 0.0))
	var remote_max_energy := float(remote_stats.get("max_energy", 100.0))
	remote_actor.set_meta("resource_kind", "mana" if remote_archetype in ["mágico", "magical"] else "energy")
	remote_actor.set_meta("max_mana", remote_max_mana)
	remote_actor.set_meta("mana", clampf(float(character_data.get("mana", remote_max_mana)), 0.0, remote_max_mana))
	remote_actor.set_meta("max_energy", remote_max_energy)
	remote_actor.set_meta("energy", clampf(float(character_data.get("energy", remote_max_energy)), 0.0, remote_max_energy))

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
	remote_actor.set_meta("body_color", player_color)

	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.6
	collider.shape = shape
	remote_actor.add_child(collider)
	_create_facing_indicator(remote_actor, player_color)
	_create_ally_health_bar(remote_actor)
	add_child(remote_actor)
	remote_actor.set_meta("last_safe_position", player.global_position)
	remote_players[peer_id] = remote_actor
	allied_bots.append(remote_actor)
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_network_server() and room_manager != null:
		var saved_inventory: InventorySystem = room_manager.get_authoritative_inventory(peer_id)
		if saved_inventory != null:
			remote_inventories[peer_id] = saved_inventory
	_update_remote_actor_equipment(remote_actor)

# --- Estado autoritativo de la party (anfitrión -> clientes) -----------------
#
# El anfitrión simula el combate, así que es la única autoridad sobre la salud y
# el estado (derribado/crítico/muerto) de todos los miembros: su jugador, sus
# bots y los avatares de los clientes. Cada entrada incluye identidad, salud,
# posición, recursos, defensa y buffs; uid es "peer:<id>" o "bot:<party_slot>".
# flags es un bitmask:
# 1 = derribado, 2 = crítico, 4 = muerto, 8 = inmovilizado por pounce.

func _party_member_uid(member: CharacterBody3D) -> String:
	if member == null or not is_instance_valid(member):
		return ""
	if member == player:
		var api := _network_api()
		var local_id := api.get_unique_id() if api != null else 1
		return "peer:%d" % local_id
	if member.get_meta("network_player", false):
		return "peer:%d" % int(member.get_meta("peer_id", -1))
	var party_slot := int(member.get_meta("party_slot", -1))
	if party_slot < 0:
		return ""
	return "bot:%d" % party_slot

func _party_state_flags(member: CharacterBody3D) -> int:
	var flags := 0
	if member.get_meta("downed", false):
		flags |= 1
	if member.get_meta("critical", false):
		flags |= 2
	if member.get_meta("dead", false):
		flags |= 4
	if member.get_meta("pounced", false):
		flags |= 8
	return flags

func _local_player_display_name() -> String:
	var room_manager = get_node_or_null("/root/RoomManager")
	if room_manager != null:
		# El nombre del roster es el que ven los demás peers: usarlo también en
		# local evita que la etiqueta cambie según quién pregunte.
		var api := _network_api()
		var local_id := api.get_unique_id() if api != null else 1
		for player_info in room_manager.room_players:
			if int(player_info.get("peer_id", -1)) != local_id:
				continue
			var roster_name := str(player_info.get("name", "")).strip_edges()
			if not roster_name.is_empty():
				return roster_name
		if room_manager.has_method("get_local_player_name"):
			var room_name := str(room_manager.call("get_local_player_name")).strip_edges()
			if not room_name.is_empty():
				return room_name
	var character_data := _get_selected_character_data()
	var character_name := str(character_data.get("name", "")).strip_edges()
	if not character_name.is_empty():
		return character_name
	return tr("UI_PLAYER")

func _party_bot_display_name(bot_data: Dictionary, party_slot: int) -> String:
	var bot_name := str(bot_data.get("name", "")).strip_edges()
	if not bot_name.is_empty():
		return bot_name
	return tr("UI_BOT_OPTION") % party_slot

func _party_state_entry(member: CharacterBody3D) -> Array:
	var uid := _party_member_uid(member)
	if uid.is_empty():
		return []
	var is_local_player := member == player
	var member_position := member.global_position
	var max_health := player_max_health if is_local_player else float(member.get_meta("max_health", 100.0))
	var health := player_health if is_local_player else float(member.get_meta("health", max_health))
	var max_mana := player_max_mana if is_local_player else float(member.get_meta("max_mana", 0.0))
	var mana := player_mana if is_local_player else float(member.get_meta("mana", max_mana))
	var max_energy := player_max_energy if is_local_player else float(member.get_meta("max_energy", 100.0))
	var energy := player_energy if is_local_player else float(member.get_meta("energy", max_energy))
	var body_color: Color = member.get_meta("body_color", Color(0.2, 0.7, 1.0))
	return [
		uid,
		str(member.get_meta("display_name", "")),
		max_health,
		health,
		int(member.get_meta("fall_count", 0)),
		_party_state_flags(member),
		member_position.x,
		member_position.y,
		member_position.z,
		member.rotation.y,
		body_color,
		max_mana,
		mana,
		max_energy,
		energy,
		bool(member.get_meta("guard_broken", player_guard_broken if is_local_player else false)),
		bool(member.get_meta("blocking", player_blocking if is_local_player else false)),
		float(member.get_meta("parry_timer", player_parry_timer if is_local_player else 0.0)),
		float(member.get_meta("temporary_power_bonus", temporary_power_bonus if is_local_player else 0.0)),
		float(member.get_meta("temporary_speed_bonus", temporary_speed_bonus if is_local_player else 0.0)),
		float(member.get_meta("temporary_buff_time", temporary_buff_time if is_local_player else 0.0)),
	]

func _send_party_state() -> void:
	var entries: Array = []
	if player != null and player.is_inside_tree():
		entries.append(_party_state_entry(player))
	for ally in allied_bots:
		if ally == null or not is_instance_valid(ally) or not ally.is_inside_tree():
			continue
		var entry := _party_state_entry(ally)
		if entry.is_empty():
			continue
		entries.append(entry)
	var chunks := _split_snapshot_entries(entries)
	network_party_batch += 1
	var chunk_count := chunks.size()
	for chunk_index in range(chunk_count):
		_sync_party_state.rpc(network_party_batch, chunk_index, chunk_count, chunks[chunk_index])

@rpc("authority", "call_remote", "unreliable")
func _sync_party_state(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	_receive_party_chunk(batch_id, chunk_index, chunk_count, entries)

func _receive_party_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	if batch_id < network_party_batch_received:
		# Mismo criterio que en los enemigos: un lote muy anterior solo se
		# acepta si el contador del anfitrión se reinició por cambio de escena.
		if (network_party_batch_received - batch_id) < SNAPSHOT_BATCH_RESET_THRESHOLD:
			return
	if batch_id != network_party_batch_received:
		network_party_batch_received = batch_id
		network_party_chunks.clear()
		network_party_seen.clear()
	network_party_chunks[chunk_index] = true
	for entry in entries:
		_apply_party_state_entry(entry)
	if network_party_chunks.size() < chunk_count:
		# Lote incompleto: se aplica lo recibido, pero no se elimina ninguna
		# réplica (podría venir en el trozo perdido).
		return
	_prune_missing_party_replicas()
	network_party_chunks.clear()
	network_party_seen.clear()

func _apply_party_state_entry(entry: Variant) -> void:
	if typeof(entry) != TYPE_ARRAY:
		return
	var values := entry as Array
	if values.size() < 10:
		return
	var uid := str(values[0])
	if uid.is_empty():
		return
	var api := _network_api()
	if api == null:
		return
	var display_name := str(values[1])
	var max_health := float(values[2])
	var health := float(values[3])
	var fall_count := int(values[4])
	var flags := int(values[5])
	var target_position := Vector3(float(values[6]), float(values[7]), float(values[8]))
	var yaw := float(values[9])
	var body_color := Color(0.2, 0.7, 1.0)
	if values.size() > 10 and typeof(values[10]) == TYPE_COLOR:
		body_color = values[10]
	var max_mana := float(values[11]) if values.size() > 11 else 0.0
	var mana := float(values[12]) if values.size() > 12 else max_mana
	var max_energy := float(values[13]) if values.size() > 13 else 100.0
	var energy := float(values[14]) if values.size() > 14 else max_energy
	var guard_broken := bool(values[15]) if values.size() > 15 else false
	var blocking := bool(values[16]) if values.size() > 16 else false
	var parry_timer := float(values[17]) if values.size() > 17 else 0.0
	var power_bonus := float(values[18]) if values.size() > 18 else 0.0
	var speed_bonus := float(values[19]) if values.size() > 19 else 0.0
	var buff_time := float(values[20]) if values.size() > 20 else 0.0

	var is_local_player := uid == "peer:%d" % api.get_unique_id()
	var actor: CharacterBody3D
	if is_local_player:
		actor = player
	elif uid.begins_with("bot:"):
		actor = _ensure_bot_replica(int(uid.substr(4)), display_name, body_color)
	else:
		actor = remote_players.get(int(uid.substr(5))) as CharacterBody3D
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	actor.set_meta("max_mana", max_mana)
	actor.set_meta("mana", clampf(mana, 0.0, max_mana))
	actor.set_meta("max_energy", max_energy)
	actor.set_meta("energy", clampf(energy, 0.0, max_energy))
	actor.set_meta("guard_broken", guard_broken)
	actor.set_meta("blocking", blocking and not guard_broken)
	actor.set_meta("parry_timer", maxf(0.0, parry_timer))
	actor.set_meta("temporary_power_bonus", power_bonus)
	actor.set_meta("temporary_speed_bonus", speed_bonus)
	actor.set_meta("temporary_buff_time", maxf(0.0, buff_time))
	if is_local_player:
		player_max_mana = max_mana
		player_mana = clampf(mana, 0.0, max_mana)
		player_max_energy = max_energy
		player_energy = clampf(energy, 0.0, max_energy)
		player_guard_broken = guard_broken
		player_blocking = blocking and not guard_broken
		player_parry_timer = maxf(0.0, parry_timer)
		temporary_power_bonus = power_bonus
		temporary_speed_bonus = speed_bonus
		temporary_buff_time = maxf(0.0, buff_time)
	network_party_seen[uid] = true
	if not display_name.is_empty():
		actor.set_meta("display_name", display_name)
	_apply_party_member_state(actor, health, max_health, fall_count, flags)
	# La posición del jugador propio la manda este cliente y la de los demás
	# jugadores llega por _broadcast_player_transform. Solo los bots necesitan
	# que el anfitrión les dicte dónde están.
	if is_local_player or actor.get_meta("network_player", false):
		return
	var is_new_replica: bool = not bool(actor.get_meta("replica_placed", false))
	if is_new_replica or actor.get_meta("dead", false):
		actor.global_position = target_position
		actor.set_meta("replica_placed", true)
	else:
		actor.global_position = actor.global_position.lerp(target_position, 0.35)
	actor.rotation.y = yaw

func _ensure_bot_replica(bot_slot: int, display_name: String, body_color: Color) -> CharacterBody3D:
	var existing := bot_replicas.get(bot_slot) as CharacterBody3D
	if existing != null and is_instance_valid(existing) and existing.is_inside_tree():
		return existing
	var replica := CharacterBody3D.new()
	replica.name = "NetworkBot_%d" % bot_slot
	var spawn_origin := player.global_position if player != null else Vector3.ZERO
	replica.position = spawn_origin + _get_party_spawn_offset(bot_slot)
	replica.set_meta("alive", true)
	replica.set_meta("ally", true)
	replica.set_meta("bot_replica", true)
	replica.set_meta("party_slot", bot_slot)
	replica.set_meta("bot_slot", -1)
	replica.set_meta("display_name", display_name)
	replica.set_meta("downed", false)
	replica.set_meta("critical", false)
	replica.set_meta("dead", false)
	replica.set_meta("fall_count", 0)
	replica.set_meta("health", 100.0)
	replica.set_meta("max_health", 100.0)
	replica.set_meta("body_color", body_color)

	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.48
	capsule.height = 1.6
	body_mesh.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = body_color
	body_mesh.material_override = material
	replica.add_child(body_mesh)

	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 1.6
	collider.shape = shape
	replica.add_child(collider)
	_create_facing_indicator(replica, body_color)
	_create_ally_health_bar(replica)
	add_child(replica)
	replica.set_meta("last_safe_position", replica.global_position)
	bot_replicas[bot_slot] = replica
	allied_bots.append(replica)
	return replica

# Aplica un estado recibido del anfitrión sin ejecutar la lógica de autoridad
# (contador de caídas, misión fallida, etc.), que solo corre en el anfitrión.
func _apply_party_member_state(member: CharacterBody3D, health: float, max_health: float, fall_count: int, flags: int) -> void:
	if member == null or not is_instance_valid(member):
		return
	var downed := (flags & 1) != 0
	var critical := (flags & 2) != 0
	var dead := (flags & 4) != 0
	var pounced := (flags & 8) != 0
	var alive := not downed and not dead
	var applied_max := max_health if max_health > 0.0 else float(member.get_meta("max_health", 100.0))
	var applied_health := clampf(health, 0.0, maxf(1.0, applied_max))
	member.set_meta("max_health", applied_max)
	member.set_meta("health", applied_health)
	member.set_meta("fall_count", fall_count)
	member.set_meta("downed", downed)
	member.set_meta("critical", critical)
	member.set_meta("dead", dead)
	member.set_meta("alive", alive)
	member.set_meta("pounced", pounced)
	if pounced:
		member.velocity = Vector3.ZERO
	# shortcut: el sangrado no viaja en la instantánea; en clientes la barra del
	# derribado se queda llena hasta que llega el flag dead.
	if downed:
		member.set_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH)
	var is_local_player := member == player
	if is_local_player:
		player_max_health = applied_max
		player_health = applied_health
		if pounced:
			player_blocking = false
		if not alive:
			player_blocking = false
			_reset_bandage_progress()
	var collider := member.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var body_mesh := member.get_node_or_null("BodyMesh") as MeshInstance3D
	if dead:
		# Al jugador propio no se le teletransporta al vacío ni se le quita el
		# colisionador: la cámara sigue en la escena y la derrota la decide el
		# anfitrión.
		if is_local_player:
			member.velocity = Vector3.ZERO
			if body_mesh != null:
				body_mesh.visible = false
			if not death_cam_active:
				_start_death_camera(member.position)
		else:
			member.visible = false
			member.position.y = -100.0
		if collider != null and not is_local_player:
			collider.set_deferred("disabled", true)
	elif downed:
		member.rotation.z = PI * 0.5
		member.position.y = maxf(member.position.y, 0.9)
		member.visible = true
		if body_mesh != null:
			body_mesh.visible = true
		if collider != null and not is_local_player:
			collider.set_deferred("disabled", true)
	else:
		member.rotation.z = 0.0
		member.visible = true
		if body_mesh != null:
			body_mesh.visible = true
		if collider != null:
			collider.set_deferred("disabled", false)
	_update_ally_health_bar(member)

func _prune_missing_party_replicas() -> void:
	for bot_slot in bot_replicas.keys():
		if network_party_seen.has("bot:%d" % int(bot_slot)):
			continue
		var replica := bot_replicas[bot_slot] as CharacterBody3D
		if replica != null and is_instance_valid(replica):
			allied_bots.erase(replica)
			replica.queue_free()
		bot_replicas.erase(bot_slot)

func _find_party_member_by_uid(uid: String) -> CharacterBody3D:
	if uid.is_empty():
		return null
	if uid.begins_with("bot:"):
		var bot_slot := int(uid.substr(4))
		for ally in allied_bots:
			if ally == null or not is_instance_valid(ally):
				continue
			if ally == player or ally.get_meta("network_player", false):
				continue
			if int(ally.get_meta("party_slot", -1)) == bot_slot:
				return ally
		return null
	if uid.begins_with("peer:"):
		var peer_id := int(uid.substr(5))
		var api := _network_api()
		if api != null and peer_id == api.get_unique_id():
			return player
		return remote_players.get(peer_id) as CharacterBody3D
	return null

func _apply_party_member_heal(member: CharacterBody3D, amount: float) -> void:
	if member == null or not is_instance_valid(member) or amount <= 0.0:
		return
	if member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	if member == player:
		player_health = minf(player_max_health, player_health + amount)
		member.set_meta("health", player_health)
	else:
		member.set_meta("health", minf(
			float(member.get_meta("max_health", 100.0)),
			float(member.get_meta("health", 0.0)) + amount
		))
	_update_ally_health_bar(member)

# La curación y la reanimación son autoritativas del anfitrión: en un cliente
# se envían como petición y el resultado llega por _sync_party_state.
func _heal_party_member(member: CharacterBody3D, amount: float) -> void:
	if member == null or not is_instance_valid(member) or amount <= 0.0:
		return
	if _is_network_game() and not _is_network_server():
		push_warning("Clients must request healing through a validated consumable action.")
		return
	_apply_party_member_heal(member, amount)

@rpc("any_peer", "call_remote", "reliable")
func _request_bandage_use(target_uid: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var peer_id := api.get_remote_sender_id()
	var sender := remote_players.get(peer_id) as CharacterBody3D
	var system := remote_inventories.get(peer_id) as InventorySystem
	var target := _find_party_member_by_uid(target_uid)
	if sender == null or system == null or target == null:
		return
	if not sender.get_meta("alive", false) or sender.get_meta("downed", false) or sender.get_meta("dead", false):
		return
	if not target.get_meta("alive", false) or target.get_meta("downed", false) or target.get_meta("dead", false):
		return
	if sender.global_position.distance_to(target.global_position) > ALLY_INTERACTION_RANGE:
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
	_send_party_state()

@rpc("any_peer", "call_remote", "reliable")
func _request_party_revive(uid: String) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var member := _find_party_member_by_uid(uid)
	if member == null or not member.get_meta("downed", false) or member.get_meta("dead", false):
		return
	var sender_actor := remote_players.get(api.get_remote_sender_id()) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor):
		return
	if not sender_actor.get_meta("alive", false):
		return
	if sender_actor.global_position.distance_to(member.global_position) > ALLY_INTERACTION_RANGE * 2.0:
		return
	_revive_party_member(member)

# El cliente recoloca su cuerpo al caer al vacío, pero es el anfitrión quien
# decide si eso lo derriba: su réplica del avatar puede no haber visto la caída.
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
	_down_party_member(actor)

func _update_network_player_sync(delta: float) -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	if not _is_network_game():
		return
	var api := _network_api()
	if api == null:
		return
	if player == null or not player.is_inside_tree():
		return
	network_player_sync_timer -= delta
	if network_player_sync_timer > 0.0:
		return
	network_player_sync_timer = 0.1
	_sync_network_party_players()
	if api.is_server():
		_send_enemy_snapshot()
		_send_party_state()
		network_session_state_timer += 0.1
		if network_session_state_timer >= 1.0:
			# Reenvío periódico: el cliente puede no haber cargado la escena aún.
			network_session_state_timer = 0.0
			last_session_state = {}
		_send_session_state()
	var local_peer_id := api.get_unique_id()
	if room_manager.is_host:
		_broadcast_player_transform.rpc(local_peer_id, player.global_position, player.rotation.y, player_blocking, player_parry_timer > 0.0)
	else:
		_submit_player_transform.rpc_id(1, local_peer_id, player.global_position, player.rotation.y, player_blocking)

func _update_network_inventory_sync(delta: float) -> void:
	if not _is_network_game() or _is_network_server() or network_inventory_ready:
		return
	network_inventory_retry_timer -= delta
	if network_inventory_retry_timer > 0.0:
		return
	network_inventory_retry_timer = 1.5
	var system := _local_inventory_system()
	if system != null:
		_send_inventory_snapshot_request(system.to_save_data(), true)

func _send_inventory_layout_update() -> void:
	if not _is_network_game() or _is_network_server() or not network_inventory_ready:
		return
	var system := _local_inventory_system()
	if system != null:
		_send_inventory_snapshot_request(system.to_save_data(), false)

func _send_inventory_snapshot_request(save_data: Dictionary, initial: bool) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	var bytes := var_to_bytes(save_data)
	var chunk_count := int(ceil(float(bytes.size()) / NETWORK_INVENTORY_CHUNK_BYTES))
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		push_error("Inventory snapshot exceeds the supported network transfer size.")
		return
	network_inventory_transfer_id += 1
	for index in range(chunk_count):
		var start := index * NETWORK_INVENTORY_CHUNK_BYTES
		var end := mini(start + NETWORK_INVENTORY_CHUNK_BYTES, bytes.size())
		_request_inventory_snapshot.rpc_id(
			1,
			network_inventory_transfer_id,
			index,
			chunk_count,
			initial,
			bytes.slice(start, end)
		)

@rpc("any_peer", "call_remote", "reliable")
func _request_inventory_snapshot(transfer_id: int, chunk_index: int, chunk_count: int, initial: bool, chunk: PackedByteArray) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1 or not remote_players.has(sender_id):
		return
	if (
		transfer_id < 0
		or chunk_count <= 0
		or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS
		or chunk_index < 0
		or chunk_index >= chunk_count
		or chunk.size() > NETWORK_INVENTORY_CHUNK_BYTES
	):
		_reject_inventory_snapshot(sender_id, "invalid inventory snapshot chunk")
		return
	var key := "peer:%d" % sender_id
	var decoded: Variant = _accumulate_inventory_chunk(key, transfer_id, chunk_index, chunk_count, initial, chunk)
	if decoded == null:
		return
	if not decoded is Dictionary:
		_reject_inventory_snapshot(sender_id, "snapshot payload must be a dictionary")
		return
	_accept_remote_inventory_snapshot(sender_id, decoded as Dictionary, initial)

func _accept_remote_inventory_snapshot(peer_id: int, save_data: Dictionary, initial: bool) -> void:
	var candidate := InventorySystem.new()
	var errors := candidate.validate_network_save_data(save_data)
	if not errors.is_empty():
		_reject_inventory_snapshot(peer_id, errors[0])
		return
	if not candidate.load_save_data(save_data):
		_reject_inventory_snapshot(peer_id, "snapshot could not be loaded")
		return
	var existing := remote_inventories.get(peer_id) as InventorySystem
	var room_manager = get_node_or_null("/root/RoomManager")
	if existing == null and room_manager != null:
		existing = room_manager.get_authoritative_inventory(peer_id)
	if initial:
		if existing != null and not existing.has_same_items_and_state_as(candidate):
			_reject_inventory_snapshot(peer_id, "session inventory is already established")
			return
	elif existing == null:
		_reject_inventory_snapshot(peer_id, "initial inventory snapshot has not been accepted")
		return
	elif not existing.has_same_items_and_state_as(candidate):
		_reject_inventory_snapshot(peer_id, "inventory update changed item state outside an authorized action")
		return
	if room_manager == null or not room_manager.set_authoritative_inventory(peer_id, candidate):
		_reject_inventory_snapshot(peer_id, "host could not store session inventory")
		return
	remote_inventories[peer_id] = candidate
	var actor := remote_players.get(peer_id) as CharacterBody3D
	if actor != null and is_instance_valid(actor):
		_update_remote_actor_equipment(actor)
	_send_inventory_sync_ack(peer_id, true, "")
	_send_authoritative_inventory(peer_id)

func _reject_inventory_snapshot(peer_id: int, reason: String) -> void:
	var safe_reason := reason.left(240)
	push_warning("Rejected inventory snapshot from peer %d: %s" % [peer_id, safe_reason])
	_send_inventory_sync_ack(peer_id, false, safe_reason)
	if remote_inventories.has(peer_id):
		_send_authoritative_inventory(peer_id)

func _send_inventory_sync_ack(peer_id: int, accepted: bool, reason: String) -> void:
	_inventory_sync_ack.rpc_id(peer_id, accepted, reason)

@rpc("authority", "call_remote", "reliable")
func _inventory_sync_ack(accepted: bool, reason: String) -> void:
	var api := _network_api()
	if api == null or api.is_server():
		return
	if accepted:
		return
	elif status_label != null:
		status_label.text = tr("UI_INVENTORY_SYNC_REJECTED") % reason

func _send_authoritative_inventory(peer_id: int) -> void:
	var system := remote_inventories.get(peer_id) as InventorySystem
	if system == null:
		return
	var bytes := var_to_bytes(system.to_save_data())
	var chunk_count := int(ceil(float(bytes.size()) / NETWORK_INVENTORY_CHUNK_BYTES))
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		push_error("Authoritative inventory exceeds the supported network transfer size.")
		return
	network_authoritative_inventory_transfer_id += 1
	var transfer_id := network_authoritative_inventory_transfer_id
	for index in range(chunk_count):
		var start := index * NETWORK_INVENTORY_CHUNK_BYTES
		var end := mini(start + NETWORK_INVENTORY_CHUNK_BYTES, bytes.size())
		_receive_inventory_snapshot.rpc_id(
			peer_id,
			transfer_id,
			index,
			chunk_count,
			bytes.slice(start, end)
		)

@rpc("authority", "call_remote", "reliable")
func _receive_inventory_snapshot(transfer_id: int, chunk_index: int, chunk_count: int, chunk: PackedByteArray) -> void:
	var api := _network_api()
	if api == null or api.is_server() or not _is_network_game():
		return
	var key := "server"
	var decoded: Variant = _accumulate_inventory_chunk(key, transfer_id, chunk_index, chunk_count, false, chunk)
	if decoded == null:
		return
	if not decoded is Dictionary:
		push_error("Host sent a non-dictionary inventory snapshot.")
		return
	var system := InventorySystem.new()
	var save_data := decoded as Dictionary
	var errors := system.validate_network_save_data(save_data)
	if not errors.is_empty() or not system.load_save_data(save_data):
		push_error("Host sent an invalid inventory snapshot: %s" % "; ".join(errors))
		return
	applying_network_inventory_state = true
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		applying_network_inventory_state = false
		push_error("Cannot apply host inventory: InventoryController is unavailable.")
		return
	if controller.active_character_slot < 0 and not controller.activate_selected_character():
		applying_network_inventory_state = false
		push_error("Cannot apply host inventory: no local character profile is active.")
		return
	controller.inventory_system = system
	controller.notify_inventory_changed()
	applying_network_inventory_state = false
	network_inventory_ready = true
	network_inventory_retry_timer = 1.5

func _accumulate_inventory_chunk(
	key: String,
	transfer_id: int,
	chunk_index: int,
	chunk_count: int,
	initial: bool,
	chunk: PackedByteArray
) -> Variant:
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		network_inventory_receive_states.erase(key)
		return null
	if chunk_index < 0 or chunk_index >= chunk_count or chunk.size() > NETWORK_INVENTORY_CHUNK_BYTES:
		network_inventory_receive_states.erase(key)
		return null
	var state := network_inventory_receive_states.get(key, {}) as Dictionary
	if state.is_empty() or int(state.get("transfer_id", -1)) != transfer_id:
		state = {
			"transfer_id": transfer_id,
			"chunk_count": chunk_count,
			"initial": initial,
			"chunks": {},
		}
		network_inventory_receive_states[key] = state
	if int(state.get("chunk_count", -1)) != chunk_count or bool(state.get("initial", false)) != initial:
		network_inventory_receive_states.erase(key)
		return null
	var received := state.get("chunks", {}) as Dictionary
	received[chunk_index] = chunk
	if received.size() < chunk_count:
		return null
	var bytes := PackedByteArray()
	for index in range(chunk_count):
		if not received.has(index):
			return null
		bytes.append_array(received[index] as PackedByteArray)
	network_inventory_receive_states.erase(key)
	if bytes.size() > NETWORK_INVENTORY_CHUNK_BYTES * NETWORK_INVENTORY_MAX_CHUNKS:
		return null
	return bytes_to_var(bytes)

func _send_enemy_snapshot() -> void:
	var entries: Array = []
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		var enemy_id := _ensure_network_enemy_id(enemy)
		var enemy_position := enemy.global_position
		# Formato compacto: un array por enemigo en vez de un diccionario con
		# claves de texto, que ocupaba el doble de espacio en el paquete.
		entries.append([
			enemy_id,
			_network_enemy_kind(enemy),
			enemy_position.x,
			enemy_position.y,
			enemy_position.z,
			float(enemy.get_meta("health", 0.0)),
			float(enemy.get_meta("max_health", 0.0)),
			bool(enemy.get_meta("alive", false)),
			str(enemy.get_meta("pounce_state", "")),
		])
	var chunks := _split_snapshot_entries(entries)
	network_snapshot_batch += 1
	var chunk_count := chunks.size()
	for chunk_index in range(chunk_count):
		_sync_enemy_snapshot.rpc(network_snapshot_batch, chunk_index, chunk_count, chunks[chunk_index])

# Divide la instantánea en trozos que quepan por debajo del MTU de ENet.
func _split_snapshot_entries(entries: Array) -> Array:
	var chunks: Array = []
	var current: Array = []
	var current_size: int = 0
	for entry in entries:
		var entry_size := var_to_bytes(entry).size() + 8
		if not current.is_empty() and current_size + entry_size > NETWORK_SNAPSHOT_CHUNK_BYTES:
			chunks.append(current)
			current = []
			current_size = 0
		current.append(entry)
		current_size += entry_size
	if not current.is_empty():
		chunks.append(current)
	if chunks.is_empty():
		# Un lote vacío también viaja: es lo que elimina las réplicas que ya
		# no existen en el anfitrión.
		chunks.append([])
	return chunks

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
	return str(enemy.get_meta("type", "goblin_melee"))

@rpc("authority", "call_remote", "unreliable")
func _sync_enemy_snapshot(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	_receive_snapshot_chunk(batch_id, chunk_index, chunk_count, entries)

func _receive_snapshot_chunk(batch_id: int, chunk_index: int, chunk_count: int, entries: Array) -> void:
	if batch_id < network_snapshot_batch_received:
		# Un lote antiguo solo es aceptable si el contador del anfitrión se ha
		# reiniciado por un cambio de escena: en ese caso lo tratamos como
		# lote nuevo en vez de congelar la sincronización.
		if (network_snapshot_batch_received - batch_id) < SNAPSHOT_BATCH_RESET_THRESHOLD:
			return
	if batch_id != network_snapshot_batch_received:
		network_snapshot_batch_received = batch_id
		network_snapshot_chunks.clear()
		network_snapshot_seen.clear()
	network_snapshot_chunks[chunk_index] = true
	for entry in entries:
		_apply_snapshot_entry(entry)
	if network_snapshot_chunks.size() < chunk_count:
		# Lote incompleto (se perdió un trozo): se actualizan los enemigos
		# recibidos pero no se elimina ninguna réplica.
		return
	_prune_missing_enemies()
	network_snapshot_chunks.clear()
	network_snapshot_seen.clear()

func _apply_snapshot_entry(entry: Variant) -> void:
	if typeof(entry) != TYPE_ARRAY:
		return
	var values := entry as Array
	if values.size() < 8:
		return
	var enemy_id := int(values[0])
	if enemy_id < 0:
		return
	network_snapshot_seen[enemy_id] = true
	var is_new := false
	var enemy := network_enemies.get(enemy_id) as CharacterBody3D
	if enemy == null or not is_instance_valid(enemy):
		enemy = _spawn_enemy_replica(str(values[1]))
		if enemy == null:
			return
		is_new = true
		enemy.set_meta("network_enemy_id", enemy_id)
		enemy.set_meta("network_replica", true)
		enemy.name = "NetworkEnemy_%d" % enemy_id
		network_enemies[enemy_id] = enemy
		enemies.append(enemy)
		if enemy.get_meta("boss", false):
			boss_enemy = enemy
	if not enemy.is_inside_tree():
		return
	var alive := bool(values[7])
	var target_position := Vector3(float(values[2]), float(values[3]), float(values[4]))
	if alive and not is_new:
		enemy.global_position = enemy.global_position.lerp(target_position, 0.35)
	else:
		# Primera aparición o muerte: posición exacta, sin interpolar.
		enemy.global_position = target_position
	enemy.set_meta("health", float(values[5]))
	var reported_max_health := float(values[6])
	if reported_max_health > 0.0:
		enemy.set_meta("max_health", reported_max_health)
	enemy.set_meta("alive", alive)
	enemy.visible = alive
	var pounce_state := str(values[8]) if values.size() > 8 else ""
	enemy_system.apply_pounce_snapshot(enemy, pounce_state)
	if not alive and boss_enemy == enemy:
		boss_defeated = true

func _prune_missing_enemies() -> void:
	for enemy_id in network_enemies.keys():
		if network_snapshot_seen.has(enemy_id):
			continue
		var stale := network_enemies[enemy_id] as CharacterBody3D
		if stale != null and is_instance_valid(stale):
			enemies.erase(stale)
			if boss_enemy == stale:
				boss_defeated = true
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
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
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

## Valida al remitente de una petición de ataque y marca su cadencia. Devuelve
## null si no puede atacar ahora.
func _validated_attack_sender() -> CharacterBody3D:
	var api := _network_api()
	if api == null or not api.is_server():
		return null
	var sender_id := api.get_remote_sender_id()
	if sender_id <= 1:
		return null
	var sender_actor := remote_players.get(sender_id) as CharacterBody3D
	if sender_actor == null or not is_instance_valid(sender_actor) or not sender_actor.is_inside_tree():
		return null
	if not remote_inventories.has(sender_id):
		return null
	if not bool(sender_actor.get_meta("alive", false)) or bool(sender_actor.get_meta("downed", false)) or bool(sender_actor.get_meta("dead", false)) or bool(sender_actor.get_meta("pounced", false)):
		return null
	var now := Time.get_ticks_msec()
	if (
		network_attack_times.has(sender_id)
		and now - int(network_attack_times[sender_id]) < NETWORK_MIN_ATTACK_INTERVAL_MSEC
	):
		return null
	network_attack_times[sender_id] = now
	return sender_actor

func _sanitize_aim_direction(direction: Vector3, source: CharacterBody3D) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = -source.global_transform.basis.z
		flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()

@rpc("any_peer", "call_remote", "reliable")
func _request_player_push(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := _validated_attack_sender()
	if sender_actor == null:
		return
	var system := remote_inventories.get(int(sender_actor.get_meta("peer_id", -1))) as InventorySystem
	if system == null or weapon_slot not in ["weapon_1", "weapon_2"]:
		return
	var weapon := _get_inventory_weapon(system, weapon_slot)
	var shield: ItemInstance
	for entry in system.equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() == ItemDefinition.TYPE_SHIELD:
			shield = item
			break
	var settings := _push_settings(weapon, shield)
	var api := _network_api()
	var sender_id := api.get_remote_sender_id() if api != null else -1
	var now := Time.get_ticks_msec()
	if (
		network_push_times.has(sender_id)
		and now - int(network_push_times[sender_id]) < int(float(settings["cooldown"]) * 1000.0)
	):
		return
	network_push_times[sender_id] = now
	_execute_player_push(sender_actor, _sanitize_aim_direction(aim_direction, sender_actor), settings)

## Petición de golpe melee de un cliente. El anfitrión resuelve el cono con su
## propia simulación y deriva alcance, daño y coste desde el inventario.
@rpc("any_peer", "call_remote", "reliable")
func _request_melee_swing(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := _validated_attack_sender()
	if sender_actor == null:
		return
	_resolve_remote_player_attack(sender_actor, aim_direction, weapon_slot, false)

## Petición de disparo de un cliente. Es fuego libre: el anfitrión simula el
## proyectil real y deriva sus propiedades desde el inventario.
@rpc("any_peer", "call_remote", "reliable")
func _request_ranged_shot(aim_direction: Vector3, weapon_slot: String) -> void:
	var sender_actor := _validated_attack_sender()
	if sender_actor == null:
		return
	_resolve_remote_player_attack(sender_actor, aim_direction, weapon_slot, true)

func _resolve_remote_player_attack(sender: CharacterBody3D, aim_direction: Vector3, weapon_slot: String, expect_ranged: bool) -> void:
	if sender == null or not is_instance_valid(sender) or weapon_slot not in ["weapon_1", "weapon_2"]:
		return
	var peer_id := int(sender.get_meta("peer_id", -1))
	var system := remote_inventories.get(peer_id) as InventorySystem
	if system == null:
		return
	var weapon := _get_inventory_weapon(system, weapon_slot)
	if weapon == null or weapon.is_broken() or weapon.get_item_type() not in [
		ItemDefinition.TYPE_WEAPON,
		ItemDefinition.TYPE_FOCUS,
		ItemDefinition.TYPE_SHIELD,
	]:
		return
	if float(sender.get_meta("attack_cooldown", 0.0)) > 0.0:
		return
	var archetype := str(sender.get_meta("archetype", "físico")).to_lower()
	var is_mage := archetype in ["mágico", "magical"]
	var is_bow := weapon.get_attack_mode() == "bow"
	var is_magic_ranged := weapon.get_attack_mode() == "arcane_focus" and is_mage
	var is_ranged := is_bow or is_magic_ranged
	if is_ranged != expect_ranged or (is_bow and archetype not in ["físico", "physical"]):
		return
	if is_bow and weapon.ammo <= 0:
		return
	var mana_cost := weapon.get_mana_cost() if is_magic_ranged else 0.0
	var mana := float(sender.get_meta("mana", 0.0))
	if mana < mana_cost:
		return
	var attack_range := minf(weapon.get_attack_range(), NETWORK_MAX_ATTACK_RANGE)
	var attack_direction := _sanitize_aim_direction(aim_direction, sender)
	var attack_power := float(sender.get_meta("attack_power", 0.0))
	var temporary_power := float(sender.get_meta("temporary_power_bonus", 0.0))
	var talent_bonuses := sender.get_meta("talent_bonuses", {}) as Dictionary
	var weapon_damage := weapon.get_damage()
	var raw_damage := attack_power + temporary_power + weapon_damage
	var damage_bonus_key := "ranged_damage_pct" if is_bow else "magic_damage_pct" if is_magic_ranged else "melee_damage_pct"
	raw_damage *= 1.0 + float(talent_bonuses.get(damage_bonus_key, 0.0)) / 100.0
	var damage_type_id := weapon.get_damage_type_id()
	if is_magic_ranged:
		damage_type_id = "arcane"
	elif damage_type_id.is_empty():
		damage_type_id = "piercing" if is_bow else "slashing"
	if is_bow:
		weapon.consume_ammo()
	if mana_cost > 0.0:
		sender.set_meta("mana", maxf(0.0, mana - mana_cost))
		_notify_actor_resource_spent(sender, "mana")
	_degrade_item(weapon)
	sender.set_meta("attack_cooldown", 0.45 / maxf(0.25, weapon.get_attack_speed()))
	if is_ranged:
		var endpoint := sender.global_position + attack_direction * attack_range
		var projectile_speed := weapon.get_projectile_speed()
		var attack_color := weapon.get_icon_color()
		var on_hit := _on_party_projectile_hit.bind(raw_damage, damage_type_id, true, true, sender)
		_spawn_projectile(sender, endpoint, attack_color, projectile_speed, attack_range, on_hit)
		var api := _network_api()
		_broadcast_projectile_visual(sender.global_position, endpoint, attack_color, projectile_speed, attack_range, api.get_remote_sender_id() if api != null else 0)
	else:
		_apply_melee_swing(
			sender,
			attack_direction,
			raw_damage,
			damage_type_id,
			attack_range,
			weapon.get_attack_arc(),
			weapon.get_max_targets()
		)
	_send_authoritative_inventory(peer_id)
	_send_party_state()

@rpc("authority", "call_remote", "unreliable")
func _sync_attack_visual(enemy_id: int, direction: String, damage: float) -> void:
	var api := _network_api()
	if api == null or not _is_network_game() or api.is_server():
		return
	var enemy := _find_enemy_by_network_id(enemy_id)
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	_show_hit_indicator(enemy, direction, damage)

@rpc("any_peer", "call_remote", "unreliable")
func _submit_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool) -> void:
	var api := _network_api()
	if api == null or not api.is_server() or api.get_remote_sender_id() != peer_id:
		return
	_apply_remote_player_transform(peer_id, new_position, yaw, blocking, false)
	var remote_actor := remote_players.get(peer_id) as CharacterBody3D
	if remote_actor != null and is_instance_valid(remote_actor):
		_broadcast_player_transform.rpc(
			peer_id,
			remote_actor.global_position,
			remote_actor.rotation.y,
			bool(remote_actor.get_meta("blocking", false)),
			float(remote_actor.get_meta("parry_timer", 0.0)) > 0.0
		)

@rpc("authority", "call_remote", "unreliable")
func _broadcast_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool, parrying: bool) -> void:
	_apply_remote_player_transform(peer_id, new_position, yaw, blocking, parrying)

@rpc("any_peer", "call_remote", "reliable")
func _request_player_parry() -> void:
	var api := _network_api()
	if api == null or not api.is_server() or not _is_network_game():
		return
	var peer_id := api.get_remote_sender_id()
	var actor := remote_players.get(peer_id) as CharacterBody3D
	if actor == null or not is_instance_valid(actor) or not remote_inventories.has(peer_id):
		return
	if not actor.get_meta("alive", false) or actor.get_meta("downed", false) or actor.get_meta("dead", false) or actor.get_meta("pounced", false) or actor.get_meta("guard_broken", false):
		return
	var now := Time.get_ticks_msec()
	if (
		network_parry_times.has(peer_id)
		and now - int(network_parry_times[peer_id]) < 180
	):
		return
	network_parry_times[peer_id] = now
	actor.set_meta("blocking", false)
	actor.set_meta("parry_timer", 0.18)

func _apply_remote_player_transform(peer_id: int, new_position: Vector3, yaw: float, blocking: bool, parrying: bool) -> void:
	if not is_inside_tree():
		return
	if not remote_players.has(peer_id):
		return
	var remote_actor := remote_players[peer_id] as CharacterBody3D
	if remote_actor == null or not is_instance_valid(remote_actor):
		return
	if not remote_actor.is_inside_tree() or remote_actor.is_queued_for_deletion():
		return
	remote_actor.set_meta("blocking", blocking and not bool(remote_actor.get_meta("guard_broken", false)))
	if parrying:
		remote_actor.set_meta("parry_timer", maxf(0.18, float(remote_actor.get_meta("parry_timer", 0.0))))
	if bool(remote_actor.get_meta("pounced", false)):
		remote_actor.velocity = Vector3.ZERO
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
	if ally.get_meta("downed", false) and not ally.get_meta("dead", false):
		# En el suelo la barra muestra el sangrado restante, no la vida (está a 0).
		current_health = float(ally.get_meta("bleed_health", PARTY_MEMBER_BLEED_HEALTH))
		max_health = PARTY_MEMBER_BLEED_HEALTH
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
	var item: ItemInstance = category_items[selected_item_index]
	var item_type := item.get_item_type()
	if item_type not in ["potion", "scroll"]:
		quick_inventory_message.text = tr("UI_QUICK_SLOT_SELECTED") % _localized_item_name(item)
		return
	if _is_network_game() and not _is_network_server():
		_request_consumable_use.rpc_id(1, item.definition_id)
		quick_inventory_message.text = tr("UI_CONSUMABLE_USE_REQUESTED")
		return
	if _apply_consumable_effect(item):
		_consume_quick_item(item)
		quick_inventory_message.text = tr("UI_QUICK_ITEM_USED") % _localized_item_name(item)
	else:
		quick_inventory_message.text = tr("UI_CONSUMABLE_NO_EFFECT")

func _localized_item_name(item: ItemInstance) -> String:
	return item.get_display_name()

func _apply_consumable_effect(item: ItemInstance) -> bool:
	if player.get_meta("downed", false) or player.get_meta("dead", false):
		return false
	var effect := item.get_effect()
	if effect == null:
		return false
	var applied := false
	if effect.heal > 0.0 and player_health < player_max_health:
		_heal_party_member(player, effect.heal)
		applied = true
	if effect.mana > 0.0 and player_resource_kind == "mana" and player_mana < player_max_mana:
		player_mana = minf(player_max_mana, player_mana + effect.mana)
		applied = true
	if effect.energy > 0.0 and player_resource_kind == "energy" and player_energy < player_max_energy:
		player_energy = minf(player_max_energy, player_energy + effect.energy)
		applied = true
	if effect.power > 0.0 or effect.agility > 0.0:
		temporary_power_bonus = effect.power
		temporary_speed_bonus = effect.agility * 0.15
		temporary_buff_time = effect.duration
		status_label.text = tr("UI_TEMPORARY_EFFECT_ACTIVE") % [
			_localized_item_name(item),
			temporary_buff_time,
		]
		applied = true
	return applied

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
	if consumable == null or not _apply_remote_consumable_effect(actor, consumable):
		return
	if not system.consume_pouch_item(consumable):
		push_error("Validated remote consumable was no longer present in its pouch.")
		return
	_send_authoritative_inventory(peer_id)
	_send_party_state()

func _apply_remote_consumable_effect(actor: CharacterBody3D, item: ItemInstance) -> bool:
	var effect := item.get_effect()
	if effect == null or actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return false
	var applied := false
	var health := float(actor.get_meta("health", 0.0))
	var max_health := float(actor.get_meta("max_health", 0.0))
	if effect.heal > 0.0 and health < max_health:
		_apply_party_member_heal(actor, effect.heal)
		applied = true
	var resource_kind := str(actor.get_meta("resource_kind", "energy"))
	if effect.mana > 0.0 and resource_kind == "mana":
		var mana := float(actor.get_meta("mana", 0.0))
		var max_mana := float(actor.get_meta("max_mana", 0.0))
		if mana < max_mana:
			actor.set_meta("mana", minf(max_mana, mana + effect.mana))
			applied = true
	if effect.energy > 0.0 and resource_kind == "energy":
		var energy := float(actor.get_meta("energy", 0.0))
		var max_energy := float(actor.get_meta("max_energy", 0.0))
		if energy < max_energy:
			actor.set_meta("energy", minf(max_energy, energy + effect.energy))
			applied = true
	if effect.power > 0.0 or effect.agility > 0.0:
		actor.set_meta("temporary_power_bonus", effect.power)
		actor.set_meta("temporary_speed_bonus", effect.agility * 0.15)
		actor.set_meta("temporary_buff_time", effect.duration)
		applied = true
	return applied

func _on_return_to_lobby() -> void:
	if _is_network_game() and not _is_network_server():
		# Un cliente no puede volver al lobby por su cuenta: abandona la sesión.
		var room_manager = get_node_or_null("/root/RoomManager")
		if room_manager != null:
			room_manager.leave_room()
		var tree := get_tree()
		if tree != null:
			tree.call_deferred("change_scene_to_file", "res://scenes/Menu/MainMenu.tscn")
		return
	if not _can_control_session_flow():
		return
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
	return not _is_network_game() or _is_network_server()

func _change_session_scene(target_path: String) -> void:
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		return
	var tree := get_tree()
	if tree == null:
		return
	if not _is_network_game():
		tree.change_scene_to_file(target_path)
		return
	if not _is_network_server():
		return
	_sync_session_scene.rpc(target_path)
	_change_session_scene_locally(target_path)

@rpc("authority", "call_remote", "reliable")
func _sync_session_scene(target_path: String) -> void:
	_change_session_scene_locally(target_path)

func _change_session_scene_locally(target_path: String) -> void:
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		return
	var tree := get_tree()
	if tree == null:
		return
	tree.paused = false
	tree.change_scene_to_file(target_path)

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
			
			# El jefe caído al vacío cuenta como derrotado, pero conservamos la
			# referencia para que no se vuelva a invocar en el siguiente frame.
			if boss_enemy == enemy and not boss_defeated:
				_mark_boss_defeated(enemy)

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
	# En red, el cliente recoloca su cuerpo pero no se autoderriba: el estado lo
	# decide el anfitrión y llega por _sync_party_state.
	if member == player and _is_network_game() and not _is_network_server():
		_request_party_fall.rpc_id(1)
		return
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
	if victory:
		_grant_campaign_reward()

## Solo paga cuando la victoria cierra la campaña habiendo jugado todas sus
## misiones en orden. Repetir niveles sueltos no completa el contador.
func _grant_campaign_reward() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null or not _can_control_session_flow():
		return
	if not CampaignRouterSystem.record_mission_victory(game_state):
		return
	var campaign := CampaignCatalogSystem.get_campaign(game_state.active_campaign_id)
	if campaign == null or campaign.completion_reward_gold <= 0:
		return
	var manager = get_node_or_null("/root/CharacterManager")
	var character = manager.get_character(game_state.selected_character_slot) if manager != null else null
	if character == null:
		return
	CurrencySystem.add_coins(character, "gold", campaign.completion_reward_gold)
	manager.save_now()


# --- Damage/resistance/bloqueo/fuego (data-driven) ----------------------------

func _update_player_block_cost_factor() -> void:
	var shield := _get_equipped_shield()
	if shield != null and not shield.is_broken():
		player_block_cost_factor = clampf(shield.get_block_cost_factor(), 0.05, 1.0)
		return
	player_block_cost_factor = NO_SHIELD_BLOCK_COST_FACTOR

func _get_equipped_shield() -> ItemInstance:
	if not is_inside_tree():
		return null
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return null
	var equipped = controller.get_inventory_system().equipped
	for slot_name in equipped.keys():
		var item := equipped[slot_name] as ItemInstance
		if item == null:
			continue
		if item.get_item_type() == ItemDefinition.TYPE_SHIELD:
			return item
	return null

func _get_player_equipped_dict() -> Dictionary:
	if not is_inside_tree():
		return {}
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return {}
	return controller.get_inventory_system().equipped.duplicate(true)

func _get_player_combat_profile() -> ActorCombatProfile:
	var data := _get_selected_character_data()
	var profile := ActorCombatProfile.from_character(data, _get_player_equipped_dict())
	profile.source_label = _local_player_display_name()
	return profile

func _get_bot_equipped_dict(bot: CharacterBody3D) -> Dictionary:
	if bot == null:
		var empty_dict: Dictionary = {}
		return empty_dict
	if bot.get_meta("network_player", false):
		var remote_system := remote_inventories.get(int(bot.get_meta("peer_id", -1))) as InventorySystem
		return remote_system.equipped if remote_system != null else {}
	if not bot.has_meta("bot_equipped"):
		var missing_equipment: Dictionary = {}
		return missing_equipment
	var equipped_value = bot.get_meta("bot_equipped")
	if equipped_value is Dictionary:
		return equipped_value
	var empty_dict2: Dictionary = {}
	return empty_dict2

func _get_actor_combat_profile(actor: CharacterBody3D) -> ActorCombatProfile:
	if actor == null:
		var p := ActorCombatProfile.new()
		return p
	if actor == player:
		return _get_player_combat_profile()
	var equipped := _get_bot_equipped_dict(actor)
	if equipped.is_empty():
		var enemy_equipped = actor.get_meta("enemy_equipped", {})
		if enemy_equipped is Dictionary:
			equipped = enemy_equipped
	var profile := ActorCombatProfile.from_actor_metas(actor)
	if not equipped.is_empty():
		profile.add_equipment(equipped)
	if actor.get_meta("ally", false) and not actor.get_meta("network_player", false):
		var bot_data = actor.get_meta("character_data", {})
		if bot_data is Dictionary and not bot_data.is_empty():
			var bot_profile := ActorCombatProfile.from_character(bot_data, equipped)
			bot_profile.base_resistance = profile.base_resistance
			bot_profile.armor = profile.armor
			bot_profile.resistances = profile.resistances
			bot_profile.protection = profile.protection
			profile = bot_profile
	return profile

func _update_remote_actor_equipment(actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var system := remote_inventories.get(int(actor.get_meta("peer_id", -1))) as InventorySystem
	if system == null:
		return
	var block_cost_factor := NO_SHIELD_BLOCK_COST_FACTOR
	for entry in system.equipped.values():
		var item := entry as ItemInstance
		if item != null and item.get_item_type() == ItemDefinition.TYPE_SHIELD and not item.is_broken():
			block_cost_factor = clampf(item.get_block_cost_factor(), 0.05, 1.0)
			break
	actor.set_meta("block_cost_factor", block_cost_factor)

func _degrade_actor_equipment(actor: CharacterBody3D) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	var system: InventorySystem
	if actor.get_meta("network_player", false):
		system = remote_inventories.get(int(actor.get_meta("peer_id", -1))) as InventorySystem
	elif actor == player:
		system = _local_inventory_system()
	if system == null:
		return
	var degraded: Array[ItemInstance] = []
	for item_value in system.equipped.values():
		var item := item_value as ItemInstance
		if item != null and item.get_item_type() in ["armor", "shield"] and not degraded.has(item):
			_degrade_item(item)
			degraded.append(item)
	if actor.get_meta("network_player", false):
		_update_remote_actor_equipment(actor)
		_send_authoritative_inventory(int(actor.get_meta("peer_id", -1)))

func _build_player_defense() -> Dictionary:
	_update_player_block_cost_factor()
	var defense := {
		"blocking": player_blocking and not player_guard_broken,
		"parry_active": player_parry_timer > 0.0,
		"energy": player_energy,
		"block_cost_factor": player_block_cost_factor,
		"guard_broken": player_guard_broken,
		"block_resistance_bonus": 0.0,
	}
	# Los magos usan energía oculta con la misma lógica que el físico.
	return defense

func _build_actor_defense(actor: CharacterBody3D) -> Dictionary:
	if actor == null:
		var empty: Dictionary = {}
		return empty
	if actor == player:
		return _build_player_defense()
	var defense := {
		"blocking": bool(actor.get_meta("blocking", false)) and not bool(actor.get_meta("guard_broken", false)),
		"parry_active": float(actor.get_meta("parry_timer", 0.0)) > 0.0,
		"energy": float(actor.get_meta("energy", 0.0)),
		"block_cost_factor": float(actor.get_meta("block_cost_factor", NO_SHIELD_BLOCK_COST_FACTOR)),
		"guard_broken": bool(actor.get_meta("guard_broken", false)),
		"block_resistance_bonus": 0.0,
	}
	return defense

func _apply_damage_context(context: DamageContext) -> DamageResult:
	if context == null or context.target == null or not is_instance_valid(context.target):
		return DamageResult.new()
	var target_actor := context.target as CharacterBody3D
	var profile := _get_actor_combat_profile(target_actor)
	var defense := _build_actor_defense(target_actor)
	return DamageResolver.resolve(context, profile, defense)

## Único punto que muta salud/energía a partir de un `DamageResult`. El resolver
## no toca nodos para poder probarse aislado.
func _apply_damage_result(target_actor: CharacterBody3D, result: DamageResult) -> void:
	if target_actor == null or not is_instance_valid(target_actor) or result == null:
		return
	if result.parried:
		return
	if result.energy_spent > 0.0 or result.guard_broken:
		if target_actor == player:
			player_energy = maxf(0.0, result.energy_after)
			player_energy_regen_delay = RESOURCE_REGEN_DELAY
			if result.guard_broken:
				player_guard_broken = true
				player_energy = 0.0
				if status_label != null:
					status_label.text = tr("UI_GUARD_BROKEN")
		elif target_actor.get_meta("ally", false):
			target_actor.set_meta("energy", maxf(0.0, result.energy_after))
			target_actor.set_meta("energy_regen_delay", RESOURCE_REGEN_DELAY)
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
		_apply_party_member_damage(player, result.final_damage)
	elif target_actor.get_meta("ally", false):
		if target_actor.get_meta("network_player", false):
			_degrade_actor_equipment(target_actor)
		_apply_party_member_damage(target_actor, result.final_damage)
	else:
		var health := float(target_actor.get_meta("health", 12.0)) - result.final_damage
		target_actor.set_meta("health", health)

func _apply_player_damage_to_enemy(target: CharacterBody3D, raw_damage: float, damage_type_id: String, direction: String, is_ranged: bool, source: CharacterBody3D = null) -> float:
	if target == null or not is_instance_valid(target):
		return 0.0
	var attacker := source if source != null else player
	# Daño posicional: por la espalda duele más. Cada atacante usa sus propios
	# bonus; el anfitrión guarda los del jugador remoto junto a su réplica.
	var final_raw := raw_damage * _damage_multiplier_for_direction(direction)
	var talent_bonuses := player_talent_bonuses if attacker == player else attacker.get_meta("talent_bonuses", {}) as Dictionary
	if direction == "Trasero":
		final_raw *= 1.0 + float(talent_bonuses.get("backstab_damage_pct", 0.0)) / 100.0
	var context := DamageContext.new()
	context.source = attacker
	context.target = target
	context.raw_damage = final_raw
	context.damage_type_id = damage_type_id
	context.direction = direction
	context.is_ranged = is_ranged
	var tags: PackedStringArray = PackedStringArray()
	tags.append("ranged" if is_ranged else "melee")
	if direction == "Trasero":
		tags.append("backstab")
	context.tags = tags
	var result := _apply_damage_context(context)
	_apply_damage_result(target, result)
	return result.final_damage

func _apply_enemy_damage_to_player(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	if enemy == null or target == null:
		return
	if target != player:
		_apply_enemy_damage_to_actor(enemy, target, raw_damage, direction)
		return
	var context := DamageContext.new()
	context.source = enemy
	context.target = player
	context.raw_damage = raw_damage
	context.damage_type_id = str(enemy.get_meta("damage_type", "slashing"))
	context.direction = direction
	var result := _apply_damage_context(context)
	_apply_damage_result(player, result)
	if not result.parried and not result.blocked and result.final_damage > 0.0:
		if not enemy.get_meta("boss", false) and status_label != null:
			status_label.text = tr("UI_DAMAGE_RECEIVED_DIRECTION") % tr(_hit_direction_key(direction))

func _apply_enemy_damage_to_actor(enemy: CharacterBody3D, target: CharacterBody3D, raw_damage: float, direction: String) -> void:
	if enemy == null or target == null:
		return
	var context := DamageContext.new()
	context.source = enemy
	context.target = target
	context.raw_damage = raw_damage
	context.damage_type_id = str(enemy.get_meta("damage_type", "slashing"))
	context.direction = direction
	var result := _apply_damage_context(context)
	_apply_damage_result(target, result)

func apply_on_fire(actor: CharacterBody3D, damage_per_tick: float, tick_interval: float, linger_duration: float) -> void:
	if actor == null or not is_instance_valid(actor):
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		return
	var status_key := actor.get_instance_id()
	var status: Dictionary = _active_statuses.get(status_key, {})
	if not bool(status.get("on_fire", false)):
		status["fire_timer"] = maxf(0.01, tick_interval)
	status["on_fire"] = true
	status["fire_damage"] = maxf(0.0, damage_per_tick)
	status["fire_interval"] = maxf(0.01, tick_interval)
	status["fire_linger"] = maxf(0.0, linger_duration)
	status["in_fire"] = true
	_active_statuses[status_key] = status
	actor.set_meta("on_fire", true)

## Los estados se simulan desde un único punto para que también avancen los
## enemigos, que no pasan por `_update_actor_resources`.
func _update_all_status_effects(delta: float) -> void:
	for status_key in _active_statuses.keys():
		var actor := instance_from_id(status_key) as CharacterBody3D
		if actor == null or not is_instance_valid(actor):
			_active_statuses.erase(status_key)
			continue
		_update_status_effects(actor, delta)

func _update_status_effects(actor: CharacterBody3D, delta: float) -> void:
	var status_key := actor.get_instance_id()
	var status: Dictionary = _active_statuses.get(status_key, {})
	if not bool(status.get("on_fire", false)):
		_active_statuses.erase(status_key)
		actor.set_meta("on_fire", false)
		return
	if actor.get_meta("downed", false) or actor.get_meta("dead", false):
		_active_statuses.erase(status_key)
		actor.set_meta("on_fire", false)
		return
	if bool(status.get("in_fire", false)):
		status["fire_linger"] = float(status.get("fire_linger", ON_FIRE_LINGER_DURATION))
	else:
		status["fire_linger"] = maxf(0.0, float(status.get("fire_linger", 0.0)) - delta)
		if status["fire_linger"] <= 0.0:
			_active_statuses.erase(status_key)
			actor.set_meta("on_fire", false)
			return
	status["in_fire"] = false
	status["fire_timer"] = float(status.get("fire_timer", ON_FIRE_TICK_INTERVAL)) - delta
	if status["fire_timer"] > 0.0:
		_active_statuses[status_key] = status
		return
	status["fire_timer"] = maxf(0.01, float(status.get("fire_interval", ON_FIRE_TICK_INTERVAL)))
	_active_statuses[status_key] = status
	var context := DamageContext.new()
	context.target = actor
	context.raw_damage = float(status.get("fire_damage", 8.0))
	context.damage_type_id = "fire"
	context.is_periodic = true
	var result := _apply_damage_context(context)
	_apply_damage_result(actor, result)
