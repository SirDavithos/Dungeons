extends Control

@onready var left_slots: VBoxContainer = $Margin/VBox/Body/LeftSlots
@onready var right_items: VBoxContainer = $Margin/VBox/Body/RightItems
@onready var capacity_label: Label = $Margin/VBox/CapacityLabel
@onready var back_button: Button = %BackButton

var inventory_system: InventorySystem = InventorySystem.new()

var equipment_slots: Array = [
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
]

var slot_labels: Dictionary = {
	"head": "Cabeza",
	"body": "Cuerpo",
	"arms": "Brazos",
	"legs": "Piernas",
	"back": "Espalda",
	"waist": "Cintura",
	"main_hand": "Arma principal",
	"off_hand": "Arma secundaria",
	"backpack": "Bolsa",
	"potion_bag": "Bolsa de pociones",
	"belt_pouch_1": "Faltriquera 1",
	"belt_pouch_2": "Faltriquera 2",
	"belt_pouch_3": "Faltriquera 3",
}

func _ready() -> void:
	render_slots()
	render_items()
	capacity_label.text = "Capacidad de cofre: %d/%d\nEspacio del inventario: %d/%d" % [
		inventory_system.get_total_chest_space_used(),
		inventory_system.chest_capacity,
		inventory_system.get_total_inventory_space_used(),
		inventory_system.bag_capacity
	]
	back_button.pressed.connect(_on_back_pressed)

func render_slots() -> void:
	for child in left_slots.get_children():
		child.queue_free()
	for slot_name in equipment_slots:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)

		var slot_label = Label.new()
		slot_label.text = slot_labels.get(slot_name, slot_name)
		slot_label.custom_minimum_size = Vector2(150, 0)
		row.add_child(slot_label)

		var item = inventory_system.equipped.get(slot_name)
		var item_label = Label.new()
		item_label.text = item.get("name", "Vacío") if item != null else "Vacío"
		item_label.modulate = Color(0.9, 0.9, 0.6, 1.0)
		item_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(item_label)

		left_slots.add_child(row)

func render_items() -> void:
	for child in right_items.get_children():
		child.queue_free()
	for item_index in range(inventory_system.chest.size()):
		var item = inventory_system.chest[item_index]
		var item_button = Button.new()
		item_button.text = "%s (%s espacio)" % [item.get("name", "Objeto"), str(item.get("space", 1))]
		item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_button.pressed.connect(func(): _on_item_selected(item_index))
		right_items.add_child(item_button)

func _on_item_selected(item_index: int) -> void:
	print("Seleccionado del cofre: %s" % inventory_system.chest[item_index].get("name", "Objeto"))

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
