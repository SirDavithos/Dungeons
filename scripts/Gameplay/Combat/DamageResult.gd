class_name DamageResult
extends RefCounted

## Salida única del resolver. El llamador decide cómo aplicar salud, energía,
## estados y muerte; el resolver no muta actores.

var raw_damage: float = 0.0
var damage_type_id: String = ""
var resistance: float = 0.0
var damage_after_resistance: float = 0.0
var final_damage: float = 0.0
var mitigated_damage: float = 0.0
var blocked_damage: float = 0.0
var energy_before: float = 0.0
var energy_spent: float = 0.0
var energy_after: float = 0.0
var blocked: bool = false
var parried: bool = false
var guard_broken: bool = false
var status_effects: Array = []

func was_fully_blocked() -> bool:
	return blocked and not parried and final_damage <= 0.0

func to_dictionary() -> Dictionary:
	return {
		"raw_damage": raw_damage,
		"damage_type_id": damage_type_id,
		"resistance": resistance,
		"final_damage": final_damage,
		"mitigated_damage": mitigated_damage,
		"blocked_damage": blocked_damage,
		"energy_spent": energy_spent,
		"energy_after": energy_after,
		"blocked": blocked,
		"parried": parried,
		"guard_broken": guard_broken,
	}
