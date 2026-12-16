class_name GameCamera
extends RefCounted

const CAMERA_OFFSET: Vector3 = Vector3(3.1, 5.39, 3.1)
const DEATH_CAM_OFFSET: Vector3 = Vector3(5.0, 12.0, 5.0)
const DEATH_CAM_RISE_TIME: float = 1.0

var host: Node3D
var camera: Camera3D
var death_cam_active: bool = false
var death_cam_timer: float = 0.0
var death_cam_origin: Vector3 = Vector3.ZERO
var death_cam_target: CharacterBody3D

func setup(owner: Node3D, active_camera: Camera3D) -> void:
	host = owner
	camera = active_camera

func place_at_player(player: CharacterBody3D) -> void:
	if camera == null or player == null:
		return
	camera.position = player.position + CAMERA_OFFSET
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func follow(player: CharacterBody3D, delta: float = 0.0) -> void:
	if player == null:
		return
	if not death_cam_active:
		frame_at(player.position, CAMERA_OFFSET)
		return
	if not _can_spectate(death_cam_target):
		death_cam_target = _nearest_spectate_target(death_cam_origin)
	death_cam_timer = minf(death_cam_timer + delta, DEATH_CAM_RISE_TIME)
	var focus := death_cam_origin
	if death_cam_timer >= DEATH_CAM_RISE_TIME and death_cam_target != null:
		focus = death_cam_target.position
	var blend := smoothstep(0.0, 1.0, death_cam_timer / DEATH_CAM_RISE_TIME)
	frame_at(focus, CAMERA_OFFSET.lerp(DEATH_CAM_OFFSET, blend))

## Al morir el jugador local, la cámara se aleja desde arriba sobre el cuerpo y
## queda libre para espectar aliados vivos. En solo la derrota llega a la vez.
func start_death_camera(origin: Vector3) -> void:
	death_cam_active = true
	death_cam_timer = 0.0
	death_cam_origin = origin
	death_cam_target = _nearest_spectate_target(origin)

func handle_death_cam_input() -> void:
	if host == null or bool(host.call("_is_dev_console_open")):
		return
	if Input.is_action_just_pressed("attack_primary"):
		_cycle_spectate_target(1)
	elif Input.is_action_just_pressed("defend_parry"):
		_cycle_spectate_target(-1)

## Encuadra una posición con un desplazamiento dado. Se usa también en la
## cámara de muerte, que se aleja mientras busca al aliado a espectar.
func frame_at(target_position: Vector3, offset: Vector3) -> void:
	if camera == null:
		return
	var desired_position = target_position + offset
	camera.position = camera.position.lerp(desired_position, 0.12)
	camera.look_at(target_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _allied_bots() -> Array[CharacterBody3D]:
	var bots: Array[CharacterBody3D] = []
	if host == null:
		return bots
	var value = host.get("allied_bots")
	if value is Array:
		for item in value:
			if item is CharacterBody3D:
				bots.append(item)
	return bots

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
	for ally in _allied_bots():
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
	for ally in _allied_bots():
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
