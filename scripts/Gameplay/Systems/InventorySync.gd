class_name InventorySync
extends RefCounted

const NETWORK_INVENTORY_CHUNK_BYTES: int = 800
const NETWORK_INVENTORY_MAX_CHUNKS: int = 256

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func update_network_inventory_sync(delta: float) -> void:
	if not bool(game.call("_is_network_game")) or bool(game.call("_is_network_server")) or bool(game.get("network_inventory_ready")):
		return
	var timer := float(game.get("network_inventory_retry_timer")) - delta
	game.set("network_inventory_retry_timer", timer)
	if timer > 0.0:
		return
	game.set("network_inventory_retry_timer", 1.5)
	var system := game.call("_local_inventory_system") as InventorySystem
	if system != null:
		send_inventory_snapshot_request(system.to_save_data(), true)

func send_inventory_layout_update() -> void:
	if not bool(game.call("_is_network_game")) or bool(game.call("_is_network_server")) or not bool(game.get("network_inventory_ready")):
		return
	var system := game.call("_local_inventory_system") as InventorySystem
	if system != null:
		send_inventory_snapshot_request(system.to_save_data(), false)

func send_inventory_snapshot_request(save_data: Dictionary, initial: bool) -> void:
	var api := game.call("_network_api") as MultiplayerAPI
	if api == null or api.is_server():
		return
	var bytes := var_to_bytes(save_data)
	var chunk_count := int(ceil(float(bytes.size()) / NETWORK_INVENTORY_CHUNK_BYTES))
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		push_error("Inventory snapshot exceeds the supported network transfer size.")
		return
	var transfer_id := int(game.get("network_inventory_transfer_id")) + 1
	game.set("network_inventory_transfer_id", transfer_id)
	for index in range(chunk_count):
		var start := index * NETWORK_INVENTORY_CHUNK_BYTES
		var end := mini(start + NETWORK_INVENTORY_CHUNK_BYTES, bytes.size())
		game.call("_rpc_request_inventory_snapshot", 1, transfer_id, index, chunk_count, initial, bytes.slice(start, end))

## Lado anfitrión de `_request_inventory_snapshot` en `Game.gd`, que conserva la guardia de rol.
func handle_snapshot_chunk(sender_id: int, transfer_id: int, chunk_index: int, chunk_count: int, initial: bool, chunk: PackedByteArray) -> void:
	if (
		transfer_id < 0
		or chunk_count <= 0
		or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS
		or chunk_index < 0
		or chunk_index >= chunk_count
		or chunk.size() > NETWORK_INVENTORY_CHUNK_BYTES
	):
		reject_inventory_snapshot(sender_id, "invalid inventory snapshot chunk")
		return
	var key := "peer:%d" % sender_id
	var decoded: Variant = accumulate_inventory_chunk(key, transfer_id, chunk_index, chunk_count, initial, chunk)
	if decoded == null:
		return
	if not decoded is Dictionary:
		reject_inventory_snapshot(sender_id, "snapshot payload must be a dictionary")
		return
	accept_remote_inventory_snapshot(sender_id, decoded as Dictionary, initial)

func accept_remote_inventory_snapshot(peer_id: int, save_data: Dictionary, initial: bool) -> void:
	var candidate := InventorySystem.new()
	var errors := candidate.validate_network_save_data(save_data)
	if not errors.is_empty():
		reject_inventory_snapshot(peer_id, errors[0])
		return
	if not candidate.load_save_data(save_data):
		reject_inventory_snapshot(peer_id, "snapshot could not be loaded")
		return
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var existing := remote_inventories.get(peer_id) as InventorySystem
	var room_manager = game.get_node_or_null("/root/RoomManager")
	if existing == null and room_manager != null:
		existing = room_manager.get_authoritative_inventory(peer_id)
	if initial:
		if existing != null and not existing.has_same_items_and_state_as(candidate):
			reject_inventory_snapshot(peer_id, "session inventory is already established")
			return
	elif existing == null:
		reject_inventory_snapshot(peer_id, "initial inventory snapshot has not been accepted")
		return
	elif not existing.has_same_items_and_state_as(candidate):
		reject_inventory_snapshot(peer_id, "inventory update changed item state outside an authorized action")
		return
	if room_manager == null or not room_manager.set_authoritative_inventory(peer_id, candidate):
		reject_inventory_snapshot(peer_id, "host could not store session inventory")
		return
	remote_inventories[peer_id] = candidate
	var remote_players: Dictionary = game.get("remote_players")
	var actor := remote_players.get(peer_id) as CharacterBody3D
	if actor != null and is_instance_valid(actor):
		var equipment = game.get("equipment")
		if equipment != null:
			equipment.call("update_remote_actor_equipment", actor)
	send_inventory_sync_ack(peer_id, true, "")
	send_authoritative_inventory(peer_id)

func reject_inventory_snapshot(peer_id: int, reason: String) -> void:
	var safe_reason := reason.left(240)
	push_warning("Rejected inventory snapshot from peer %d: %s" % [peer_id, safe_reason])
	send_inventory_sync_ack(peer_id, false, safe_reason)
	var remote_inventories: Dictionary = game.get("remote_inventories")
	if remote_inventories.has(peer_id):
		send_authoritative_inventory(peer_id)

func send_inventory_sync_ack(peer_id: int, accepted: bool, reason: String) -> void:
	game.call("_rpc_inventory_sync_ack", peer_id, accepted, reason)

func apply_inventory_sync_ack(accepted: bool, reason: String) -> void:
	if accepted:
		return
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr("UI_INVENTORY_SYNC_REJECTED") % reason

func send_authoritative_inventory(peer_id: int) -> void:
	var remote_inventories: Dictionary = game.get("remote_inventories")
	var system := remote_inventories.get(peer_id) as InventorySystem
	if system == null:
		return
	var bytes := var_to_bytes(system.to_save_data())
	var chunk_count := int(ceil(float(bytes.size()) / NETWORK_INVENTORY_CHUNK_BYTES))
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		push_error("Authoritative inventory exceeds the supported network transfer size.")
		return
	var transfer_id := int(game.get("network_authoritative_inventory_transfer_id")) + 1
	game.set("network_authoritative_inventory_transfer_id", transfer_id)
	for index in range(chunk_count):
		var start := index * NETWORK_INVENTORY_CHUNK_BYTES
		var end := mini(start + NETWORK_INVENTORY_CHUNK_BYTES, bytes.size())
		game.call("_rpc_receive_inventory_snapshot", peer_id, transfer_id, index, chunk_count, bytes.slice(start, end))

## Lado cliente de `_receive_inventory_snapshot` en `Game.gd`, que conserva la guardia de rol.
func receive_authoritative_snapshot(transfer_id: int, chunk_index: int, chunk_count: int, chunk: PackedByteArray) -> void:
	var key := "server"
	var decoded: Variant = accumulate_inventory_chunk(key, transfer_id, chunk_index, chunk_count, false, chunk)
	if decoded == null:
		return
	if not decoded is Dictionary:
		push_error("Host sent a non-dictionary inventory snapshot.")
		return
	var system := InventorySystem.new()
	var save_data := decoded as Dictionary
	var errors := system.validate_network_save_data(save_data)
	if not errors.is_empty() or not system.load_save_data(save_data):
		push_error("Host sent an invalid inventory snapshot: %s" % "; ".join(errors))
		return
	game.set("applying_network_inventory_state", true)
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller == null:
		game.set("applying_network_inventory_state", false)
		push_error("Cannot apply host inventory: InventoryController is unavailable.")
		return
	if controller.active_character_slot < 0 and not controller.activate_selected_character():
		game.set("applying_network_inventory_state", false)
		push_error("Cannot apply host inventory: no local character profile is active.")
		return
	controller.inventory_system = system
	controller.notify_inventory_changed()
	game.set("applying_network_inventory_state", false)
	game.set("network_inventory_ready", true)
	game.set("network_inventory_retry_timer", 1.5)

func accumulate_inventory_chunk(
	key: String,
	transfer_id: int,
	chunk_index: int,
	chunk_count: int,
	initial: bool,
	chunk: PackedByteArray
) -> Variant:
	var states: Dictionary = game.get("network_inventory_receive_states")
	if chunk_count <= 0 or chunk_count > NETWORK_INVENTORY_MAX_CHUNKS:
		states.erase(key)
		return null
	if chunk_index < 0 or chunk_index >= chunk_count or chunk.size() > NETWORK_INVENTORY_CHUNK_BYTES:
		states.erase(key)
		return null
	var state := states.get(key, {}) as Dictionary
	if state.is_empty() or int(state.get("transfer_id", -1)) != transfer_id:
		state = {
			"transfer_id": transfer_id,
			"chunk_count": chunk_count,
			"initial": initial,
			"chunks": {},
		}
		states[key] = state
	if int(state.get("chunk_count", -1)) != chunk_count or bool(state.get("initial", false)) != initial:
		states.erase(key)
		return null
	var received := state.get("chunks", {}) as Dictionary
	received[chunk_index] = chunk
	if received.size() < chunk_count:
		return null
	var bytes := PackedByteArray()
	for index in range(chunk_count):
		if not received.has(index):
			return null
		bytes.append_array(received[index] as PackedByteArray)
	states.erase(key)
	if bytes.size() > NETWORK_INVENTORY_CHUNK_BYTES * NETWORK_INVENTORY_MAX_CHUNKS:
		return null
	return bytes_to_var(bytes)
