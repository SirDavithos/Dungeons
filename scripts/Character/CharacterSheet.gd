extends Control

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_name: Label = $Margin/VBox/CharacterName
@onready var stats_label: Label = $Margin/VBox/StatsPanel/StatsLabel
@onready var talents_label: Label = $Margin/VBox/TalentsPanel/TalentsLabel
@onready var back_button: Button = %BackButton

func _ready() -> void:
	title_label.text = "Mi personaje"
	var data = RpgScreenStyle.get_selected_character()
	character_name.text = data.get("name", "Personaje")
	stats_label.text = "Vida: %d\nManá: %d\nEnergía: %d\nResistencia: %d\nPoder: %d\nAgilidad: %d\nArquetipo: %s" % [data.get("max_health", 100), data.get("max_mana", 80), data.get("max_energy", 100), data.get("resistance", 10), data.get("power", 10), data.get("agility", 10), str(data.get("archetype", "físico")).capitalize()]
	var tree_name = str(data.get("talent_tree_id", "sin seleccionar")).replace("_", " ").capitalize()
	talents_label.text = "Árbol de talentos: %s\n\nPuntos disponibles: %d\n\nEste árbol es un placeholder expandible. Aquí se añadirán sus talentos y habilidades." % [tree_name, int(data.get("talent_points", 0))]
	_build_rpg_layout()
	RpgScreenStyle.style_button(back_button)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)

func _build_rpg_layout() -> void:
	var vbox = $Margin/VBox
	var stats_panel = $Margin/VBox/StatsPanel
	var talents_panel = $Margin/VBox/TalentsPanel
	vbox.remove_child(stats_panel)
	vbox.remove_child(talents_panel)
	vbox.remove_child(back_button)
	var body = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var portrait_panel = RpgScreenStyle.make_panel("Retrato")
	portrait_panel.custom_minimum_size = Vector2(300.0, 360.0)
	var portrait = Label.new()
	portrait.text = "◆\n\n" + character_name.text
	portrait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.add_theme_font_size_override("font_size", 30)
	portrait_panel.get_child(0).add_child(portrait)
	body.add_child(portrait_panel)
	var info_panel = RpgScreenStyle.make_panel("Información del personaje")
	info_panel.custom_minimum_size = Vector2(300.0, 360.0)
	info_panel.get_child(0).add_child(stats_panel)
	body.add_child(info_panel)
	var talents_wrapper = RpgScreenStyle.make_panel("Talentos")
	talents_wrapper.custom_minimum_size = Vector2(360.0, 360.0)
	talents_wrapper.get_child(0).add_child(talents_panel)
	body.add_child(talents_wrapper)
	vbox.add_child(body)
	var gold = Label.new()
	gold.text = RpgScreenStyle.gold_text()
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold.add_theme_font_size_override("font_size", 18)
	vbox.add_child(gold)
	var nav = HBoxContainer.new()
	nav.name = "Navigation"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("separation", 8)
	var inventory_button = RpgScreenStyle.make_nav_button("Inventario")
	var shop_button = RpgScreenStyle.make_nav_button("Tienda")
	var lobby_button = RpgScreenStyle.make_nav_button("Lobby")
	inventory_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn"))
	shop_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn"))
	lobby_button.pressed.connect(_on_back_pressed)
	nav.add_child(inventory_button)
	nav.add_child(shop_button)
	nav.add_child(lobby_button)
	vbox.add_child(nav)
	inventory_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
