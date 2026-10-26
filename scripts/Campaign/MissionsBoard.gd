extends Control

## Tablero de campañas: cada campaña se muestra como un anuncio de pergamino.
## Al abrir uno, el pergamino se despliega y permite elegir nivel (números
## romanos) y dificultad (sellos). La campaña, el nivel y la dificultad se
## guardan en `GameState`; el lobby es quien arranca la partida.

const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const DifficultyCatalogSystem = preload("res://scripts/Campaign/DifficultyCatalog.gd")
const DifficultySealControl = preload("res://scripts/UI/DifficultySeal.gd")
const LOBBY_SCENE_PATH: String = "res://scenes/Campaign/Lobby.tscn"

const PARCHMENT_TEXT_COLOR: Color = Color(0.2, 0.12, 0.06, 1.0)
const PARCHMENT_MUTED_COLOR: Color = Color(0.36, 0.26, 0.15, 1.0)
const PARCHMENT_LIGHT: Color = Color(0.85, 0.76, 0.58, 1.0)
const PARCHMENT_HOVER: Color = Color(0.91, 0.83, 0.65, 1.0)
const PARCHMENT_PRESSED: Color = Color(0.78, 0.68, 0.49, 1.0)
const PARCHMENT_BORDER: Color = Color(0.4, 0.28, 0.15, 1.0)
const PARCHMENT_BORDER_HOVER: Color = Color(0.62, 0.45, 0.2, 1.0)
const FOCUS_COLOR: Color = Color(0.95, 0.78, 0.35, 1.0)
const ROMAN_VALUES: Array[int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
const ROMAN_SYMBOLS: Array[String] = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]

@onready var board_layer: Control = %BoardLayer
@onready var title_label: Label = %TitleLabel
@onready var hint_label: Label = %HintLabel
@onready var campaign_grid: GridContainer = %CampaignGrid
@onready var back_button: Button = %BackButton
@onready var dimmer: ColorRect = %Dimmer
@onready var detail_layer: Control = %DetailLayer
@onready var parchment: PanelContainer = %Parchment
@onready var campaign_title_label: Label = %CampaignTitle
@onready var campaign_description_label: Label = %CampaignDescription
@onready var reward_label: Label = %RewardLabel
@onready var levels_title_label: Label = %LevelsTitle
@onready var levels_row: HBoxContainer = %LevelsRow
@onready var level_name_label: Label = %LevelName
@onready var difficulty_title_label: Label = %DifficultyTitle
@onready var difficulty_row: HBoxContainer = %DifficultyRow
@onready var detail_back_button: Button = %DetailBackButton
@onready var confirm_button: Button = %ConfirmButton

var _campaigns: Array[CampaignDefinition] = []
var _selected_campaign: CampaignDefinition = null
var _selected_mission_index: int = 0
var _selected_difficulty_index: int = 0
var _difficulties: Array[DifficultyDefinition] = []
var _level_buttons: Array[Button] = []
var _difficulty_entries: Array[Dictionary] = []


func _ready() -> void:
	_apply_language_labels()
	_style_parchment_button(back_button)
	_style_parchment_button(detail_back_button)
	_style_parchment_button(confirm_button)
	_rebuild_campaign_cards()
	back_button.pressed.connect(_on_back_pressed)
	detail_back_button.pressed.connect(_on_detail_back_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_focus_saved_campaign_card()


func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	_rebuild_campaign_cards()
	if detail_layer.visible:
		_refresh_detail()


func _apply_language_labels() -> void:
	title_label.text = tr("UI_CAMPAIGN_BOARD")
	hint_label.text = tr("UI_CAMPAIGN_BOARD_HINT")
	back_button.text = tr("UI_BACK")
	levels_title_label.text = tr("UI_CAMPAIGN_LEVELS")
	difficulty_title_label.text = tr("UI_DIFFICULTY_TITLE")
	detail_back_button.text = tr("UI_BACK")
	confirm_button.text = tr("UI_CAMPAIGN_CONFIRM")


func _rebuild_campaign_cards() -> void:
	for child in campaign_grid.get_children():
		campaign_grid.remove_child(child)
		child.queue_free()
	_campaigns = CampaignCatalogSystem.get_campaigns()
	if _campaigns.is_empty():
		var empty_label := Label.new()
		empty_label.text = tr("UI_NO_CAMPAIGNS")
		empty_label.custom_minimum_size = Vector2(0, 80)
		empty_label.add_theme_font_size_override("font_size", 20)
		empty_label.add_theme_color_override("font_color", Color(0.72, 0.65, 0.53, 1))
		campaign_grid.add_child(empty_label)
		return
	for campaign in _campaigns:
		campaign_grid.add_child(_build_campaign_card(campaign))
	if detail_layer.visible:
		_set_board_focus_enabled(false)


func _build_campaign_card(campaign: CampaignDefinition) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(250, 200)
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.set_meta("campaign_id", campaign.id)
	_style_campaign_card(card)

	var pin := Panel.new()
	pin.set_anchors_preset(Control.PRESET_CENTER_TOP)
	pin.offset_left = -7.0
	pin.offset_top = -7.0
	pin.offset_right = 7.0
	pin.offset_bottom = 7.0
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pin_style := StyleBoxFlat.new()
	pin_style.bg_color = Color(0.35, 0.27, 0.16, 1)
	pin_style.border_color = Color(0.16, 0.11, 0.07, 1)
	pin_style.set_border_width_all(1)
	pin_style.set_corner_radius_all(7)
	pin.add_theme_stylebox_override("panel", pin_style)
	card.add_child(pin)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var name_label := Label.new()
	name_label.text = CampaignCatalogSystem.campaign_name(campaign)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_color_override("font_color", PARCHMENT_TEXT_COLOR)
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)

	var description_label := Label.new()
	description_label.text = CampaignCatalogSystem.campaign_description(campaign)
	description_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description_label.add_theme_color_override("font_color", PARCHMENT_MUTED_COLOR)
	description_label.add_theme_font_size_override("font_size", 14)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.max_lines_visible = 4
	description_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(description_label)

	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var count_label := Label.new()
	count_label.text = tr("UI_CAMPAIGN_LEVEL_COUNT") % campaign.missions.size()
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_label.add_theme_color_override("font_color", PARCHMENT_MUTED_COLOR)
	count_label.add_theme_font_size_override("font_size", 13)
	box.add_child(count_label)

	card.pressed.connect(_open_campaign.bind(campaign))
	return card


func _open_campaign(campaign: CampaignDefinition) -> void:
	if campaign == null or campaign.missions.is_empty():
		return
	_selected_campaign = campaign
	_selected_mission_index = _find_mission_index(campaign)
	_difficulties = DifficultyCatalogSystem.get_difficulties()
	_selected_difficulty_index = _find_difficulty_index()
	_refresh_detail()
	_show_detail()


func _refresh_detail() -> void:
	if _selected_campaign == null:
		return
	campaign_title_label.text = CampaignCatalogSystem.campaign_name(_selected_campaign)
	campaign_description_label.text = CampaignCatalogSystem.campaign_description(_selected_campaign)
	reward_label.text = tr("UI_CAMPAIGN_REWARD") % _selected_campaign.completion_reward_gold
	reward_label.visible = _selected_campaign.completion_reward_gold > 0
	_rebuild_levels()
	_rebuild_difficulties()


func _rebuild_levels() -> void:
	for child in levels_row.get_children():
		levels_row.remove_child(child)
		child.queue_free()
	_level_buttons.clear()
	for index in range(_selected_campaign.missions.size()):
		var mission := CampaignCatalogSystem.get_mission(_selected_campaign.missions[index])
		var button := Button.new()
		button.custom_minimum_size = Vector2(64, 64)
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.text = _to_roman(index + 1)
		button.tooltip_text = CampaignCatalogSystem.mission_name(mission)
		button.pressed.connect(_select_level.bind(index))
		_style_level_button(button, index == _selected_mission_index)
		levels_row.add_child(button)
		_level_buttons.append(button)
	_update_level_name()


func _rebuild_difficulties() -> void:
	for child in difficulty_row.get_children():
		difficulty_row.remove_child(child)
		child.queue_free()
	_difficulty_entries.clear()
	var selected := _selected_difficulty()
	for index in range(_difficulties.size()):
		var difficulty := _difficulties[index]
		var entry := VBoxContainer.new()
		entry.custom_minimum_size = Vector2(96, 0)
		entry.add_theme_constant_override("separation", 4)

		var button := Button.new()
		button.custom_minimum_size = Vector2(64, 64)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.tooltip_text = DifficultyCatalogSystem.difficulty_name(difficulty)
		button.pressed.connect(_select_difficulty.bind(index))
		_style_seal_button(button)

		var seal: DifficultySeal = DifficultySealControl.new()
		seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		seal.filled = selected != null and difficulty.seal_count <= selected.seal_count
		seal.highlighted = selected != null and difficulty.id == selected.id
		button.add_child(seal)
		entry.add_child(button)

		var label := Label.new()
		label.text = DifficultyCatalogSystem.difficulty_name(difficulty)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override(
			"font_color",
			PARCHMENT_TEXT_COLOR if seal.highlighted else PARCHMENT_MUTED_COLOR
		)
		entry.add_child(label)

		difficulty_row.add_child(entry)
		_difficulty_entries.append({"difficulty": difficulty, "seal": seal, "label": label})


func _select_level(index: int) -> void:
	if _selected_campaign == null or index < 0 or index >= _selected_campaign.missions.size():
		return
	_selected_mission_index = index
	for button_index in range(_level_buttons.size()):
		_style_level_button(_level_buttons[button_index], button_index == _selected_mission_index)
	_update_level_name()


func _select_difficulty(index: int) -> void:
	if index < 0 or index >= _difficulties.size():
		return
	_selected_difficulty_index = index
	_update_difficulty_styles()


func _update_level_name() -> void:
	if _selected_campaign == null or _selected_campaign.missions.is_empty():
		level_name_label.text = ""
		return
	var mission := CampaignCatalogSystem.get_mission(
		_selected_campaign.missions[clampi(_selected_mission_index, 0, _selected_campaign.missions.size() - 1)]
	)
	level_name_label.text = CampaignCatalogSystem.mission_name(mission)


func _update_difficulty_styles() -> void:
	var selected := _selected_difficulty()
	for entry in _difficulty_entries:
		var difficulty: DifficultyDefinition = entry["difficulty"]
		var seal: DifficultySeal = entry["seal"]
		var label: Label = entry["label"]
		seal.filled = selected != null and difficulty.seal_count <= selected.seal_count
		seal.highlighted = selected != null and difficulty.id == selected.id
		label.add_theme_color_override(
			"font_color",
			PARCHMENT_TEXT_COLOR if seal.highlighted else PARCHMENT_MUTED_COLOR
		)


func _selected_difficulty() -> DifficultyDefinition:
	if _difficulties.is_empty():
		return null
	return _difficulties[clampi(_selected_difficulty_index, 0, _difficulties.size() - 1)]


func _find_mission_index(campaign: CampaignDefinition) -> int:
	var game_state := _game_state()
	if game_state == null:
		return 0
	var index := campaign.missions.find(StringName(str(game_state.selected_mission_id)))
	return index if index >= 0 else 0


func _find_difficulty_index() -> int:
	var game_state := _game_state()
	if game_state == null or _difficulties.is_empty():
		return 0
	var difficulty_id := DifficultyCatalogSystem.normalize_id(str(game_state.selected_difficulty_id))
	for index in range(_difficulties.size()):
		if String(_difficulties[index].id) == difficulty_id:
			return index
	return 0


func _show_detail() -> void:
	dimmer.visible = true
	detail_layer.visible = true
	detail_layer.modulate.a = 0.0
	board_layer.modulate.a = 0.35
	_set_board_focus_enabled(false)
	parchment.pivot_offset = parchment.custom_minimum_size * 0.5
	parchment.scale = Vector2(0.82, 0.82)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(detail_layer, "modulate:a", 1.0, 0.18)
	tween.tween_property(parchment, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	confirm_button.grab_focus()


func _hide_detail() -> void:
	detail_layer.visible = false
	dimmer.visible = false
	board_layer.modulate.a = 1.0
	detail_layer.modulate.a = 1.0
	parchment.scale = Vector2.ONE
	_set_board_focus_enabled(true)
	_focus_selected_card()


func _set_board_focus_enabled(enabled: bool) -> void:
	var target_focus_mode := Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	back_button.focus_mode = target_focus_mode
	for child in campaign_grid.get_children():
		var card := child as Button
		if card != null:
			card.focus_mode = target_focus_mode


func _focus_first_card() -> void:
	if _campaigns.is_empty():
		back_button.grab_focus()
		return
	var first := campaign_grid.get_child(0) as Button
	if first != null:
		first.grab_focus()
	else:
		back_button.grab_focus()


func _focus_saved_campaign_card() -> void:
	var game_state := _game_state()
	if game_state != null:
		var saved_id := StringName(str(game_state.selected_campaign_id))
		for child in campaign_grid.get_children():
			var card := child as Button
			if card != null and StringName(card.get_meta("campaign_id", &"")) == saved_id:
				card.grab_focus()
				return
	_focus_first_card()


func _focus_selected_card() -> void:
	if _selected_campaign != null:
		for child in campaign_grid.get_children():
			var card := child as Button
			if card != null and StringName(card.get_meta("campaign_id", &"")) == _selected_campaign.id:
				card.grab_focus()
				return
	_focus_first_card()


func _on_confirm_pressed() -> void:
	if _selected_campaign == null or _selected_campaign.missions.is_empty():
		return
	var mission_id: StringName = _selected_campaign.missions[clampi(
		_selected_mission_index, 0, _selected_campaign.missions.size() - 1
	)]
	var mission := CampaignCatalogSystem.get_mission(mission_id)
	if mission == null or mission.scene == null:
		push_error("MissionsBoard: la misión '%s' no tiene definición o escena." % mission_id)
		return
	var difficulty := _selected_difficulty()
	var game_state := _game_state()
	if game_state != null:
		game_state.selected_campaign_id = _selected_campaign.id
		game_state.selected_mission_id = String(mission_id)
		game_state.selected_mission_name = CampaignCatalogSystem.mission_name(mission)
		if difficulty != null:
			game_state.selected_difficulty_id = String(difficulty.id)
		game_state.save_game_progress()
	get_tree().change_scene_to_file(LOBBY_SCENE_PATH)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if detail_layer.visible:
		_on_detail_back_pressed()
	else:
		_on_back_pressed()


func _on_detail_back_pressed() -> void:
	_hide_detail()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(LOBBY_SCENE_PATH)


func _game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _style_campaign_card(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _parchment_style(PARCHMENT_LIGHT, PARCHMENT_BORDER, 2, true))
	button.add_theme_stylebox_override("hover", _parchment_style(PARCHMENT_HOVER, PARCHMENT_BORDER_HOVER, 2, true))
	button.add_theme_stylebox_override("pressed", _parchment_style(PARCHMENT_PRESSED, PARCHMENT_BORDER_HOVER, 2, false))
	button.add_theme_stylebox_override("disabled", _parchment_style(PARCHMENT_LIGHT, PARCHMENT_BORDER, 1, false))
	button.add_theme_stylebox_override("focus", _focus_style())


func _style_level_button(button: Button, selected: bool) -> void:
	var background := Color(0.7, 0.57, 0.36, 1.0) if selected else PARCHMENT_LIGHT
	var border := PARCHMENT_BORDER_HOVER if selected else PARCHMENT_BORDER
	button.add_theme_stylebox_override("normal", _parchment_style(background, border, 2 if selected else 1, false))
	button.add_theme_stylebox_override("hover", _parchment_style(PARCHMENT_HOVER, PARCHMENT_BORDER_HOVER, 2, false))
	button.add_theme_stylebox_override("pressed", _parchment_style(PARCHMENT_PRESSED, PARCHMENT_BORDER_HOVER, 2, false))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.add_theme_color_override("font_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_focus_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_pressed_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_font_size_override("font_size", 26)


func _style_parchment_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _parchment_style(Color(0.74, 0.63, 0.44, 1.0), PARCHMENT_BORDER, 2, false))
	button.add_theme_stylebox_override("hover", _parchment_style(PARCHMENT_HOVER, PARCHMENT_BORDER_HOVER, 2, false))
	button.add_theme_stylebox_override("pressed", _parchment_style(PARCHMENT_PRESSED, PARCHMENT_BORDER_HOVER, 2, false))
	button.add_theme_stylebox_override("focus", _focus_style())
	button.add_theme_color_override("font_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_focus_color", PARCHMENT_TEXT_COLOR)
	button.add_theme_color_override("font_pressed_color", PARCHMENT_TEXT_COLOR)


func _style_seal_button(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", _focus_style())


func _parchment_style(background: Color, border: Color, border_width: int, shadow: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(3)
	if shadow:
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 10
	return style


func _focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = FOCUS_COLOR
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style


static func _to_roman(number: int) -> String:
	if number <= 0:
		return ""
	var result := ""
	var remaining := number
	for index in range(ROMAN_VALUES.size()):
		while remaining >= ROMAN_VALUES[index]:
			result += ROMAN_SYMBOLS[index]
			remaining -= ROMAN_VALUES[index]
	return result
