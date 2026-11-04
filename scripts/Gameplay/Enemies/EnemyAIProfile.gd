class_name EnemyAIProfile
extends Resource

## Comportamiento de espera de un enemigo que ataca a distancia. Un `.tres` por
## perfil bajo `resources/enemies/ai/`; `EnemyDefinition.ai_profile` lo referencia.
## Sin perfil, el enemigo se acerca hasta su alcance de arma, como un melee.

@export var preferred_distance: float = 8.0
@export var retreat_distance: float = 5.0
@export var reposition_interval: float = 1.5
@export var reposition_speed_factor: float = 0.6

func validate() -> Array[String]:
	var errors: Array[String] = []
	if preferred_distance <= 0.0:
		errors.append("preferred_distance debe ser mayor que 0")
	if retreat_distance < 0.0:
		errors.append("retreat_distance no puede ser negativa")
	if retreat_distance >= preferred_distance:
		errors.append("retreat_distance debe ser menor que preferred_distance")
	if reposition_interval < 0.0:
		errors.append("reposition_interval no puede ser negativo")
	if reposition_speed_factor <= 0.0:
		errors.append("reposition_speed_factor debe ser mayor que 0")
	return errors

## `direction_to_target` va normalizado y en horizontal. `side` alterna el
## reposicionamiento (1 o -1). Devuelve la dirección sin avoidance: acercarse,
## retroceder o rodear según la distancia.
func get_movement_direction(direction_to_target: Vector3, distance: float, side: float) -> Vector3:
	if distance < retreat_distance:
		return -direction_to_target
	if distance > preferred_distance:
		return direction_to_target
	return direction_to_target.cross(Vector3.UP) * signf(side)
