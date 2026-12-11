class_name GroundWeapon
extends Node3D

## Arma o escudo caído en el suelo. El anfitrión guarda el `ItemInstance` real;
## los clientes solo tienen el id para mostrar el objeto y piden el intercambio,
## igual que con el cadáver (`EnemyCorpse`).

var loot_id: int = 0
var item: ItemInstance = null
var display_ids: PackedStringArray = []

func setup(item_id: String) -> void:
	set_meta("interaction_duration", 0.3)
	set_meta("interaction_label", "UI_ACTION_SWAP_WEAPON")
	set_display_items(PackedStringArray([item_id]) if not item_id.is_empty() else PackedStringArray())

## El cliente no tiene la instancia: el color y la forma salen del catálogo.
func set_display_items(item_ids: PackedStringArray) -> void:
	display_ids = item_ids
	var definition := ItemCatalog.get_definition(display_ids[0]) if not display_ids.is_empty() else null
	if definition == null:
		return
	var mesh_instance := get_node("Mesh") as MeshInstance3D
	var box := mesh_instance.mesh as BoxMesh
	var material := mesh_instance.material_override as StandardMaterial3D
	var flat := definition.item_type == ItemDefinition.TYPE_SHIELD
	box.size = Vector3(0.62, 0.09, 0.62) if flat else Vector3(0.16, 0.09, 0.7)
	material.albedo_color = definition.icon_color
	material.emission = definition.icon_color

## El padre es el nivel (`Game`), que decide entre intercambio local o petición
## al anfitrión.
func interact(actor: CharacterBody3D) -> void:
	var parent := get_parent()
	if parent != null and parent.has_method("_take_ground_weapon"):
		parent.call("_take_ground_weapon", self, actor)
