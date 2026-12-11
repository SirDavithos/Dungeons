class_name EnemyCorpse
extends Node3D

## Cadáver de un enemigo. El anfitrión guarda los objetos reales en `items`; los
## clientes solo tienen los ids para mostrar el botín y piden el intercambio,
## porque el equipo vive en la máquina del anfitrión.

var loot_id: int = 0
var items: Array[ItemInstance] = []
var display_ids: PackedStringArray = []

func setup(color: Color) -> void:
	set_meta("interaction_duration", 0.8)
	set_meta("interaction_label", "UI_ACTION_LOOTING")
	var material := (get_node("Mesh") as MeshInstance3D).material_override as StandardMaterial3D
	material.albedo_color = color

## El padre es el nivel (`Game`), que decide entre intercambio local o petición
## al anfitrión.
func interact(actor: CharacterBody3D) -> void:
	var parent := get_parent()
	if parent != null and parent.has_method("_loot_corpse"):
		parent.call("_loot_corpse", self, actor)
