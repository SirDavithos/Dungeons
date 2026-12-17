class_name InventoryItemIcon
extends Control

signal item_activated(source_container: String, item_index: int)

var item: ItemInstance = null
var source_container: String = ""
var source_index: int = -1

func setup(item_data: ItemInstance, container_name: String, item_index: int) -> void:
	item = item_data
	source_container = container_name
	source_index = item_index
	custom_minimum_size = Vector2(74.0, 74.0)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()

func _draw() -> void:
	if item == null:
		return
	draw_style_box(_make_box(Color(0.99, 0.96, 0.89, 0.96), Color(0.55, 0.44, 0.28)), Rect2(Vector2.ZERO, size))
	draw_circle(Vector2(size.x * 0.5, 27.0), 18.0, item.get_icon_color())
	draw_string(ThemeDB.fallback_font, Vector2(6.0, 56.0), item.get_display_name(), HORIZONTAL_ALIGNMENT_CENTER, size.x - 12.0, 11, Color(0.2, 0.12, 0.06))
	var detail = tr("UI_ITEM_WEIGHT_SHORT") % item.get_weight()
	if item.is_pouch():
		detail = tr("UI_POUCH_EMPTY") if item.contained_item == null else item.contained_item.get_display_name()
	elif item.get_max_durability() > 0:
		detail = tr("UI_ITEM_DURABILITY_SHORT") % [item.durability, item.get_max_durability()]
	elif item.get_effect() != null and not item.get_effect().is_empty():
		detail = tr("UI_CONSUMABLE")
	draw_string(ThemeDB.fallback_font, Vector2(6.0, 70.0), detail, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12.0, 10, Color(0.42, 0.32, 0.19))

func _make_box(background: Color, border: Color) -> StyleBoxFlat:
	var box = StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(1)
	return box

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.double_click:
		item_activated.emit(source_container, source_index)
		accept_event()

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null
	var preview = InventoryItemIcon.new()
	preview.setup(item, source_container, source_index)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.8)
	set_drag_preview(preview)
	return {
		"item": item,
		"source_container": source_container,
		"source_index": source_index,
	}
