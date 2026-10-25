class_name DamageContext
extends RefCounted

## Entrada única del resolver. `raw_damage` ya incluye multiplicadores de
## dirección, talentos y habilidades; el resolver solo aplica defensa.

var source: Node = null
var target: Node = null
var raw_damage: float = 0.0
var damage_type_id: String = ""
var direction: String = "Frontal"
var tags: PackedStringArray = PackedStringArray()
var extra_resistance_keys: PackedStringArray = PackedStringArray()
var can_block: bool = true
var can_parry: bool = true
var is_periodic: bool = false
var is_ranged: bool = false
var source_label: String = ""

func has_tag(tag: String) -> bool:
	return tags.has(tag)
