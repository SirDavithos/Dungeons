class_name EnemySenses
extends RefCounted

## Sentidos de un enemigo concreto. Solo llena su conocimiento de actores; qué
## hace con él (patrulla, investigar, perseguir) lo decide la IA. Los valores
## saldrán de `EnemyDefinition` cuando exista; hoy se configuran al aparecer.

var sight_range: float = 14.0
var sight_angle_deg: float = 110.0
var hearing_acuity: float = 1.0
var shout_radius: float = 12.0
var forget_time: float = 6.0

var _known: Dictionary = {}

func setup(config: Dictionary) -> void:
	sight_range = float(config.get("sight_range", sight_range))
	sight_angle_deg = float(config.get("sight_angle_deg", sight_angle_deg))
	hearing_acuity = float(config.get("hearing_acuity", hearing_acuity))
	shout_radius = float(config.get("shout_radius", shout_radius))
	forget_time = float(config.get("forget_time", forget_time))

func knows(actor: CharacterBody3D) -> bool:
	return _known.has(actor.get_instance_id())

func know(actor: CharacterBody3D) -> void:
	_known[actor.get_instance_id()] = forget_time

## Devuelve los actores percibidos directamente este tick. Un `space_state`
## nulo desactiva la oclusión, para comprobaciones sin mundo físico.
func perceive(
	enemy: CharacterBody3D,
	actors: Array,
	noise_events: Array,
	space_state: PhysicsDirectSpaceState3D,
	delta: float
) -> Array:
	_decay(delta, actors)
	var perceived: Array = []
	for actor in actors:
		if actor == null or not is_instance_valid(actor):
			continue
		if can_see(enemy, actor, space_state) or can_hear(enemy, actor, noise_events):
			know(actor)
			perceived.append(actor)
	return perceived

func can_see(enemy: CharacterBody3D, actor: CharacterBody3D, space_state: PhysicsDirectSpaceState3D) -> bool:
	var to_actor := actor.global_position - enemy.global_position
	to_actor.y = 0.0
	var distance := to_actor.length()
	if distance > sight_range:
		return false
	if distance > 0.001:
		var forward := -enemy.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() > 0.0001:
			var angle := rad_to_deg(forward.normalized().angle_to(to_actor.normalized()))
			if angle > sight_angle_deg * 0.5:
				return false
	if space_state == null:
		return true
	var query := PhysicsRayQueryParameters3D.create(
		enemy.global_position + Vector3(0.0, 1.2, 0.0),
		actor.global_position + Vector3(0.0, 1.0, 0.0)
	)
	query.exclude = [enemy.get_rid()]
	var result := space_state.intersect_ray(query)
	return result.is_empty() or result.get("collider") == actor

func can_hear(enemy: CharacterBody3D, actor: CharacterBody3D, noise_events: Array) -> bool:
	for event in noise_events:
		if event.get("source") != actor:
			continue
		var position: Vector3 = event.get("position", Vector3.ZERO)
		var radius := float(event.get("radius", 0.0)) * hearing_acuity
		if enemy.global_position.distance_to(position) <= radius:
			return true
	return false

## Olvida a quien ya no es parte de la partida y descuenta el tiempo restante.
func _decay(delta: float, actors: Array) -> void:
	var present := {}
	for actor in actors:
		if actor != null and is_instance_valid(actor):
			present[actor.get_instance_id()] = true
	for key in _known.keys():
		if not present.has(key):
			_known.erase(key)
			continue
		_known[key] = float(_known[key]) - delta
		if _known[key] <= 0.0:
			_known.erase(key)
