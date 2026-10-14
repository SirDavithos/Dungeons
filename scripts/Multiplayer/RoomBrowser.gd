extends Control

const DISCOVERY_REFRESH_INTERVAL: float = 4.0

@onready var room_list: VBoxContainer = %RoomList
@onready var empty_label: Label = %EmptyLabel
@onready var status_label: Label = %StatusLabel
@onready var refresh_button: Button = %RefreshButton
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton
@onready var address_edit: LineEdit = %AddressEdit
@onready var port_spin_box: SpinBox = %PortSpinBox
@onready var connect_ip_button: Button = %ConnectIpButton
@onready var direct_connection_label: Label = %DirectConnectionLabel
@onready var title_label: Label = $"Content/Center/Panel/Margin/VBox/Title"
@onready var subtitle_label: Label = $"Content/Center/Panel/Margin/VBox/Subtitle"

var _discovery_refresh_timer: float = 0.0

func _ready() -> void:
	refresh_button.pressed.connect(_on_refresh_pressed)
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)
	connect_ip_button.pressed.connect(_on_connect_ip_pressed)
	title_label.text = tr("UI_SEARCH_LAN_ROOM")
	subtitle_label.text = tr("UI_LAN_CONNECTION_DESCRIPTION")
	empty_label.text = tr("UI_NO_LAN_ROOMS")
	refresh_button.text = tr("UI_REFRESH")
	create_button.text = tr("UI_CREATE_ROOM")
	back_button.text = tr("UI_BACK")
	address_edit.placeholder_text = tr("UI_HOST_ADDRESS_PLACEHOLDER")
	port_spin_box.value = RoomManager.DEFAULT_PORT
	connect_ip_button.text = tr("UI_CONNECT_BY_IP")
	direct_connection_label.text = tr("UI_DIRECT_CONNECTION")
	if not RoomManager.rooms_changed.is_connected(_refresh_rooms):
		RoomManager.rooms_changed.connect(_refresh_rooms)
	if not RoomManager.connection_succeeded.is_connected(_on_connection_succeeded):
		RoomManager.connection_succeeded.connect(_on_connection_succeeded)
	if not RoomManager.connection_error.is_connected(_on_connection_error):
		RoomManager.connection_error.connect(_on_connection_error)
	_refresh_rooms()
	_on_refresh_pressed()
	refresh_button.grab_focus()

func _process(delta: float) -> void:
	_discovery_refresh_timer += delta
	if _discovery_refresh_timer >= DISCOVERY_REFRESH_INTERVAL:
		_discovery_refresh_timer = 0.0
		RoomManager.discover_lan()

func _refresh_rooms() -> void:
	for child in room_list.get_children():
		child.queue_free()

	var available_rooms := RoomManager.get_rooms()
	empty_label.visible = available_rooms.is_empty()
	for room in available_rooms:
		_add_room_row(room)
	status_label.text = tr("UI_LAN_ROOMS_AVAILABLE") % available_rooms.size()

func _add_room_row(room: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 58)
	row.add_theme_constant_override("separation", 16)

	var room_label := Label.new()
	room_label.text = "%s\n%s" % [
		str(room.get("name", tr("UI_ROOM_NAME"))),
		tr("UI_ROOM_HOST") % str(room.get("host", tr("UI_PLAYER"))),
	]
	room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(room_label)

	var players_label := Label.new()
	players_label.text = "%d/%d" % [
		int(room.get("players", 0)),
		int(room.get("max_players", 0)),
	]
	players_label.custom_minimum_size = Vector2(58, 0)
	players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	players_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(players_label)

	var join_button := Button.new()
	var is_full := int(room.get("players", 0)) >= int(room.get("max_players", 0))
	join_button.text = tr("UI_ROOM_FULL") if is_full else tr("UI_JOIN")
	join_button.custom_minimum_size = Vector2(120, 48)
	join_button.disabled = is_full
	join_button.pressed.connect(func(): _connect_to_room(str(room.get("address", "")), int(room.get("port", 0))))
	row.add_child(join_button)
	room_list.add_child(row)

func _connect_to_room(address: String, port: int) -> void:
	if not RoomManager.join_room(address, port):
		status_label.text = RoomManager.last_error
		return
	_set_connecting_status()

func _on_connect_ip_pressed() -> void:
	if not RoomManager.join_room(address_edit.text, int(port_spin_box.value)):
		status_label.text = RoomManager.last_error
		return
	_set_connecting_status()

func _set_connecting_status() -> void:
	status_label.text = tr("UI_CONNECTING_TO_ROOM")
	connect_ip_button.disabled = true
	refresh_button.disabled = true

func _on_connection_succeeded() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_connection_error(message: String) -> void:
	status_label.text = message
	connect_ip_button.disabled = false
	refresh_button.disabled = false

func _on_refresh_pressed() -> void:
	if not RoomManager.discover_lan():
		status_label.text = RoomManager.last_error
		return
	status_label.text = tr("UI_SEARCHING_LAN_ROOMS")

func _on_create_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/RoomCreation.tscn")

func _on_back_pressed() -> void:
	RoomManager.leave_room()
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
