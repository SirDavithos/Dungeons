class_name InventoryItemIcon
extends Control

var item: Dictionary = {}
var source_container: String = ""
var source_index: int = -1

func setup(item_data: Dictionary, container_name: String, item_index: int) -> void:
	item = item_data
	source_container = container_name
	source_index = item_index
	custom_minimum_size = Vector2(74.0, 74.0)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()

func _draw() -> void:
	var icon_color = item.get("icon_color", Color(0.45, 0.45, 0.5))
	draw_style_box(_make_box(Color(0.08, 0.07, 0.09, 0.96), Color(0.45, 0.39, 0.28)), Rect2(Vector2.ZERO, size))
	draw_circle(Vector2(size.x * 0.5, 27.0), 18.0, icon_color)
	var item_name_key = ItemCatalog.get_item_name_translation_key(str(item.get("id", "")))
	var item_name = tr(item_name_key) if not item_name_key.is_empty() else str(item.get("name", tr("UI_ITEM_UNKNOWN")))
	draw_string(ThemeDB.fallback_font, Vector2(6.0, 56.0), item_name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12.0, 11, Color.WHITE)
	var detail = tr("UI_ITEM_WEIGHT_SHORT") % float(item.get("weight", 0.0))
	if int(item.get("max_durability", 0)) > 0:
		detail = tr("UI_ITEM_DURABILITY_SHORT") % [int(item.get("durability", 0)), int(item.get("max_durability", 0))]
	elif item.get("effects", {}).size() > 0:
		detail = tr("UI_CONSUMABLE")
	draw_string(ThemeDB.fallback_font, Vector2(6.0, 70.0), detail, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12.0, 10, Color(0.8, 0.75, 0.65))

func _make_box(background: Color, border: Color) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(1)
	return box

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview = InventoryItemIcon.new()
	preview.setup(item, source_container, source_index)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.8)
	set_drag_preview(preview)
	return {
		"item": item,
		"source_container": source_container,
		"source_index": source_index,
	}
