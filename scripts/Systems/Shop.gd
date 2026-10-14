extends Control

@onready var stock_list: VBoxContainer = $Margin/VBox/Body/StockList
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

var stock: Array = ItemCatalog.shop_stock()
var message_label: Label
var player_inventory_list: VBoxContainer
var gold_label: Label
var stock_panel_title: Label
var inventory_panel_title: Label
var character_button: Button
var inventory_button: Button
var lobby_button: Button

func _ready() -> void:
	_build_rpg_layout()
	render_stock()
	RpgScreenStyle.style_button(back_button)
	back_button.visible = false
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)
	message_label = Label.new()
	$Margin/VBox.add_child(message_label)
	_update_player_inventory()
	_refresh_balance()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	render_stock()
	_update_player_inventory()
	_refresh_balance()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_CAMPAIGN_SHOP")
	back_button.text = tr("UI_BACK")
	if stock_panel_title != null:
		stock_panel_title.text = tr("UI_AVAILABLE_ITEMS")
	if inventory_panel_title != null:
		inventory_panel_title.text = tr("UI_YOUR_INVENTORY")
	if character_button != null:
		character_button.text = tr("UI_MY_CHARACTER")
	if inventory_button != null:
		inventory_button.text = tr("UI_INVENTORY")
	if lobby_button != null:
		lobby_button.text = tr("UI_TEAM_LOBBY")

func _build_rpg_layout() -> void:
	var body = $Margin/VBox/Body
	body.remove_child(stock_list)
	var stock_panel = RpgScreenStyle.make_panel("")
	stock_panel_title = stock_panel.get_child(0).get_child(0) as Label
	stock_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stock_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stock_scroll = ScrollContainer.new()
	stock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stock_scroll.add_child(stock_list)
	stock_panel.get_child(0).add_child(stock_scroll)
	var inventory_panel = RpgScreenStyle.make_panel("")
	inventory_panel_title = inventory_panel.get_child(0).get_child(0) as Label
	inventory_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	player_inventory_list = VBoxContainer.new()
	player_inventory_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inventory_scroll = ScrollContainer.new()
	inventory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory_scroll.add_child(player_inventory_list)
	inventory_panel.get_child(0).add_child(inventory_scroll)
	$Margin/VBox.remove_child(body)
	var columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(stock_panel)
	columns.add_child(inventory_panel)
	$Margin/VBox.add_child(columns)
	gold_label = Label.new()
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold_label.add_theme_font_size_override("font_size", 18)
	$Margin/VBox.add_child(gold_label)
	var nav = HBoxContainer.new()
	nav.name = "Navigation"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("separation", 8)
	character_button = RpgScreenStyle.make_nav_button("")
	inventory_button = RpgScreenStyle.make_nav_button("")
	lobby_button = RpgScreenStyle.make_nav_button("")
	character_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn"))
	inventory_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn"))
	lobby_button.pressed.connect(_on_back_pressed)
	nav.add_child(character_button)
	nav.add_child(inventory_button)
	nav.add_child(lobby_button)
	$Margin/VBox.add_child(nav)
	character_button.grab_focus()

func render_stock() -> void:
	for child in stock_list.get_children():
		child.queue_free()
	for item in stock:
		var row = VBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 4)

		var name_label = Label.new()
		name_label.text = tr("UI_SHOP_ITEM_LINE") % [
			_localized_item_name(item),
			item["cost"],
			float(item.get("weight", 0.0)),
		]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_font_size_override("font_size", 16)
		row.add_child(name_label)

		var desc_label = Label.new()
		desc_label.text = _get_item_description(item)
		desc_label.modulate = Color(0.8, 0.8, 0.8, 1.0)
		desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc_label)

		var action_row = HBoxContainer.new()
		action_row.alignment = BoxContainer.ALIGNMENT_END
		var buy_button = Button.new()
		buy_button.text = tr("UI_BUY")
		RpgScreenStyle.style_button(buy_button)
		buy_button.custom_minimum_size = Vector2(92.0, 38.0)
		buy_button.pressed.connect(func(): _on_buy(item))
		action_row.add_child(buy_button)
		row.add_child(action_row)
		row.add_child(HSeparator.new())

		stock_list.add_child(row)

func _on_buy(item: Dictionary) -> void:
	var game_state = get_node_or_null("/root/GameState")
	var manager = get_node_or_null("/root/CharacterManager")
	var controller = get_node_or_null("/root/InventoryController")
	if game_state == null or manager == null or controller == null or game_state.selected_character_slot < 0:
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	if not controller.activate_selected_character():
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	var character = manager.get_character(game_state.selected_character_slot)
	if character == null:
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	if not character.has("gold"):
		character["gold"] = 100
	var cost = int(item.get("cost", 0))
	var gold = int(character.get("gold", 0))
	if gold < cost:
		message_label.text = tr("UI_NOT_ENOUGH_GOLD")
		return
	var inventory_system = controller.get_inventory_system()
	if not inventory_system.can_add_to_inventory(item):
		message_label.text = tr("UI_NOT_ENOUGH_INVENTORY_CAPACITY")
		return
	character["gold"] = gold - cost
	inventory_system.add_to_inventory(item.duplicate(true))
	controller.notify_inventory_changed()
	message_label.text = tr("UI_PURCHASED_ITEM") % _localized_item_name(item)
	_update_player_inventory()
	_refresh_balance()

func _update_player_inventory() -> void:
	if player_inventory_list == null:
		return
	for child in player_inventory_list.get_children():
		child.queue_free()
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var system = controller.get_inventory_system()
	for item_index in range(system.inventory.size()):
		var icon = InventoryItemIcon.new()
		icon.setup(system.inventory[item_index], "inventory", item_index)
		player_inventory_list.add_child(icon)

func _refresh_balance() -> void:
	if gold_label == null:
		return
	var balance = RpgScreenStyle.get_selected_character()
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(balance.get("gold", 0)),
		int(balance.get("silver", 0)),
		int(balance.get("copper", 0)),
	]

func _localized_item_name(item: Dictionary) -> String:
	var key = ItemCatalog.get_item_name_translation_key(str(item.get("id", "")))
	return tr(key) if not key.is_empty() else str(item.get("name", tr("UI_ITEM_UNKNOWN")))

func _get_item_description(item: Dictionary) -> String:
	var item_type = str(item.get("type", ""))
	if item_type == "weapon":
		return tr("UI_SHOP_WEAPON_DESCRIPTION") % [
			item.get("damage", 0.0),
			item.get("attack_speed", 1.0),
			item.get("durability", 0),
			item.get("max_durability", 0),
		]
	if item_type == "armor":
		return tr("UI_SHOP_ARMOR_DESCRIPTION") % [
			item.get("armor", 0.0),
			item.get("durability", 0),
			item.get("max_durability", 0),
		]
	var effects = item.get("effects", {})
	if not effects.is_empty():
		return _format_effects(effects)
	return tr("UI_SHOP_ITEM_WEIGHT") % float(item.get("weight", 0.0))

func _format_effects(effects: Dictionary) -> String:
	var lines: Array[String] = []
	var effect_labels: Dictionary = {
		"heal": "UI_EFFECT_HEAL",
		"power": "UI_EFFECT_POWER",
		"agility": "UI_EFFECT_AGILITY",
		"duration": "UI_EFFECT_DURATION",
		"use_time": "UI_EFFECT_USE_TIME",
	}
	for effect_key in effects:
		if effect_labels.has(effect_key):
			lines.append(tr(effect_labels[effect_key]) % effects[effect_key])
	return tr("UI_SHOP_EFFECTS") % ", ".join(lines)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
