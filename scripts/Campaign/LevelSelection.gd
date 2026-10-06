extends Control

@onready var chapter_1_button: Button = %Chapter1Button
@onready var chapter_2_button: Button = %Chapter2Button
@onready var chapter_3_button: Button = %Chapter3Button
@onready var play_button: Button = %PlayButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	chapter_1_button.pressed.connect(_on_chapter_1_pressed)
	chapter_2_button.pressed.connect(_on_chapter_2_pressed)
	chapter_3_button.pressed.connect(_on_chapter_3_pressed)
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _on_chapter_1_pressed() -> void:
	print("Capítulo 1 seleccionado")

func _on_chapter_2_pressed() -> void:
	print("Capítulo 2 seleccionado")

func _on_chapter_3_pressed() -> void:
	print("Capítulo 3 seleccionado")

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Game.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/DifficultySelection.tscn")
