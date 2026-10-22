extends Control

const CampaignCatalogSystem = preload("res://scripts/Campaign/CampaignCatalog.gd")
const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const CAMPAIGN_ID: StringName = &"last_bastion"

@onready var chapter_1_button: Button = %Chapter1Button
@onready var chapter_2_button: Button = %Chapter2Button
@onready var chapter_3_button: Button = %Chapter3Button
@onready var play_button: Button = %PlayButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

var selected_mission_id: StringName = &"bastion"

func _ready() -> void:
	chapter_1_button.pressed.connect(_on_chapter_1_pressed)
	chapter_2_button.pressed.connect(_on_chapter_2_pressed)
	chapter_3_button.pressed.connect(_on_chapter_3_pressed)
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		var initial_mission_id := StringName(game_state.selected_mission_id)
		if not _select_mission(initial_mission_id):
			_select_mission(&"bastion")
	_update_selected_mission_style()
	_focus_selected_mission()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	var mission_key = _mission_translation_key(selected_mission_id)
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and not mission_key.is_empty():
		game_state.selected_mission_name = tr(mission_key)

func _apply_language_labels() -> void:
	title_label.text = tr("UI_LEVEL_SELECTION_TITLE")
	chapter_1_button.text = _chapter_button_text(1, "UI_MISSION_BASTION")
	chapter_2_button.text = _chapter_button_text(2, "UI_MISSION_GHAROK")
	chapter_3_button.text = _chapter_button_text(3, "UI_MISSION_TEMPLE")
	play_button.text = tr("UI_PLAY")
	back_button.text = tr("UI_BACK")

func _chapter_button_text(chapter_number: int, mission_key: String) -> String:
	return tr("UI_CHAPTER_MISSION") % [chapter_number, tr(mission_key)]

func _mission_translation_key(mission_id: StringName) -> String:
	match mission_id:
		&"bastion":
			return "UI_MISSION_BASTION"
		&"gharok":
			return "UI_MISSION_GHAROK"
		&"temple":
			return "UI_MISSION_TEMPLE"
	return ""

func _select_mission(mission_id: StringName) -> bool:
	var campaign = CampaignCatalogSystem.get_campaign(CAMPAIGN_ID)
	if campaign == null or not campaign.missions.has(mission_id):
		push_error("Mission '%s' is not part of campaign '%s'." % [mission_id, CAMPAIGN_ID])
		return false
	var mission = CampaignCatalogSystem.get_mission(mission_id)
	if mission == null or mission.scene == null:
		push_error("Mission '%s' has no valid definition or scene." % mission_id)
		return false
	var mission_key = _mission_translation_key(mission_id)
	if mission_key.is_empty():
		push_error("Mission '%s' has no UI translation key." % mission_id)
		return false
	selected_mission_id = mission_id
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.selected_mission_id = String(mission_id)
		game_state.selected_mission_name = tr(mission_key)
	_update_selected_mission_style()
	return true

func _update_selected_mission_style() -> void:
	for button in [chapter_1_button, chapter_2_button, chapter_3_button]:
		button.modulate = Color.WHITE
	match selected_mission_id:
		&"bastion":
			chapter_1_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		&"gharok":
			chapter_2_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		&"temple":
			chapter_3_button.modulate = Color(0.5, 1.0, 0.7, 1.0)

func _focus_selected_mission() -> void:
	match selected_mission_id:
		&"gharok":
			chapter_2_button.grab_focus()
		&"temple":
			chapter_3_button.grab_focus()
		_:
			chapter_1_button.grab_focus()

func _on_chapter_1_pressed() -> void:
	_select_mission(&"bastion")

func _on_chapter_2_pressed() -> void:
	_select_mission(&"gharok")

func _on_chapter_3_pressed() -> void:
	_select_mission(&"temple")

func _on_play_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot start mission: GameState autoload is unavailable.")
		return
	if not CampaignRouterSystem.start_campaign(game_state, CAMPAIGN_ID, selected_mission_id):
		push_error("Cannot start campaign '%s' at mission '%s'." % [CAMPAIGN_ID, selected_mission_id])
		return
	var mission = CampaignRouterSystem.get_current_mission(game_state)
	if mission == null or mission.scene == null:
		push_error("Campaign '%s' has no valid scene for mission '%s'." % [
			CAMPAIGN_ID,
			selected_mission_id,
		])
		return
	game_state.selected_mission_name = tr(_mission_translation_key(selected_mission_id))
	var error = get_tree().change_scene_to_packed(mission.scene)
	if error != OK:
		push_error("Could not load mission '%s': %s" % [selected_mission_id, error_string(error)])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/DifficultySelection.tscn")
