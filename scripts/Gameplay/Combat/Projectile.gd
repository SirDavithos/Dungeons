class_name Projectile
extends Node3D

## Proyectil real: avanza en línea recta, se detiene en el primer cuerpo que
## encuentra y solo entonces ejecuta su callback de impacto. El anfitrión lo
## crea con callback (aplica daño); los clientes lo crean sin callback como
## efecto visual, así que no duplican daño.
##
## `shortcut: la trayectoria es recta y sin caída salvo el guiado opcional
## (`set_homing`); si hace falta arco o penetración, se añade aquí.

## Margen solo para el proyectil visual (sin callback): el cliente no conoce el
## RID del tirador remoto y el visual no debe detenerse en su cuerpo. Los
## proyectiles con daño excluyen al tirador y comprueban desde el primer frame.
const GRACE_DISTANCE: float = 0.5

var direction: Vector3 = Vector3.FORWARD
var speed: float = 22.0
var max_distance: float = 24.0
var traveled: float = 0.0
var _on_hit: Callable = Callable()
var _exclude: Array = []
var homing_target: Node3D = null
var homing_turn_rate: float = 0.0

## Persigue al objetivo girando la dirección a lo sumo `turn_rate` rad/s.
func set_homing(target: Node3D, turn_rate: float) -> void:
	homing_target = target
	homing_turn_rate = maxf(0.0, turn_rate)

func setup(origin: Vector3, travel_direction: Vector3, travel_speed: float, distance: float, color: Color, on_hit: Callable = Callable(), exclude: Array = []) -> void:
	direction = travel_direction.normalized()
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	speed = maxf(1.0, travel_speed)
	# Un metro de margen para no quedarse corto justo en el borde del alcance.
	max_distance = maxf(0.5, distance + 1.0)
	_on_hit = on_hit
	_exclude = exclude
	global_position = origin
	var material := (get_node("Mesh") as MeshInstance3D).material_override as StandardMaterial3D
	material.albedo_color = color
	material.emission = color

func _physics_process(delta: float) -> void:
	if homing_target != null and homing_turn_rate > 0.0:
		if is_instance_valid(homing_target) and homing_target.is_inside_tree():
			var desired := homing_target.global_position - global_position
			if not desired.is_zero_approx():
				direction = direction.slerp(desired.normalized(), clampf(homing_turn_rate * delta, 0.0, 1.0))
		else:
			homing_target = null
	var step := direction * speed * delta
	# El proyectil con daño comprueba desde el primer frame: si espera a recorrer
	# GRACE_DISTANCE, un enemigo pegado al cuerpo queda dentro del primer tramo y
	# la flecha lo atraviesa sin dañarlo.
	if _on_hit.is_valid() or traveled >= GRACE_DISTANCE:
		var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
		query.exclude = _exclude
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.get("position", global_position)
			if _on_hit.is_valid():
				_on_hit.call(hit.get("collider"))
			queue_free()
			return
	global_position += step
	traveled += step.length()
	if traveled >= max_distance:
		queue_free()
