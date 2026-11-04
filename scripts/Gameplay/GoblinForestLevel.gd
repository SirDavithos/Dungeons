extends "res://scripts/Gameplay/Game.gd"

## Base provisional de los cuatro niveles del slice goblin. La presión enemiga
## sale de eventos colocados en la escena (`LevelEventTrigger` +
## `LevelEventDefinition`): un crescendo es finito y se apaga; un gauntlet no
## termina solo, pero nunca supera `max_alive` enemigos vivos. La victoria es
## entrar en `MissionExit` con toda la party viva dentro, como un refugio de
## L4D, no limpiar oleadas. La geometría y los objetivos definitivos se añaden
## al diseñar cada nivel.

## Solo se usa si la salida no tiene una caja: la zona normal es el Area3D.
const EXIT_RADIUS: float = 2.5

@export var mission_id: StringName = &"arrival_to_the_forest"

var _mission_exit: Area3D
var _exit_shape: CollisionShape3D
var _event: LevelEventDefinition
var _event_waves_spawned: int = 0
var _event_spawn_timer: float = 0.0


func _ready() -> void:
	current_mission_id = String(mission_id)
	_mission_exit = get_node_or_null("MissionExit") as Area3D
	if _mission_exit != null:
		_exit_shape = _mission_exit.get_node_or_null("Shape") as CollisionShape3D
		goal_position = _mission_exit.global_position
	super._ready()
	if objective_label != null:
		objective_label.text = tr("UI_MISSION_GOBLIN_REACH_EXIT")


func _get_total_waves_for_mission() -> int:
	return maxi(1, _event.waves) if _event != null else 1


## El nivel no arranca presión por su cuenta: la lanzan los triggers de escena.
func _start_wave() -> void:
	pass


## Devuelve false si ya hay un evento activo o no somos la autoridad.
func start_level_event(definition: LevelEventDefinition) -> bool:
	if not _simulates_enemies() or definition == null or _event != null:
		return false
	_event = definition
	_event_waves_spawned = 0
	_event_spawn_timer = 0.0
	wave_kills = 0
	current_wave = 1
	return true


## Refugio tipo L4D: solo se gana cuando el jugador (si sigue vivo) y todos los
## aliados no muertos están dentro de la zona. Los derribados cuentan como
## dentro y, si se quedan fuera, bloquean hasta que los metan o mueran.
func _check_mission_end() -> void:
	if victory or defeat:
		return
	saferoom_waiting = 0
	saferoom_downed_outside = false
	if _player_inside_exit():
		for ally in allied_bots:
			if ally == null or not is_instance_valid(ally) or ally.get_meta("dead", false):
				continue
			if _exit_contains(ally):
				continue
			saferoom_waiting += 1
			if ally.get_meta("downed", false):
				saferoom_downed_outside = true
		if saferoom_waiting == 0:
			goal_reached = true
			victory = true
			world_label.text = tr("UI_MISSION_COMPLETED")
			status_label.text = tr("UI_MISSION_COMPLETED")
			_result_message("Misión completada")
			return
	_update_event()


func _player_inside_exit() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	# Un jugador muerto no bloquea: la derrota ya la decide _is_party_wiped.
	return player.get_meta("dead", false) or _exit_contains(player)


## La zona es un Area3D con caja editable. Se comprueba por posición porque un
## derribado lleva el colisionador desactivado y no saldría en overlaps_body.
func _exit_contains(actor: Node3D) -> bool:
	if _mission_exit == null or actor == null or not is_instance_valid(actor):
		return false
	if _exit_shape == null or not (_exit_shape.shape is BoxShape3D):
		return actor.global_position.distance_to(goal_position) <= EXIT_RADIUS
	var half := (_exit_shape.shape as BoxShape3D).size * 0.5
	var local := _mission_exit.global_transform.affine_inverse() * actor.global_position
	return absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z


func _update_event() -> void:
	if _event == null:
		return
	_event_spawn_timer = maxf(0.0, _event_spawn_timer - get_process_delta_time())
	var alive := _alive_enemy_count()
	if _event.event_type == "gauntlet":
		if alive < _event.max_alive and _event_spawn_timer <= 0.0:
			_spawn_event_wave(mini(_event.wave_size, _event.max_alive - alive))
		return
	if alive > 0 or _event_spawn_timer > 0.0:
		return
	if _event_waves_spawned >= maxi(1, _event.waves):
		_event = null
		return
	_spawn_event_wave(_event.wave_size)


func _alive_enemy_count() -> int:
	var alive := 0
	for enemy in enemies:
		if enemy != null and is_instance_valid(enemy) and enemy.get_meta("alive", false):
			alive += 1
	return alive


func _spawn_event_wave(count: int) -> void:
	if count <= 0 or _event == null:
		return
	_event_waves_spawned += 1
	current_wave = _event_waves_spawned
	wave_kills = 0
	wave_total = count
	_event_spawn_timer = maxf(0.0, _event.spawn_interval)
	for index in range(count):
		var enemy_id := "goblin_melee"
		if not _event.enemy_ids.is_empty():
			enemy_id = String(_event.enemy_ids[index % _event.enemy_ids.size()])
		var spawn_index := enemies.size() + index
		var spawn_position: Vector3 = enemy_system.find_hidden_spawn_position(spawn_index) if enemy_system != null else Vector3.INF
		var enemy := _spawn_enemy(enemy_id, spawn_index, spawn_position)
		if enemy != null:
			enemies.append(enemy)
	world_label.text = "%s - %s" % [_localized_mission_title(), tr("UI_WAVE_NUMBER") % current_wave]
	if status_label != null:
		status_label.text = tr("UI_WAVE_ENEMIES_COUNT") % [current_wave, wave_total]
