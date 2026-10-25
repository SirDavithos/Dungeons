class_name DamageTypeDefinition
extends Resource

## Tipo de daño data-driven. Un `.tres` por tipo bajo
## `res://resources/combat/damage_types/`.
##
## `uses_armor` indica si la armadura genérica del actor suma a la resistencia.
## `resistance_keys` son claves adicionales del perfil que también reducen este
## tipo (por ejemplo, `elemental` para fuego o `magic` para arcano). No incluyas
## aquí el propio id: ese ya se suma siempre.

const CATEGORY_PHYSICAL := "physical"
const CATEGORY_ELEMENTAL := "elemental"
const CATEGORY_MAGICAL := "magical"
const CATEGORY_OTHER := "other"
const CATEGORIES: Array[String] = [
	CATEGORY_PHYSICAL,
	CATEGORY_ELEMENTAL,
	CATEGORY_MAGICAL,
	CATEGORY_OTHER,
]

@export var id: String = ""
@export var name_key: String = ""
@export_enum("physical", "elemental", "magical", "other") var category: String = CATEGORY_PHYSICAL
## Si es true, la resistencia base y la armadura genérica del actor se suman.
@export var uses_armor: bool = true
@export var resistance_keys: PackedStringArray = PackedStringArray()
@export var tags: PackedStringArray = PackedStringArray()

func get_display_name() -> String:
	if name_key.is_empty():
		return id
	return tr(name_key)

func is_physical() -> bool:
	return category == CATEGORY_PHYSICAL

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id está vacío")
	if name_key.strip_edges().is_empty():
		errors.append("name_key está vacío")
	if category not in CATEGORIES:
		errors.append("category debe ser physical, elemental, magical u other")
	for key in resistance_keys:
		if str(key).strip_edges().is_empty():
			errors.append("resistance_keys no puede contener claves vacías")
	if resistance_keys.has(id):
		errors.append("resistance_keys no debe repetir el propio id")
	return errors
