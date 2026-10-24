class_name InventoryDropArea
extends PanelContainer

signal item_dropped(drag_data: Dictionary)

var accepted_sources: Array[String] = ["equipped"]

func setup(sources: Array) -> void:
	accepted_sources.clear()
	for source in sources:
		accepted_sources.append(str(source))

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	return str(data.get("source_container", "")) in accepted_sources

func _drop_data(_position: Vector2, data: Variant) -> void:
	if _can_drop_data(Vector2.ZERO, data):
		item_dropped.emit(data)
