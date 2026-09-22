extends Control

@onready var create_button: Button = %CreateButton
@onready var join_button: Button = %JoinButton
@onready var friends_button: Button = %FriendsButton
@onready var back_button: Button = %BackButton
@onready var friends_dialog: AcceptDialog = %FriendsDialog

func _ready() -> void:
	create_button.pressed.connect(_on_create_pressed)
	join_button.pressed.connect(_on_join_pressed)
	friends_button.pressed.connect(_on_friends_pressed)
	back_button.pressed.connect(_on_back_pressed)
	create_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_create_pressed() -> void:
	GameState.current_mode = "multiplayer"
	get_tree().change_scene_to_file("res://scenes/Multiplayer/RoomCreation.tscn")

func _on_join_pressed() -> void:
	GameState.current_mode = "multiplayer"
	get_tree().change_scene_to_file("res://scenes/Multiplayer/RoomBrowser.tscn")

func _on_friends_pressed() -> void:
	friends_dialog.popup_centered()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
