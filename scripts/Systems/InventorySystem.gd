class_name InventorySystem
extends RefCounted

const DEFAULT_BAG_SIZE: int = 24
const DEFAULT_CHEST_CAPACITY: int = 40

var equipped: Dictionary = {
	"head": null,
	"body": null,
	"arms": null,
	"legs": null,
	"back": null,
	"waist": null,
	"main_hand": null,
	"off_hand": null,
	"backpack": null,
	"potion_bag": null,
	"belt_pouch_1": null,
	"belt_pouch_2": null,
	"belt_pouch_3": null,
}

var inventory: Array = []
var chest: Array = []
var bag_capacity: int = DEFAULT_BAG_SIZE
var chest_capacity: int = DEFAULT_CHEST_CAPACITY

func _init() -> void:
	inventory = [
		{"id": "potion_small", "name": "Poción pequeña", "type": "consumable", "space": 1, "stack": 3},
		{"id": "bandage", "name": "Venda", "type": "consumable", "space": 1, "stack": 2},
		{"id": "arrow_basic", "name": "Flechas", "type": "ammo", "space": 1, "stack": 12},
	]
	chest = [
		{"id": "armor_leather", "name": "Armadura de cuero", "type": "armor", "space": 3},
		{"id": "helmet_iron", "name": "Casco de hierro", "type": "armor", "space": 2},
		{"id": "torch", "name": "Antorcha", "type": "utility", "space": 1},
		{"id": "scroll_fire", "name": "Pergamino de fuego", "type": "magic", "space": 2},
	]
	# example of a two-hand weapon taking both slots
	equipped["main_hand"] = {"id": "greatsword", "name": "Mandoble", "type": "weapon", "slot_type": "two_handed", "space": 2}
	equipped["off_hand"] = {"id": "shield_wood", "name": "Escudo de madera", "type": "weapon", "slot_type": "shield", "space": 1}

func get_total_inventory_space_used() -> int:
	var total = 0
	for item in inventory:
		total += int(item.get("space", 1))
	return total

func get_total_chest_space_used() -> int:
	var total = 0
	for item in chest:
		total += int(item.get("space", 1))
	return total

func can_add_to_inventory(item: Dictionary) -> bool:
	if item == null:
		return false
	var required = int(item.get("space", 1))
	return get_total_inventory_space_used() + required <= bag_capacity

func can_add_to_chest(item: Dictionary) -> bool:
	if item == null:
		return false
	var required = int(item.get("space", 1))
	return get_total_chest_space_used() + required <= chest_capacity

func add_to_inventory(item: Dictionary) -> bool:
	if item == null:
		return false
	if can_add_to_inventory(item):
		inventory.append(item)
		return true
	return false

func add_to_chest(item: Dictionary) -> bool:
	if item == null:
		return false
	if can_add_to_chest(item):
		chest.append(item)
		return true
	return false

func remove_from_inventory(item_index: int) -> void:
	if item_index < 0 or item_index >= inventory.size():
		return
	inventory.remove_at(item_index)

func remove_from_chest(item_index: int) -> void:
	if item_index < 0 or item_index >= chest.size():
		return
	chest.remove_at(item_index)

func equip_item(item: Dictionary, slot_name: String) -> bool:
	if item == null:
		return false
	if slot_name == "main_hand" and item.get("slot_type") == "two_handed":
		equipped["main_hand"] = item
		equipped["off_hand"] = null
		return true
	if slot_name == "off_hand" and equipped.get("main_hand") != null and equipped["main_hand"].get("slot_type") == "two_handed":
		return false
	if slot_name == "main_hand" and equipped.get("off_hand") != null and equipped["off_hand"].get("slot_type") == "shield":
		equipped["off_hand"] = null
	if slot_name == "off_hand" and equipped.get("main_hand") != null and equipped["main_hand"].get("slot_type") == "two_handed":
		return false
	if slot_name in ["main_hand", "off_hand"]:
		if item.get("type") == "weapon":
			equipped[slot_name] = item
			return true
		return false
	if slot_name in ["head", "body", "arms", "legs", "back", "waist", "backpack", "potion_bag", "belt_pouch_1", "belt_pouch_2", "belt_pouch_3"]:
		equipped[slot_name] = item
		return true
	return false

func unequip(slot_name: String) -> Dictionary:
	var item = equipped.get(slot_name)
	if item == null:
		return {}
	equipped[slot_name] = null
	return item

func get_equipment_summary() -> String:
	var lines: Array = []
	for slot_name in [
		"head",
		"body",
		"arms",
		"legs",
		"back",
		"waist",
		"main_hand",
		"off_hand",
		"backpack",
		"potion_bag",
		"belt_pouch_1",
		"belt_pouch_2",
		"belt_pouch_3",
	]:
		var item = equipped.get(slot_name)
		if item == null:
			lines.append("%s: vacío" % slot_name)
		else:
			lines.append("%s: %s" % [slot_name, item.get("name", "sin nombre")])
	return "\n".join(lines)

func get_inventory_preview() -> String:
	var result: Array = []
	for item in inventory:
		result.append(item.get("name", "Objeto"))
	if result.is_empty():
		return "Inventario vacío"
	return ", ".join(result)

func get_chest_preview() -> String:
	var result: Array = []
	for item in chest:
		result.append(item.get("name", "Objeto"))
	if result.is_empty():
		return "Cofre vacío"
	return ", ".join(result)
