extends Control

@onready var add_member_button: Button = %AddMemberButton
@onready var remove_member_button: Button = %RemoveMemberButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	add_member_button.pressed.connect(_on_add_member_pressed)
	remove_member_button.pressed.connect(_on_remove_member_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _on_add_member_pressed() -> void:
	print("Añadir miembro al equipo")

func _on_remove_member_pressed() -> void:
	print("Eliminar miembro del equipo")

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/MissionsBoard.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
