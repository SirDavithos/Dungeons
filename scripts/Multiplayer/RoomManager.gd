extends Node

signal rooms_changed
signal room_players_changed
signal connection_succeeded
signal connection_error(message: String)
signal session_ended

const DEFAULT_PORT: int = 24561
const DISCOVERY_PORT: int = 24562
const MAX_PLAYERS: int = 4
const ROOM_TIMEOUT_MSEC: int = 12000
const QUERY_PACKET: String = "dungeons_room_query"
const ROOM_PACKET: String = "dungeons_room_advertisement"

var active_room_id: String = ""
var active_room_name: String = ""
var active_room_port: int = DEFAULT_PORT
var room_capacity: int = MAX_PLAYERS
var is_host: bool = false
var room_players: Array[Dictionary] = []
var rooms: Array[Dictionary] = []
var last_error: String = ""

var _discovery_peer: PacketPeerUDP
var _host_discovery_peer: PacketPeerUDP
var _discovery_timer: float = 0.0
var _room_seen_at: Dictionary = {}

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _process(delta: float) -> void:
	_poll_discovery_peer()
	_poll_host_discovery_peer()
	_discovery_timer += delta
	if _discovery_timer >= 1.0:
		_discovery_timer = 0.0
		_remove_expired_rooms()

func get_connection_mode_name() -> String:
	return tr("UI_LAN_CONNECTION")

func get_connection_mode_description() -> String:
	return tr("UI_LAN_CONNECTION_DESCRIPTION")

func get_rooms() -> Array[Dictionary]:
	return rooms.duplicate(true)

func discover_lan() -> bool:
	if _discovery_peer == null:
		_discovery_peer = PacketPeerUDP.new()
		var bind_result := _discovery_peer.bind(0)
		if bind_result != OK:
			_discovery_peer = null
			_set_error(tr("UI_LAN_DISCOVERY_FAILED") % error_string(bind_result))
			return false
		_discovery_peer.set_broadcast_enabled(true)
	var address_result := _discovery_peer.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	if address_result != OK:
		_set_error(tr("UI_LAN_DISCOVERY_FAILED") % error_string(address_result))
		return false
	var packet_result := _discovery_peer.put_packet(QUERY_PACKET.to_utf8_buffer())
	if packet_result != OK:
		_set_error(tr("UI_LAN_DISCOVERY_FAILED") % error_string(packet_result))
		return false
	_set_error("")
	return true

func create_room(room_name: String, max_players: int, port: int = DEFAULT_PORT) -> bool:
	var normalized_name := room_name.strip_edges()
	if normalized_name.is_empty():
		_set_error(tr("UI_ENTER_ROOM_NAME"))
		return false
	if port < 1024 or port > 65535:
		_set_error(tr("UI_INVALID_PORT"))
		return false

	_leave_session(false)
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_server(port, clampi(max_players - 1, 1, MAX_PLAYERS - 1))
	if result != OK:
		_set_error(tr("UI_ROOM_HOST_FAILED") % error_string(result))
		return false

	_host_discovery_peer = PacketPeerUDP.new()
	result = _host_discovery_peer.bind(DISCOVERY_PORT)
	if result != OK:
		_host_discovery_peer = null
		peer.close()
		_set_error(tr("UI_LAN_DISCOVERY_FAILED") % error_string(result))
		return false

	multiplayer.multiplayer_peer = peer
	active_room_id = "lan_%d_%d" % [Time.get_unix_time_from_system(), port]
	active_room_name = normalized_name
	active_room_port = port
	room_capacity = clampi(max_players, 2, MAX_PLAYERS)
	is_host = true
	room_players = [{
		"peer_id": 1,
		"name": _get_local_player_name(),
		"ready": false,
		"character_slot": -1,
	}]
	_set_multiplayer_mode()
	_publish_room_players()
	_set_error("")
	return true

func join_room(address: String, port: int = DEFAULT_PORT) -> bool:
	var host_address := address.strip_edges()
	if host_address.is_empty():
		_set_error(tr("UI_ENTER_HOST_ADDRESS"))
		return false
	if port < 1024 or port > 65535:
		_set_error(tr("UI_INVALID_PORT"))
		return false

	_leave_session(false)
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client(host_address, port)
	if result != OK:
		_set_error(tr("UI_ROOM_JOIN_FAILED") % error_string(result))
		return false
	multiplayer.multiplayer_peer = peer
	active_room_id = "%s:%d" % [host_address, port]
	active_room_port = port
	active_room_name = ""
	is_host = false
	room_players.clear()
	_set_multiplayer_mode()
	_set_error("")
	return true

func leave_room() -> void:
	_leave_session(true)

func is_session_active() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func update_local_player(character_slot: int, player_name: String) -> void:
	if not is_session_active():
		return
	if is_host:
		_update_player_entry(1, character_slot, player_name)
		_publish_room_players()
	else:
		_rpc_register_player.rpc_id(1, character_slot, player_name)

func set_local_ready(ready: bool) -> void:
	if not is_session_active():
		return
	if is_host:
		_set_player_ready(1, ready)
	else:
		_rpc_set_player_ready.rpc_id(1, ready)

func all_players_ready() -> bool:
	if room_players.is_empty():
		return false
	for player_info in room_players:
		if not bool(player_info.get("ready", false)):
			return false
	return true

func start_mission(scene_path: String, mission_id: String, mission_name: String) -> bool:
	if not is_session_active() or not is_host:
		return false
	_start_mission_on_peers.rpc(scene_path, mission_id, mission_name)
	return true

func get_active_room() -> Dictionary:
	if not is_session_active():
		return {}
	return {
		"id": active_room_id,
		"name": active_room_name,
		"players": room_players.size(),
		"max_players": room_capacity,
		"port": active_room_port,
		"is_online": true,
		"transport": "enet_lan",
	}

func get_connection_hint() -> String:
	if not is_host:
		return ""
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address == "0.0.0.0":
			continue
		if address.begins_with("192.168.") or address.begins_with("10.") or _is_private_172_address(address):
			return tr("UI_LAN_DIRECT_JOIN") % [address, active_room_port]
	return tr("UI_LAN_PORT_ONLY") % active_room_port

func _get_local_player_name() -> String:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and not game_state.selected_character_name.strip_edges().is_empty():
		return game_state.selected_character_name
	return tr("UI_PLAYER")

func _set_multiplayer_mode() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.current_mode = "multiplayer"

func _is_private_172_address(address: String) -> bool:
	if not address.begins_with("172."):
		return false
	var octets := address.split(".")
	if octets.size() != 4 or not octets[1].is_valid_int():
		return false
	var second_octet := int(octets[1])
	return second_octet >= 16 and second_octet <= 31

func _set_error(message: String) -> void:
	last_error = message
	if not message.is_empty():
		connection_error.emit(message)

func _leave_session(emit_ended: bool) -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if _host_discovery_peer != null:
		_host_discovery_peer.close()
		_host_discovery_peer = null
	if _discovery_peer != null:
		_discovery_peer.close()
		_discovery_peer = null
	active_room_id = ""
	active_room_name = ""
	is_host = false
	room_players.clear()
	room_players_changed.emit()
	if emit_ended:
		session_ended.emit()

func _poll_discovery_peer() -> void:
	if _discovery_peer == null:
		return
	while _discovery_peer.get_available_packet_count() > 0:
		var packet := _discovery_peer.get_packet()
		var parsed: Variant = JSON.parse_string(packet.get_string_from_utf8())
		if typeof(parsed) != TYPE_DICTIONARY or parsed.get("type", "") != ROOM_PACKET:
			continue
		var room: Dictionary = parsed
		var room_id := str(room.get("id", ""))
		var address := _discovery_peer.get_packet_ip()
		var port := int(room.get("port", 0))
		if room_id.is_empty() or address.is_empty() or port < 1024 or port > 65535:
			continue
		room["address"] = address
		room["is_online"] = true
		room["transport"] = "enet_lan"
		room["seen_at"] = Time.get_ticks_msec()
		_room_seen_at[room_id] = int(room["seen_at"])
		_store_room(room)

func _poll_host_discovery_peer() -> void:
	if _host_discovery_peer == null:
		return
	while _host_discovery_peer.get_available_packet_count() > 0:
		var packet := _host_discovery_peer.get_packet()
		if packet.get_string_from_utf8() != QUERY_PACKET:
			continue
		var sender_ip := _host_discovery_peer.get_packet_ip()
		var sender_port := _host_discovery_peer.get_packet_port()
		var result := _host_discovery_peer.set_dest_address(sender_ip, sender_port)
		if result != OK:
			push_warning("LAN room response could not target %s:%d: %s" % [sender_ip, sender_port, error_string(result)])
			continue
		var response := {
			"type": ROOM_PACKET,
			"id": active_room_id,
			"name": active_room_name,
			"host": _get_local_player_name(),
			"players": room_players.size(),
			"max_players": room_capacity,
			"port": active_room_port,
		}
		result = _host_discovery_peer.put_packet(JSON.stringify(response).to_utf8_buffer())
		if result != OK:
			push_warning("LAN room response failed: %s" % error_string(result))

func _store_room(room: Dictionary) -> void:
	for index in range(rooms.size()):
		if str(rooms[index].get("id", "")) == str(room["id"]):
			rooms[index] = room
			rooms_changed.emit()
			return
	rooms.append(room)
	rooms_changed.emit()

func _remove_expired_rooms() -> void:
	var now := Time.get_ticks_msec()
	var changed := false
	for index in range(rooms.size() - 1, -1, -1):
		var room_id := str(rooms[index].get("id", ""))
		if now - int(_room_seen_at.get(room_id, 0)) > ROOM_TIMEOUT_MSEC:
			rooms.remove_at(index)
			_room_seen_at.erase(room_id)
			changed = true
	if changed:
		rooms_changed.emit()

func _on_peer_connected(peer_id: int) -> void:
	if not is_host:
		return
	if room_players.size() >= room_capacity:
		var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if peer != null:
			peer.disconnect_peer(peer_id)
		return
	room_players.append({
		"peer_id": peer_id,
		"name": tr("UI_PLAYER"),
		"ready": false,
		"character_slot": -1,
	})
	_publish_room_players()

func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host:
		return
	for index in range(room_players.size() - 1, -1, -1):
		if int(room_players[index].get("peer_id", -1)) == peer_id:
			room_players.remove_at(index)
			break
	_publish_room_players()

func _on_connected_to_server() -> void:
	_rpc_register_player.rpc_id(1, -1, _get_local_player_name())
	connection_succeeded.emit()

func _on_connection_failed() -> void:
	_leave_session(false)
	_set_error(tr("UI_CONNECTION_FAILED"))

func _on_server_disconnected() -> void:
	_leave_session(false)
	_set_error(tr("UI_SERVER_DISCONNECTED"))

func _update_player_entry(peer_id: int, character_slot: int, player_name: String) -> void:
	for player_info in room_players:
		if int(player_info.get("peer_id", -1)) == peer_id:
			if character_slot >= 0:
				player_info["character_slot"] = character_slot
			if not player_name.strip_edges().is_empty():
				player_info["name"] = player_name.strip_edges()
			return

func _set_player_ready(peer_id: int, ready: bool) -> void:
	for player_info in room_players:
		if int(player_info.get("peer_id", -1)) == peer_id:
			player_info["ready"] = ready
			_publish_room_players()
			return

func _publish_room_players() -> void:
	room_players_changed.emit()
	if is_host and is_session_active():
		_rpc_sync_room_players.rpc(room_players)
		_update_local_advertisement()

func _update_local_advertisement() -> void:
	for index in range(rooms.size()):
		if str(rooms[index].get("id", "")) == active_room_id:
			rooms[index]["players"] = room_players.size()
			rooms_changed.emit()
			return

@rpc("any_peer", "call_remote", "reliable")
func _rpc_register_player(character_slot: int, player_name: String) -> void:
	if not is_host:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1:
		return
	_update_player_entry(sender_id, character_slot, player_name)
	_publish_room_players()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_player_ready(ready: bool) -> void:
	if not is_host:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1:
		return
	_set_player_ready(sender_id, ready)

@rpc("authority", "call_remote", "reliable")
func _rpc_sync_room_players(players: Array) -> void:
	room_players.clear()
	for player_info in players:
		if typeof(player_info) == TYPE_DICTIONARY:
			room_players.append(player_info.duplicate(true))
	room_players_changed.emit()

@rpc("authority", "call_local", "reliable")
func _start_mission_on_peers(scene_path: String, mission_id: String, mission_name: String) -> void:
	var packed_scene := ResourceLoader.load(scene_path) as PackedScene
	if packed_scene == null:
		push_error("Cannot start network mission: invalid scene '%s'." % scene_path)
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.selected_mission_id = mission_id
		game_state.selected_mission_name = mission_name
		game_state.current_mode = "multiplayer"
	var result := get_tree().change_scene_to_packed(packed_scene)
	if result != OK:
		push_error("Cannot change to network mission '%s': %s" % [scene_path, error_string(result)])
