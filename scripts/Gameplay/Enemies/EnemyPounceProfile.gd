class_name EnemyPounceProfile
extends Resource

@export_range(0.1, 20.0, 0.1) var pounce_range: float = 6.0
@export_range(0.0, 3.0, 0.05) var windup_duration: float = 0.5
@export_range(1.0, 30.0, 0.1) var leap_speed: float = 9.0
@export_range(0.1, 2.0, 0.05) var leap_duration: float = 0.6
@export_range(0.1, 3.0, 0.1) var grab_distance: float = 1.2
@export_range(0.1, 50.0, 0.1) var damage_per_tick: float = 6.0
@export_range(0.05, 5.0, 0.05) var damage_tick_interval: float = 0.5
@export_range(0.1, 12.0, 0.1) var knockback_radius: float = 3.0
@export_range(0.1, 30.0, 0.1) var knockback_strength: float = 5.0
@export_range(0.1, 60.0, 0.1) var cooldown: float = 5.0

func validate() -> Array[String]:
	var errors: Array[String] = []
	if pounce_range <= 0.0:
		errors.append("pounce_range debe ser mayor que 0")
	if windup_duration < 0.0:
		errors.append("windup_duration no puede ser negativo")
	if leap_speed <= 0.0:
		errors.append("leap_speed debe ser mayor que 0")
	if leap_duration <= 0.0:
		errors.append("leap_duration debe ser mayor que 0")
	if grab_distance <= 0.0:
		errors.append("grab_distance debe ser mayor que 0")
	if damage_per_tick <= 0.0:
		errors.append("damage_per_tick debe ser mayor que 0")
	if damage_tick_interval <= 0.0:
		errors.append("damage_tick_interval debe ser mayor que 0")
	if knockback_radius <= 0.0:
		errors.append("knockback_radius debe ser mayor que 0")
	if knockback_strength <= 0.0:
		errors.append("knockback_strength debe ser mayor que 0")
	if cooldown <= 0.0:
		errors.append("cooldown debe ser mayor que 0")
	return errors
