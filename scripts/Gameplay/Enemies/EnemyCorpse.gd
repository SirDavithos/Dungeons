class_name EnemyCorpse
extends Node3D

## Cadáver saqueable de un enemigo común. El anfitrión guarda los objetos
## reales en `items`; los clientes solo tienen el visual y piden el saqueo,
## porque el cofre es local y el anfitrión es el dueño del botín.

var corpse_id: int = 0
var items: Array[ItemInstance] = []

func _ready() -> void:
	add_to_group("hold_interactables")
	add_to_group("enemy_corpses")

func setup(color: Color) -> void:
	set_meta("interaction_duration", 0.8)
	set_meta("interaction_label", "UI_ACTION_LOOTING")
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.35, 0.9)
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	add_child(mesh_instance)

## El padre es el nivel (`Game`), que decide entre saqueo local o petición al
## anfitrión.
func interact(actor: CharacterBody3D) -> void:
	var parent := get_parent()
	if parent != null and parent.has_method("_loot_corpse"):
		parent.call("_loot_corpse", self, actor)
