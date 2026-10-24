class_name StartingKit
extends Resource

## Cofre y equipo inicial de un personaje nuevo. Es contenido editable:
## la tienda, el cofre y el guardado solo leen ids del catálogo.

const DEFAULT_PATH := "res://resources/characters/kits/default_kit.tres"

@export var id: String = ""
@export var item_ids: Array[String] = []
## slot de equipo -> id de objeto (por ejemplo "weapon_1_1": "weapon_sword_short").
@export var equipped: Dictionary = {}

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id del kit está vacío")
	for item_id in item_ids:
		if ItemCatalog.get_definition(item_id) == null:
			errors.append("item_ids referencia '%s', que no existe en el catálogo" % item_id)
	for slot_name in equipped:
		var item_id := str(equipped[slot_name])
		if ItemCatalog.get_definition(item_id) == null:
			errors.append("equipped('%s') referencia '%s', que no existe en el catálogo" % [slot_name, item_id])
	return errors
