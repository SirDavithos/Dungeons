class_name InventorySlotControl
extends Control

signal item_dropped(slot_name: String, drag_data: Dictionary)

var slot_name: String = ""
var slot_label: String = ""
var item: ItemInstance = null
var accepts_item: Callable

func setup(new_slot_name: String, new_slot_label: String, current_item: ItemInstance, validator: Callable) -> void:
	slot_name = new_slot_name
	slot_label = new_slot_label
	item = current_item
	accepts_item = validator
	custom_minimum_size = Vector2(150.0, 56.0)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _draw() -> void:
	var border = Color(0.7, 0.58, 0.3) if item != null else Color(0.55, 0.45, 0.32)
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.99, 0.96, 0.89, 0.96)
	box.border_color = border
	box.set_border_width_all(1)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	draw_string(ThemeDB.fallback_font, Vector2(8.0, 18.0), _localized_slot_label(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 12, Color(0.3, 0.2, 0.11))
	if item == null:
		draw_string(ThemeDB.fallback_font, Vector2(8.0, 40.0), tr("UI_DRAG_ITEM_HERE"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16.0, 12, Color(0.42, 0.33, 0.21))
	else:
		draw_circle(Vector2(20.0, 40.0), 11.0, item.get_icon_color())
		draw_string(ThemeDB.fallback_font, Vector2(38.0, 44.0), item.get_display_name(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44.0, 11, Color(0.2, 0.12, 0.06))
		if item.is_pouch():
			var content_name := tr("UI_POUCH_EMPTY") if item.contained_item == null else item.contained_item.get_display_name()
			draw_string(ThemeDB.fallback_font, Vector2(38.0, 54.0), content_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 44.0, 9, Color(0.42, 0.32, 0.19))
		elif item.get_max_durability() > 0:
			draw_string(ThemeDB.fallback_font, Vector2(38.0, 54.0), tr("UI_ITEM_DURABILITY_SHORT") % [item.durability, item.get_max_durability()], HORIZONTAL_ALIGNMENT_LEFT, size.x - 44.0, 9, Color(0.42, 0.32, 0.19))

func _localized_slot_label() -> String:
	var slot_translation_keys: Dictionary = {
		"head": "UI_EQUIPMENT_SLOT_HEAD",
		"body": "UI_EQUIPMENT_SLOT_BODY",
		"arms": "UI_EQUIPMENT_SLOT_ARMS",
		"boots": "UI_EQUIPMENT_SLOT_BOOTS",
		"weapon_1_1": "UI_EQUIPMENT_SLOT_WEAPON_BELT",
		"weapon_1_2": "UI_EQUIPMENT_SLOT_WEAPON_BELT",
		"weapon_2_1": "UI_EQUIPMENT_SLOT_WEAPON_BACK",
		"weapon_2_2": "UI_EQUIPMENT_SLOT_WEAPON_BACK",
		"belt_1": "UI_EQUIPMENT_SLOT_BELT",
		"belt_2": "UI_EQUIPMENT_SLOT_BELT",
		"belt_3": "UI_EQUIPMENT_SLOT_BELT",
		"necklace": "UI_EQUIPMENT_SLOT_NECK",
		"ring_1": "UI_EQUIPMENT_SLOT_FINGER",
		"ring_2": "UI_EQUIPMENT_SLOT_FINGER",
	}
	if slot_translation_keys.has(slot_name):
		return tr(slot_translation_keys[slot_name])
	return slot_label

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("item") is ItemInstance and accepts_item.is_valid() and accepts_item.call(data["item"], slot_name)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null:
		return null
	var preview = InventorySlotControl.new()
	preview.setup(slot_name, slot_label, item, accepts_item)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.8)
	set_drag_preview(preview)
	return {"item": item, "source_container": "equipped", "source_index": slot_name}

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _can_drop_data(Vector2.ZERO, data):
		item_dropped.emit(slot_name, data)
