extends Control

@onready var room_name_edit: LineEdit = %RoomNameEdit
@onready var player_count_option: OptionButton = %PlayerCountOption
@onready var status_label: Label = %StatusLabel
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton
@onready var port_spin_box: SpinBox = %PortSpinBox
@onready var title_label: Label = $"Content/Center/Panel/Margin/VBox/Title"
@onready var subtitle_label: Label = $"Content/Center/Panel/Margin/VBox/Subtitle"
@onready var name_label: Label = $"Content/Center/Panel/Margin/VBox/NameLabel"
@onready var player_count_label: Label = $"Content/Center/Panel/Margin/VBox/PlayerCountLabel"
@onready var port_label: Label = $"Content/Center/Panel/Margin/VBox/PortLabel"

func _ready() -> void:
	player_count_option.add_item(tr("UI_PLAYERS_COUNT") % 2, 2)
	player_count_option.add_item(tr("UI_PLAYERS_COUNT") % 3, 3)
	player_count_option.add_item(tr("UI_PLAYERS_COUNT") % 4, 4)
	player_count_option.select(2)
	title_label.text = tr("UI_CREATE_LAN_ROOM")
	subtitle_label.text = tr("UI_CREATE_LAN_ROOM_SUBTITLE")
	name_label.text = tr("UI_ROOM_NAME")
	player_count_label.text = tr("UI_GROUP_SIZE")
	port_label.text = tr("UI_ROOM_PORT")
	room_name_edit.placeholder_text = tr("UI_ROOM_NAME_PLACEHOLDER")
	port_spin_box.value = RoomManager.DEFAULT_PORT
	create_button.text = tr("UI_CREATE_ROOM")
	back_button.text = tr("UI_CANCEL")
	status_label.text = tr("UI_LAN_ROOM_NOTICE")
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)
	RoomManager.connection_error.connect(_on_connection_error)
	room_name_edit.grab_focus()

func _on_create_pressed() -> void:
	var room_name = room_name_edit.text.strip_edges()
	if room_name.is_empty():
		status_label.text = tr("UI_ENTER_ROOM_NAME")
		room_name_edit.grab_focus()
		return

	var max_players = int(player_count_option.get_selected_id())
	if not RoomManager.create_room(room_name, max_players, int(port_spin_box.value)):
		status_label.text = RoomManager.last_error
		return
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_connection_error(message: String) -> void:
	status_label.text = message

func _on_back_pressed() -> void:
	RoomManager.leave_room()
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
