class_name InventoryDropArea
extends PanelContainer

signal item_dropped(drag_data: Dictionary)

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and str(data.get("source_container", "")) == "equipped"

func _drop_data(_position: Vector2, data: Variant) -> void:
	if _can_drop_data(Vector2.ZERO, data):
		item_dropped.emit(data)