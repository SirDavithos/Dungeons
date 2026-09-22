extends Control

@onready var stock_list: VBoxContainer = $Margin/VBox/Body/StockList
@onready var back_button: Button = %BackButton

var stock: Array = [
	{"name": "Poción de salud", "cost": 12, "description": "Recupera salud al instante."},
	{"name": "Botiquín", "cost": 25, "description": "Recupera energía y salud en combate."},
	{"name": "Pergamino de hielo", "cost": 30, "description": "Utilidad mágica de apoyo."},
	{"name": "Vendas", "cost": 8, "description": "Suministro básico del campamento."},
	{"name": "Flechas de hierro", "cost": 14, "description": "Munición usable por arcos."},
	{"name": "Casco reforzado", "cost": 55, "description": "Protección básica para cabeza."},
]

func _ready() -> void:
	render_stock()
	back_button.pressed.connect(_on_back_pressed)

func render_stock() -> void:
	for child in stock_list.get_children():
		child.queue_free()
	for item in stock:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)

		var name_label = Label.new()
		name_label.text = "%s (%d oro)" % [item["name"], item["cost"]]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)

		var desc_label = Label.new()
		desc_label.text = item["description"]
		desc_label.modulate = Color(0.8, 0.8, 0.8, 1.0)
		row.add_child(desc_label)

		var buy_button = Button.new()
		buy_button.text = "Comprar"
		buy_button.pressed.connect(func(): _on_buy(item["name"], item["cost"]))
		row.add_child(buy_button)

		stock_list.add_child(row)

func _on_buy(item_name: String, cost: int) -> void:
	print("Compra: %s por %d oro" % [item_name, cost])

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
