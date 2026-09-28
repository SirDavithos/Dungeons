extends Control

@onready var slot_1: Button = %Slot1
@onready var slot_2: Button = %Slot2
@onready var slot_3: Button = %Slot3
@onready var slot_4: Button = %Slot4
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	slot_1.pressed.connect(func(): _on_slot_selected("Personaje 1"))
	slot_2.pressed.connect(func(): _on_slot_selected("Personaje 2"))
	slot_3.pressed.connect(func(): _on_slot_selected("Personaje 3"))
	slot_4.pressed.connect(func(): _on_slot_selected("Personaje 4"))
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _on_slot_selected(character_name: String) -> void:
	print("Seleccionado: %s" % character_name)
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_create_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterCreation.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")
