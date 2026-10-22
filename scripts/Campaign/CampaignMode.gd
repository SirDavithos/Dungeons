extends Control

@onready var campaign_button: Button = %CampaignButton
@onready var survival_button: Button = %SurvivalButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

func _ready() -> void:
	campaign_button.pressed.connect(_on_campaign_pressed)
	survival_button.pressed.connect(_on_survival_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	campaign_button.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_CAMPAIGN_MODE_TITLE")
	campaign_button.text = tr("UI_CAMPAIGN")
	survival_button.text = tr("UI_SURVIVAL")
	continue_button.text = tr("UI_CONTINUE")
	back_button.text = tr("UI_BACK")

func _on_campaign_pressed() -> void:
	print("Modo: Campaña")

func _on_survival_pressed() -> void:
	print("Modo: Supervivencia")

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/DifficultySelection.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/MissionsBoard.tscn")
