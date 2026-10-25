extends Node

var inventory_system: InventorySystem = InventorySystem.new()
var active_character_slot: int = -1
signal inventory_changed

func _ready() -> void:
	if inventory_system == null:
		inventory_system = InventorySystem.new()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.selected_character_slot >= 0:
		activate_character(game_state.selected_character_slot)

func activate_character(slot_index: int) -> bool:
	var manager = get_node_or_null("/root/CharacterManager")
	if manager == null:
		push_error("Cannot activate inventory: CharacterManager autoload is unavailable.")
		return false
	var character = manager.get_character(slot_index)
	if character == null:
		push_error("Cannot activate inventory for empty character slot %d." % slot_index)
		return false
	if active_character_slot == slot_index:
		return true
	_save_active_inventory()

	var next_inventory_system := _create_initial_inventory(character)
	var saved_inventory = character.get("inventory_state", {})
	var has_saved_inventory: bool = saved_inventory is Dictionary and not saved_inventory.is_empty()
	if has_saved_inventory:
		if not next_inventory_system.load_save_data(saved_inventory):
			push_error("Could not load inventory for character slot %d." % slot_index)
			return false
	else:
		# El loadout del preset es el equipo inicial: se aplica solo cuando el
		# perfil aún no tiene un inventario guardado, no en cada misión.
		var loadout = character.get("loadout", {})
		if loadout is Dictionary:
			next_inventory_system.apply_initial_loadout(loadout)
	inventory_system = next_inventory_system
	active_character_slot = slot_index
	_store_active_inventory()
	return true

func activate_selected_character() -> bool:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot activate selected inventory: GameState autoload is unavailable.")
		return false
	return activate_character(int(game_state.selected_character_slot))

func reset_to_initial_inventory() -> void:
	active_character_slot = -1
	inventory_system = InventorySystem.new()

func get_inventory_system() -> InventorySystem:
	return inventory_system

func notify_inventory_changed() -> void:
	if not _is_selected_character_active():
		if not activate_selected_character():
			return
	_store_active_inventory()
	inventory_changed.emit()

func _is_selected_character_active() -> bool:
	var game_state = get_node_or_null("/root/GameState")
	return game_state != null and game_state.selected_character_slot == active_character_slot

func _create_initial_inventory(character: Dictionary) -> InventorySystem:
	var kit_path := str(character.get("starting_kit_path", ""))
	# Un personaje nuevo no tiene kit hasta que elige su talento raíz.
	if kit_path.is_empty():
		return InventorySystem.new()
	var starting_kit := _load_starting_kit(kit_path)
	if starting_kit == null and kit_path != StartingKit.DEFAULT_PATH:
		starting_kit = _load_starting_kit(StartingKit.DEFAULT_PATH)
	return InventorySystem.new(starting_kit)

func _load_starting_kit(path: String) -> StartingKit:
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("Starting kit not found at '%s'." % path)
		return null
	var starting_kit := ResourceLoader.load(path) as StartingKit
	if starting_kit == null:
		push_error("Resource at '%s' is not a StartingKit." % path)
	return starting_kit

func _save_active_inventory() -> void:
	_store_active_inventory()

func _store_active_inventory() -> void:
	if active_character_slot < 0:
		return
	var manager = get_node_or_null("/root/CharacterManager")
	if manager == null:
		push_error("Cannot save inventory: CharacterManager autoload is unavailable.")
		return
	var character = manager.get_character(active_character_slot)
	if character == null:
		push_error("Cannot save inventory for empty character slot %d." % active_character_slot)
		return
	character["inventory_state"] = inventory_system.to_save_data()
	manager.save_now()
