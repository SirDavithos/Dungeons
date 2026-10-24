class_name ShopStock
extends Resource

## Qué vende una tienda, en orden. Los precios y las estadísticas pertenecen a
## cada `ItemDefinition`; aquí solo se elige el surtido.

@export var id: String = ""
@export var item_ids: Array[String] = []

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.strip_edges().is_empty():
		errors.append("el id del surtido está vacío")
	for item_id in item_ids:
		var definition := ItemCatalog.get_definition(item_id)
		if definition == null:
			errors.append("item_ids referencia '%s', que no existe en el catálogo" % item_id)
		elif not definition.is_equippable() and definition.item_type != ItemDefinition.TYPE_BANDAGE and definition.item_type != ItemDefinition.TYPE_POTION and definition.item_type != ItemDefinition.TYPE_SCROLL:
			errors.append("'%s' no se puede comprar ni usar" % item_id)
	return errors
