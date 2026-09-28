extends Control

@onready var campaign_button: Button = %CampaignButton
@onready var survival_button: Button = %SurvivalButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	campaign_button.pressed.connect(_on_campaign_pressed)
	survival_button.pressed.connect(_on_survival_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)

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
