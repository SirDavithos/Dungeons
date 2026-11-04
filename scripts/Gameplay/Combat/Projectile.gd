class_name Projectile
extends Node3D

## Proyectil real: avanza en línea recta, se detiene en el primer cuerpo que
## encuentra y solo entonces ejecuta su callback de impacto. El anfitrión lo
## crea con callback (aplica daño); los clientes lo crean sin callback como
## efecto visual, así que no duplican daño.
##
## `shortcut: la trayectoria es recta y sin caída; si hace falta arco o
## penetración, se añade aquí y no en cada arma.

const RADIUS: float = 0.12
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
	_apply_visual(color)

func _apply_visual(color: Color) -> void:
	var orb := SphereMesh.new()
	orb.radius = RADIUS
	orb.height = RADIUS * 2.0
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = orb
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _physics_process(delta: float) -> void:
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
