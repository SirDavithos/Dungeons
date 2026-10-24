class_name ItemEffect
extends Resource

## Efecto reutilizable de un consumible. Los valores son datos, no código:
## `ItemDefinition` referencia un efecto y los sistemas de juego lo interpretan.

@export var id: String = ""
@export var heal: float = 0.0
@export var power: float = 0.0
@export var agility: float = 0.0
@export var mana: float = 0.0
@export var energy: float = 0.0
@export var duration: float = 0.0
@export var use_time: float = 0.0

func is_empty() -> bool:
	return heal == 0.0 and power == 0.0 and agility == 0.0 and mana == 0.0 and energy == 0.0 and duration == 0.0 and use_time == 0.0

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id del efecto está vacío")
	if duration < 0.0:
		errors.append("duration no puede ser negativa")
	if use_time < 0.0:
		errors.append("use_time no puede ser negativo")
	return errors
