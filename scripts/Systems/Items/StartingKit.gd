class_name StartingKit
extends Resource

## Cofre y equipo inicial de un personaje nuevo. Es contenido editable:
## la tienda, el cofre y el guardado solo leen ids del catálogo.

const DEFAULT_PATH := "res://resources/characters/kits/default_kit.tres"

@export var id: String = ""
@export var item_ids: Array[String] = []
## slot de equipo -> id de objeto (por ejemplo "weapon_1_1": "weapon_sword_short").
@export var equipped: Dictionary = {}
## slot de faltiquera equipada -> id del consumible cargado (por ejemplo "belt_1": "consumable_bandage").
@export var pouch_contents: Dictionary = {}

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
	for slot_name in pouch_contents:
		if not equipped.has(slot_name) or not str(slot_name).begins_with("belt"):
			errors.append("pouch_contents('%s') no apunta a una faltiquera equipada" % slot_name)
		var item_id := str(pouch_contents[slot_name])
		if ItemCatalog.get_definition(item_id) == null:
			errors.append("pouch_contents('%s') referencia '%s', que no existe en el catálogo" % [slot_name, item_id])
	return errors
