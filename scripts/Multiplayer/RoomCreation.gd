extends Control

@onready var room_name_edit: LineEdit = %RoomNameEdit
@onready var player_count_option: OptionButton = %PlayerCountOption
@onready var status_label: Label = %StatusLabel
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	player_count_option.add_item("2 jugadores", 2)
	player_count_option.add_item("3 jugadores", 3)
	player_count_option.add_item("4 jugadores", 4)
	player_count_option.select(2)
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)
	room_name_edit.grab_focus()

func _on_create_pressed() -> void:
	var room_name = room_name_edit.text.strip_edges()
	if room_name.is_empty():
		status_label.text = "Escribe un nombre para la sala."
		room_name_edit.grab_focus()
		return

	var max_players = int(player_count_option.get_selected_id())
	RoomManager.create_room(room_name, max_players)
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
