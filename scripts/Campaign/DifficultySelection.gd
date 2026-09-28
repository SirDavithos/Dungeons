extends Control

@onready var easy_button: Button = %EasyButton
@onready var normal_button: Button = %NormalButton
@onready var hard_button: Button = %HardButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	easy_button.pressed.connect(_on_easy_pressed)
	normal_button.pressed.connect(_on_normal_pressed)
	hard_button.pressed.connect(_on_hard_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _on_easy_pressed() -> void:
	print("Dificultad: Fácil")

func _on_normal_pressed() -> void:
	print("Dificultad: Normal")

func _on_hard_pressed() -> void:
	print("Dificultad: Difícil")

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/LevelSelection.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/CampaignMode.tscn")
