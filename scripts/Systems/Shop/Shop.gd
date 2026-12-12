extends Control

## Tienda: el surtido y los precios son contenido (`ShopStock` + `ItemDefinition`);
## aquí solo se presenta y se ejecuta la compra. Las pestañas se derivan del
## tipo y del modo de ataque de la definición, no de una lista de ids.

const STOCK_PATH := "res://resources/shop/bastion_stock.tres"
const CATEGORY_ORDER: Array[String] = ["melee", "ranged", "shield", "armor", "consumable", "pouch", "accessory", "other"]
const CATEGORY_LABEL_KEYS := {
	"melee": "UI_SHOP_TAB_MELEE",
	"ranged": "UI_SHOP_TAB_RANGED",
	"shield": "UI_SHOP_TAB_SHIELDS",
	"armor": "UI_SHOP_TAB_ARMOR",
	"consumable": "UI_SHOP_TAB_CONSUMABLES",
	"pouch": "UI_SHOP_TAB_POUCHES",
	"accessory": "UI_SHOP_TAB_ACCESSORIES",
	"other": "UI_SHOP_TAB_OTHER",
}

@onready var stock_list: VBoxContainer = %StockList
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title
@onready var stock_panel: PanelContainer = %StockPanel
@onready var stock_panel_title: Label = %StockTitle
@onready var stock_tabs: TabBar = %CategoryTabs
@onready var inventory_panel: PanelContainer = %InventoryPanel
@onready var inventory_panel_title: Label = %InventoryTitle
@onready var player_inventory_list: VBoxContainer = %PlayerInventoryList
@onready var gold_label: Label = %GoldLabel
@onready var character_button: Button = %CharacterButton
@onready var inventory_button: Button = %InventoryButton
@onready var lobby_button: Button = %LobbyButton
@onready var message_label: Label = %MessageLabel

var stock_ids: Array[String] = []
var category_ids: Dictionary = {}
var categories: Array[String] = []
var current_category: String = ""

func _ready() -> void:
	stock_ids = _load_stock_ids()
	_build_categories()
	for panel in [stock_panel, inventory_panel]:
		panel.add_theme_stylebox_override("panel", RpgScreenStyle.panel_style())
	RpgScreenStyle.style_tab_bar(stock_tabs)
	for button in [character_button, inventory_button, lobby_button]:
		RpgScreenStyle.style_nav_button(button)
	render_stock()
	_activate_managed_character()
	RpgScreenStyle.style_button(back_button)
	back_button.visible = false
	back_button.focus_mode = Control.FOCUS_NONE
	_update_player_inventory()
	_refresh_balance()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	character_button.grab_focus()

func _load_stock_ids() -> Array[String]:
	var stock := ResourceLoader.load(STOCK_PATH) as ShopStock
	if stock == null:
		push_error("Shop stock could not be loaded from '%s'." % STOCK_PATH)
		return []
	for error in stock.validate():
		push_error("ShopStock '%s': %s." % [stock.id, error])
	return stock.item_ids

func _build_categories() -> void:
	category_ids.clear()
	for key in CATEGORY_ORDER:
		category_ids[key] = []
	for item_id in stock_ids:
		var definition := ItemCatalog.get_definition(item_id)
		if definition == null:
			continue
		var key := _get_category_key(definition)
		if not category_ids.has(key):
			category_ids[key] = []
		category_ids[key].append(item_id)
	categories.clear()
	for key in CATEGORY_ORDER:
		var ids: Array = category_ids.get(key, [])
		if not ids.is_empty():
			categories.append(key)
	if categories.is_empty():
		current_category = ""
	elif current_category not in categories:
		current_category = categories[0]

func _get_category_key(definition: ItemDefinition) -> String:
	if definition.item_type == ItemDefinition.TYPE_WEAPON:
		return "ranged" if definition.is_ranged() else "melee"
	if definition.item_type == ItemDefinition.TYPE_SHIELD:
		return "shield"
	if definition.item_type == ItemDefinition.TYPE_ARMOR:
		return "armor"
	if definition.is_consumable():
		return "consumable"
	if definition.is_pouch():
		return "pouch"
	if definition.item_type == ItemDefinition.TYPE_JEWELRY:
		return "accessory"
	return "other"

func _refresh_stock_tabs() -> void:
	stock_tabs.set_block_signals(true)
	stock_tabs.clear_tabs()
	for key in categories:
		var label_key: String = CATEGORY_LABEL_KEYS.get(key, "UI_SHOP_TAB_OTHER")
		stock_tabs.add_tab(tr(label_key))
	if categories.is_empty():
		current_category = ""
	else:
		if current_category not in categories:
			current_category = categories[0]
		stock_tabs.current_tab = categories.find(current_category)
	stock_tabs.set_block_signals(false)

func _on_stock_tab_changed(tab: int) -> void:
	if tab < 0 or tab >= categories.size():
		return
	current_category = categories[tab]
	render_stock()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	render_stock()
	_update_player_inventory()
	_refresh_balance()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_CAMPAIGN_SHOP")
	back_button.text = tr("UI_BACK")
	stock_panel_title.text = tr("UI_AVAILABLE_ITEMS")
	inventory_panel_title.text = tr("UI_YOUR_CHEST")
	character_button.text = tr("UI_MY_CHARACTER")
	inventory_button.text = tr("UI_INVENTORY")
	lobby_button.text = tr("UI_TEAM_LOBBY")
	_refresh_stock_tabs()

func render_stock() -> void:
	for child in stock_list.get_children():
		child.queue_free()
	var item_ids: Array = category_ids.get(current_category, [])
	if item_ids.is_empty() and current_category.is_empty():
		item_ids = stock_ids
	if item_ids.is_empty():
		var empty_label = Label.new()
		empty_label.text = tr("UI_SHOP_EMPTY_CATEGORY")
		empty_label.modulate = Color(0.8, 0.8, 0.8, 1.0)
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stock_list.add_child(empty_label)
		return
	for item_id in item_ids:
		var definition := ItemCatalog.get_definition(item_id)
		if definition == null:
			continue
		var row = VBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 4)

		var name_label = Label.new()
		name_label.text = tr("UI_SHOP_ITEM_LINE") % [
			definition.get_display_name(),
			definition.price_gold,
			definition.weight,
		]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_font_size_override("font_size", 16)
		row.add_child(name_label)

		var desc_label = Label.new()
		desc_label.text = _get_item_description(definition)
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
		buy_button.pressed.connect(func(): _on_buy(item_id))
		action_row.add_child(buy_button)
		row.add_child(action_row)
		row.add_child(HSeparator.new())

		stock_list.add_child(row)

func _activate_managed_character() -> bool:
	var controller = get_node_or_null("/root/InventoryController")
	var managed_slot := RpgScreenStyle.get_managed_character_slot()
	if controller == null or managed_slot < 0:
		return false
	return controller.activate_character(managed_slot)

func _on_buy(item_id: String) -> void:
	var game_state = get_node_or_null("/root/GameState")
	var manager = get_node_or_null("/root/CharacterManager")
	var controller = get_node_or_null("/root/InventoryController")
	var managed_slot := RpgScreenStyle.get_managed_character_slot()
	if game_state == null or manager == null or controller == null or managed_slot < 0:
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	if not controller.activate_character(managed_slot):
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	var character = manager.get_character(managed_slot)
	if character == null:
		message_label.text = tr("UI_SELECT_CHARACTER_BEFORE_BUYING")
		return
	var definition := ItemCatalog.get_definition(item_id)
	var item := ItemCatalog.create_instance(item_id)
	if definition == null or item == null:
		message_label.text = tr("UI_ITEM_UNKNOWN")
		return
	if not character.has("gold"):
		character["gold"] = 100
	var cost := definition.price_gold
	var gold := int(character.get("gold", 0))
	if gold < cost:
		message_label.text = tr("UI_NOT_ENOUGH_GOLD")
		return
	var inventory_system = controller.get_inventory_system()
	if not inventory_system.can_add_to_chest(item):
		message_label.text = tr("UI_NOT_ENOUGH_CHEST_CAPACITY")
		return
	character["gold"] = gold - cost
	inventory_system.add_to_chest(item)
	controller.notify_inventory_changed()
	message_label.text = tr("UI_PURCHASED_ITEM") % definition.get_display_name()
	_update_player_inventory()
	_refresh_balance()

func _update_player_inventory() -> void:
	for child in player_inventory_list.get_children():
		child.queue_free()
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		return
	var system = controller.get_inventory_system()
	for item_index in range(system.chest.size()):
		var icon = InventoryItemIcon.new()
		icon.setup(system.chest[item_index], "chest", item_index)
		player_inventory_list.add_child(icon)

func _refresh_balance() -> void:
	var balance = RpgScreenStyle.get_managed_character()
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(balance.get("gold", 0)),
		int(balance.get("silver", 0)),
		int(balance.get("copper", 0)),
	]

func _get_item_description(definition: ItemDefinition) -> String:
	if definition.item_type == ItemDefinition.TYPE_WEAPON:
		return tr("UI_SHOP_WEAPON_DESCRIPTION") % [
			definition.damage,
			definition.attack_speed,
			definition.max_durability,
			definition.max_durability,
		]
	if definition.item_type in [ItemDefinition.TYPE_ARMOR, ItemDefinition.TYPE_SHIELD]:
		return tr("UI_SHOP_ARMOR_DESCRIPTION") % [
			definition.armor,
			definition.max_durability,
			definition.max_durability,
		]
	if definition.is_pouch():
		if definition.pouch_category == ItemDefinition.POUCH_CATEGORY_BANDAGE:
			return tr("UI_SHOP_POUCH_BANDAGE_DESCRIPTION")
		if definition.pouch_category == ItemDefinition.POUCH_CATEGORY_POTION_SCROLL:
			return tr("UI_SHOP_POUCH_POTION_SCROLL_DESCRIPTION")
	if definition.effect != null and not definition.effect.is_empty():
		return _format_effects(definition.effect)
	return tr("UI_SHOP_ITEM_WEIGHT") % definition.weight

func _format_effects(effect: ItemEffect) -> String:
	var lines: Array[String] = []
	if effect.heal > 0.0:
		lines.append(tr("UI_EFFECT_HEAL") % int(round(effect.heal)))
	if effect.mana > 0.0:
		lines.append(tr("UI_EFFECT_MANA") % int(round(effect.mana)))
	if effect.energy > 0.0:
		lines.append(tr("UI_EFFECT_ENERGY") % int(round(effect.energy)))
	if effect.power > 0.0:
		lines.append(tr("UI_EFFECT_POWER") % int(round(effect.power)))
	if effect.agility > 0.0:
		lines.append(tr("UI_EFFECT_AGILITY") % int(round(effect.agility)))
	if effect.duration > 0.0:
		lines.append(tr("UI_EFFECT_DURATION") % effect.duration)
	if effect.use_time > 0.0:
		lines.append(tr("UI_EFFECT_USE_TIME") % effect.use_time)
	return tr("UI_SHOP_EFFECTS") % ", ".join(lines)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_character_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn")

func _on_inventory_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
