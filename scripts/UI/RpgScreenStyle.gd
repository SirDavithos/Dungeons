class_name RpgScreenStyle
extends RefCounted

const CurrencySystem = preload("res://scripts/Systems/CurrencySystem.gd")

static func panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.98, 0.94, 0.85, 0.97)
	style.border_color = Color(0.5, 0.38, 0.22, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

static func style_nav_button(button: Button) -> Button:
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	_apply_button_colors(button)
	return button

static func style_button(button: Button) -> Button:
	button.custom_minimum_size = Vector2(0.0, 40.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	_apply_button_colors(button)
	return button

static func style_tab_bar(tab_bar: TabBar) -> TabBar:
	tab_bar.add_theme_font_size_override("font_size", 15)
	tab_bar.add_theme_color_override("font_unselected_color", Color(0.36, 0.27, 0.16, 1.0))
	tab_bar.add_theme_color_override("font_selected_color", Color(0.16, 0.1, 0.05, 1.0))
	tab_bar.add_theme_color_override("font_hovered_color", Color(0.16, 0.1, 0.05, 1.0))
	tab_bar.add_theme_stylebox_override("tab_unselected", _tab_style(Color(0.93, 0.85, 0.66), Color(0.5, 0.38, 0.22)))
	tab_bar.add_theme_stylebox_override("tab_selected", _tab_style(Color(0.87, 0.74, 0.53), Color(0.6, 0.42, 0.16)))
	tab_bar.add_theme_stylebox_override("tab_hovered", _tab_style(Color(0.9, 0.8, 0.6), Color(0.55, 0.4, 0.18)))
	tab_bar.add_theme_stylebox_override("tab_focus", _tab_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.6, 0.42, 0.16)))
	return tab_bar

static func _tab_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := _button_style(background, border)
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style

static func _apply_button_colors(button: Button) -> void:
	button.add_theme_color_override("font_color", Color(0.23, 0.14, 0.08))
	button.add_theme_color_override("font_hover_color", Color(0.16, 0.1, 0.05))
	button.add_theme_color_override("font_focus_color", Color(0.16, 0.1, 0.05))
	button.add_theme_stylebox_override("normal", _button_style(Color(0.93, 0.85, 0.66), Color(0.5, 0.38, 0.22)))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.9, 0.8, 0.6), Color(0.55, 0.4, 0.18)))
	button.add_theme_stylebox_override("focus", _button_style(Color(0.9, 0.8, 0.6), Color(0.6, 0.42, 0.16)))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.84, 0.7, 0.48), Color(0.6, 0.42, 0.16)))

static func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style

static func get_selected_character() -> Dictionary:
	var root = Engine.get_main_loop().root
	var game_state = root.get_node_or_null("GameState")
	var manager = root.get_node_or_null("CharacterManager")
	if game_state == null or manager == null:
		return {}
	var selected_slot = int(game_state.selected_character_slot)
	if selected_slot >= 0:
		var selected = manager.get_character(selected_slot)
		if selected != null:
			return selected
	return {}

## Slot que están administrando las pantallas de personaje, inventario, tienda y
## talentos: el bot elegido en el lobby o, si no hay ninguno, el personaje jugable.
static func get_managed_character_slot() -> int:
	var root = Engine.get_main_loop().root
	var game_state = root.get_node_or_null("GameState")
	if game_state == null:
		return -1
	var managed_slot = int(game_state.managed_character_slot)
	if managed_slot >= 0:
		return managed_slot
	return int(game_state.selected_character_slot)

static func get_managed_character() -> Dictionary:
	var root = Engine.get_main_loop().root
	var manager = root.get_node_or_null("CharacterManager")
	if manager == null:
		return {}
	var managed_slot = get_managed_character_slot()
	if managed_slot < 0:
		return {}
	var character = manager.get_character(managed_slot)
	if character is Dictionary:
		return character
	return {}

static func is_managing_other_character() -> bool:
	var root = Engine.get_main_loop().root
	var game_state = root.get_node_or_null("GameState")
	if game_state == null:
		return false
	return int(game_state.managed_character_slot) >= 0

static func gold_text() -> String:
	var data = get_managed_character()
	return CurrencySystem.format_balance(data)
