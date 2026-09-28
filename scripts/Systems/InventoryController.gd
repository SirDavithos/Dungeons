extends Node

var inventory_system: InventorySystem = InventorySystem.new()
signal inventory_changed

func _ready() -> void:
	# initialize the inventory as a shared data source for the UI
	if inventory_system == null:
		inventory_system = InventorySystem.new()

func get_inventory_system() -> InventorySystem:
	return inventory_system

func notify_inventory_changed() -> void:
	inventory_changed.emit()
