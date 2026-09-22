extends Control

@onready var room_list: VBoxContainer = %RoomList
@onready var empty_label: Label = %EmptyLabel
@onready var status_label: Label = %StatusLabel
@onready var refresh_button: Button = %RefreshButton
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton

func _ready() -> void:
	refresh_button.pressed.connect(_on_refresh_pressed)
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)
	RoomManager.rooms_changed.connect(_refresh_rooms)
	_refresh_rooms()
	refresh_button.grab_focus()

func _refresh_rooms() -> void:
	for child in room_list.get_children():
		child.queue_free()

	var available_rooms = RoomManager.get_rooms()
	empty_label.visible = available_rooms.is_empty()
	for room in available_rooms:
		_add_room_row(room)
	status_label.text = "%d sala(s) disponible(s)" % available_rooms.size()

func _add_room_row(room: Dictionary) -> void:
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 58)
	row.add_theme_constant_override("separation", 16)

	var room_label = Label.new()
	room_label.text = "%s\nAnfitrion: %s" % [room["name"], room["host"]]
	room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(room_label)

	var players_label = Label.new()
	players_label.text = "%d/%d" % [room["players"], room["max_players"]]
	players_label.custom_minimum_size = Vector2(58, 0)
	players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	players_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(players_label)

	var join_button = Button.new()
	join_button.text = "Llena" if int(room["players"]) >= int(room["max_players"]) else "Unirse"
	join_button.custom_minimum_size = Vector2(120, 48)
	join_button.disabled = int(room["players"]) >= int(room["max_players"])
	join_button.pressed.connect(func(): _on_join_pressed(str(room["id"])))
	row.add_child(join_button)
	room_list.add_child(row)

func _on_join_pressed(room_id: String) -> void:
	if not RoomManager.join_room(room_id):
		status_label.text = "La sala esta llena o ya no existe."
		_refresh_rooms()
		return
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_refresh_pressed() -> void:
	_refresh_rooms()
	status_label.text = "Lista actualizada"

func _on_create_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/RoomCreation.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
