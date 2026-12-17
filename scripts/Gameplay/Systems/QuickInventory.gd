class_name QuickInventory
extends RefCounted

var game: Node3D

func setup(owner: Node3D) -> void:
	game = owner

func handle_input() -> void:
	for index in range(4):
		if Input.is_action_just_pressed("quick_slot_%d" % (index + 1)):
			select_category(index)
	if Input.is_action_just_pressed("open_inventory"):
		game.call("_open_inventory_overlay")

func cycle(direction: int) -> void:
	var now = Time.get_ticks_msec()
	var stayed_on_consumables = int(game.get("quick_inventory_category")) == 3 and now - int(game.get("quick_category_changed_at")) >= 350
	if stayed_on_consumables:
		cycle_consumable_slot(direction)
		return
	var categories: Array = game.get("quick_inventory_categories")
	var next_category = int(game.get("quick_inventory_category"))
	for _attempt in range(categories.size()):
		next_category = wrapi(next_category + direction, 0, categories.size())
		if category_has_item(next_category):
			game.set("quick_inventory_category", next_category)
			game.set("quick_category_changed_at", now)
			_refresh_hud()
			return

func select_category(category_index: int) -> void:
	var categories: Array = game.get("quick_inventory_categories")
	if category_index < 0 or category_index >= categories.size():
		return
	if not category_has_item(category_index):
		return
	game.set("quick_inventory_category", category_index)
	game.set("quick_category_changed_at", Time.get_ticks_msec())
	_refresh_hud()

func category_has_item(category_index: int) -> bool:
	return not get_category_items(category_index).is_empty()

func get_category_items(category_index: int) -> Array:
	var categories: Array = game.get("quick_inventory_categories")
	var category = categories[category_index]
	if category == "weapon_1" or category == "weapon_2":
		var equipped_items: Array = []
		var controller = game.get_node_or_null("/root/InventoryController")
		if controller != null:
			var equipped = controller.get_inventory_system().equipped
			var slot_prefix = "weapon_1" if category == "weapon_1" else "weapon_2"
			for slot_name in equipped.keys():
				if str(slot_name).begins_with(slot_prefix) and equipped[slot_name] != null and not equipped_items.has(equipped[slot_name]):
					equipped_items.append(equipped[slot_name])
		return equipped_items
	var matching_items: Array = []
	for entry in get_consumables():
		var item := entry as ItemInstance
		if item == null:
			continue
		var item_type := item.get_item_type()
		if category == "healing" and item_type == "bandage":
			matching_items.append(item)
		elif category == "consumables" and item_type in ["potion", "scroll"]:
			matching_items.append(item)
	return matching_items

## El inventario rápido solo ve consumibles cargados en faltiqueras equipadas.
func get_consumables() -> Array:
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller != null:
		return controller.get_inventory_system().get_quick_consumables()
	return game.get("quick_inventory_items")

func cycle_consumable_slot(direction: int) -> void:
	var consumables = get_category_items(3)
	if consumables.is_empty():
		return
	game.set("quick_consumable_index", wrapi(int(game.get("quick_consumable_index")) + direction, 0, consumables.size()))
	game.set("quick_category_changed_at", Time.get_ticks_msec())
	_refresh_hud()

func consume_item(item: ItemInstance) -> void:
	if bool(game.call("_is_network_game")) and not bool(game.call("_is_network_server")):
		return
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller != null:
		controller.get_inventory_system().consume_pouch_item(item)
		controller.notify_inventory_changed()
	var items: Array = game.get("quick_inventory_items")
	var local_index = items.find(item)
	if local_index >= 0:
		items.remove_at(local_index)
	game.set("quick_consumable_index", 0)
	_refresh_hud()

func use_item(index: int) -> void:
	var categories: Array = game.get("quick_inventory_categories")
	if index < 0 or index >= categories.size():
		return
	var category_items = get_category_items(index)
	var message := game.get("quick_inventory_message") as Label
	if category_items.is_empty():
		message.text = tr("UI_QUICK_SLOT_EMPTY_MESSAGE")
		return
	var selected_item_index = int(game.get("quick_consumable_index")) if index == 3 else 0
	if selected_item_index >= category_items.size():
		selected_item_index = 0
	var item: ItemInstance = category_items[selected_item_index]
	var item_type := item.get_item_type()
	if item_type not in ["potion", "scroll"]:
		message.text = tr("UI_QUICK_SLOT_SELECTED") % item.get_display_name()
		return
	if bool(game.call("_is_network_game")) and not bool(game.call("_is_network_server")):
		game.call("_request_quick_consumable", item.definition_id)
		message.text = tr("UI_CONSUMABLE_USE_REQUESTED")
		return
	var resources = game.get("actor_resources")
	if resources != null and bool(resources.call("apply_consumable_effect", item)):
		consume_item(item)
		message.text = tr("UI_QUICK_ITEM_USED") % item.get_display_name()
	else:
		message.text = tr("UI_CONSUMABLE_NO_EFFECT")

func _refresh_hud() -> void:
	game.call("_update_quick_inventory_hud")
