class_name GameCamera
extends RefCounted

const CAMERA_OFFSET: Vector3 = Vector3(2.6, 6.0, 2.6)

var host: Node3D
var camera: Camera3D

func setup(owner: Node3D, active_camera: Camera3D) -> void:
	host = owner
	camera = active_camera

func place_at_player(player: CharacterBody3D) -> void:
	if camera == null or player == null:
		return
	camera.position = player.position + CAMERA_OFFSET
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func follow(player: CharacterBody3D) -> void:
	if camera == null or player == null:
		return
	var desired_position = player.position + CAMERA_OFFSET
	camera.position = camera.position.lerp(desired_position, 0.12)
	camera.look_at(player.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
