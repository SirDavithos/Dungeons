extends Control

@onready var left_slots: VBoxContainer = $Margin/VBox/Body/LeftSlots
@onready var right_items: VBoxContainer = $Margin/VBox/Body/RightItems
@onready var capacity_label: Label = $Margin/VBox/CapacityLabel
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

var inventory_system: InventorySystem
var message_label: Label
var right_equipment_slots: VBoxContainer
var character_preview: PanelContainer
var preview_title: Label
var preview_portrait: Label
var gold_label: Label
var character_button: Button
var shop_button: Button
var lobby_button: Button
var items_scroll: ScrollContainer
var gameplay_overlay: bool = false
var close_callback: Callable

# La misma pantalla se usa desde el lobby y como superposición de la partida.
# En partida no debe cambiar de escena: el nivel queda pausado debajo.
func setup_gameplay_overlay(on_close: Callable) -> void:
	gameplay_overlay = true
	close_callback = on_close

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		var game_state = get_node_or_null("/root/GameState")
		if game_state != null and game_state.selected_character_slot >= 0:
			if not controller.activate_selected_character():
				push_error("Cannot open inventory: selected character inventory could not be activated.")
				return
		inventory_system = controller.get_inventory_system()
		if not controller.inventory_changed.is_connected(_refresh):
			controller.inventory_changed.connect(_refresh)
	else:
		inventory_system = InventorySystem.new()
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$Margin/VBox.add_child(message_label)
	_build_rpg_layout()
	RpgScreenStyle.style_button(back_button)
	back_button.visible = gameplay_overlay
	back_button.focus_mode = Control.FOCUS_ALL if gameplay_overlay else Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	_refresh()
	if gameplay_overlay:
		back_button.call_deferred("grab_focus")

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	_refresh()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_EQUIPMENT") if gameplay_overlay else tr("UI_EQUIPMENT_CHEST_TITLE")
	back_button.text = tr("UI_RETURN_TO_GAME") if gameplay_overlay else tr("UI_BACK")
	if preview_title != null:
		preview_title.text = tr("UI_CHARACTER")
	if preview_portrait != null:
		preview_portrait.text = "◆\n\n" + tr("UI_EQUIPMENT")
	if character_button != null:
		character_button.text = tr("UI_MY_CHARACTER")
	if shop_button != null:
		shop_button.text = tr("UI_SHOP")
	if lobby_button != null:
		lobby_button.text = tr("UI_TEAM_LOBBY")

func _build_rpg_layout() -> void:
	var body = $Margin/VBox/Body
	body.remove_child(left_slots)
	body.remove_child(right_items)
	left_slots.custom_minimum_size = Vector2(150.0, 0.0)
	left_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_items.custom_minimum_size = Vector2(300.0, 0.0)
	right_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_items.alignment = BoxContainer.ALIGNMENT_BEGIN
	right_equipment_slots = VBoxContainer.new()
	right_equipment_slots.custom_minimum_size = Vector2(150.0, 0.0)
	right_equipment_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_preview = RpgScreenStyle.make_panel("")
	preview_title = character_preview.get_child(0).get_child(0) as Label
	character_preview.custom_minimum_size = Vector2(180.0, 260.0)
	preview_portrait = Label.new()
	preview_portrait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_portrait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview_portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_portrait.add_theme_font_size_override("font_size", 30)
	character_preview.get_child(0).add_child(preview_portrait)
	var left_scroll = ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.add_child(left_slots)
	body.add_child(left_scroll)
	body.add_child(character_preview)
	var equipment_scroll = ScrollContainer.new()
	equipment_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equipment_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	equipment_scroll.add_child(right_equipment_slots)
	body.add_child(equipment_scroll)
	items_scroll = ScrollContainer.new()
	items_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	items_scroll.add_child(right_items)
	items_scroll.visible = not gameplay_overlay
	body.add_child(items_scroll)
	gold_label = Label.new()
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold_label.add_theme_font_size_override("font_size", 18)
	$Margin/VBox.add_child(gold_label)
	var nav = HBoxContainer.new()
	nav.name = "Navigation"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("separation", 8)
	character_button = RpgScreenStyle.make_nav_button("")
	shop_button = RpgScreenStyle.make_nav_button("")
	lobby_button = RpgScreenStyle.make_nav_button("")
	character_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Character/CharacterSheet.tscn"))
	shop_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn"))
	lobby_button.pressed.connect(_on_back_pressed)
	nav.add_child(character_button)
	nav.add_child(shop_button)
	nav.add_child(lobby_button)
	nav.visible = not gameplay_overlay
	$Margin/VBox.add_child(nav)
	if not gameplay_overlay:
		character_button.grab_focus()

func _refresh() -> void:
	if message_label != null:
		message_label.text = ""
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		inventory_system = controller.get_inventory_system()
	render_slots()
	render_items()
	if gameplay_overlay:
		capacity_label.text = tr("UI_CHEST_LOBBY_ONLY")
	else:
		capacity_label.text = tr("UI_CHEST_CAPACITY") % [
			inventory_system.get_chest_weight(),
			inventory_system.chest_weight_limit,
		]
	var balance = RpgScreenStyle.get_selected_character()
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(balance.get("gold", 0)),
		int(balance.get("silver", 0)),
		int(balance.get("copper", 0)),
	]

func render_slots() -> void:
	for child in left_slots.get_children():
		child.queue_free()
	for child in right_equipment_slots.get_children():
		child.queue_free()
	for slot_name in inventory_system.EQUIPMENT_SLOTS:
		var slot = InventorySlotControl.new()
		slot.setup(slot_name, inventory_system.get_slot_label(slot_name), inventory_system.equipped.get(slot_name), Callable(inventory_system, "can_equip"))
		slot.item_dropped.connect(_on_item_dropped)
		if slot_name.begins_with("weapon") or slot_name.begins_with("belt") or slot_name.begins_with("ring"):
			right_equipment_slots.add_child(slot)
		else:
			left_slots.add_child(slot)

func render_items() -> void:
	for child in right_items.get_children():
		child.queue_free()
	# En partida el cofre no se abre: solo se gestiona el equipo puesto. El
	# contenedor único se administra desde el lobby.
	if gameplay_overlay:
		return
	# Arrastrar un objeto equipado aquí lo devuelve al cofre.
	var unequip_drop = InventoryDropArea.new()
	unequip_drop.setup(["equipped"])
	unequip_drop.custom_minimum_size = Vector2(0.0, 52.0)
	unequip_drop.item_dropped.connect(_on_unequip_drop)
	var drop_label = Label.new()
	drop_label.text = tr("UI_DROP_TO_UNEQUIP")
	drop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unequip_drop.add_child(drop_label)
	right_items.add_child(unequip_drop)
	_add_section_label(tr("UI_CHEST_TITLE"), right_items)
	if inventory_system.chest.is_empty():
		var empty_label = Label.new()
		empty_label.text = tr("UI_CHEST_EMPTY")
		empty_label.modulate = Color(0.75, 0.72, 0.66)
		right_items.add_child(empty_label)
	else:
		for item_index in range(inventory_system.chest.size()):
			_add_item_icon(inventory_system.chest[item_index], "chest", item_index)

func _add_section_label(text: String, parent: Control) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	parent.add_child(label)

func _add_item_icon(item: ItemInstance, source_container: String, item_index: int) -> void:
	var icon = InventoryItemIcon.new()
	icon.setup(item, source_container, item_index)
	icon.item_activated.connect(_on_item_activated)
	if source_container == "chest":
		icon.tooltip_text = tr("UI_DOUBLE_CLICK_TO_EQUIP")
	right_items.add_child(icon)

func _on_item_dropped(slot_name: String, drag_data: Dictionary) -> void:
	var item := drag_data.get("item") as ItemInstance
	if item == null:
		return
	var source_container := str(drag_data.get("source_container", ""))
	var source_index = drag_data.get("source_index", -1)
	if gameplay_overlay and source_container == "chest":
		return
	if source_container == "equipped":
		inventory_system.unequip_slot(str(source_index))
	if not inventory_system.equip_item(item, slot_name):
		if source_container == "equipped":
			inventory_system.equip_item(item, str(source_index))
		_show_message("UI_SLOT_REJECTS_ITEM")
		return
	if source_container == "chest":
		var chest_index := int(source_index)
		if chest_index >= 0 and chest_index < inventory_system.chest.size() and inventory_system.chest[chest_index] == item:
			inventory_system.chest.remove_at(chest_index)
		else:
			var found_index := inventory_system.chest.find(item)
			if found_index >= 0:
				inventory_system.chest.remove_at(found_index)
	_notify_changed()

func _on_item_activated(source_container: String, item_index: int) -> void:
	if gameplay_overlay:
		return
	if source_container == "chest":
		_try_equip_from_chest(item_index)

# En el lobby, el doble clic sobre el cofre equipa en la primera ranura
# compatible. El cofre es el único contenedor, así que no se mueve a ninguna
# lista de inventario intermedia.
func _try_equip_from_chest(item_index: int) -> void:
	if gameplay_overlay:
		return
	if item_index < 0 or item_index >= inventory_system.chest.size():
		return
	var item := inventory_system.chest[item_index]
	for slot_name in inventory_system.EQUIPMENT_SLOTS:
		if not inventory_system.can_equip(item, slot_name):
			continue
		if not inventory_system.equip_item(item, slot_name):
			continue
		inventory_system.chest.remove_at(item_index)
		_notify_changed()
		return
	_show_message("UI_ITEM_NOT_EQUIPPABLE")

func _notify_changed() -> void:
	var controller = get_node_or_null("/root/InventoryController")
	if controller != null:
		controller.notify_inventory_changed()
	else:
		_refresh()

func _show_message(translation_key: String) -> void:
	if message_label != null:
		message_label.text = tr(translation_key)

func _unhandled_input(event: InputEvent) -> void:
	if gameplay_overlay and InputMap.has_action("open_inventory") and event.is_action_pressed("open_inventory"):
		_mark_input_handled()
		_on_back_pressed()
		return
	if event.is_action_pressed("ui_cancel"):
		_mark_input_handled()
		_on_back_pressed()

# En el lobby, `_on_back_pressed()` cambia de escena y el nodo puede salir del
# árbol antes de la siguiente línea. Hay que marcar el evento antes de cerrar.
func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()

func _on_unequip_drop(drag_data: Dictionary) -> void:
	if gameplay_overlay:
		return
	if str(drag_data.get("source_container", "")) != "equipped":
		return
	var slot_name := str(drag_data.get("source_index", ""))
	var item := inventory_system.equipped.get(slot_name) as ItemInstance
	if item == null:
		return
	if not inventory_system.can_add_to_chest(item):
		_show_message("UI_CHEST_FULL")
		return
	inventory_system.unequip_slot(slot_name)
	inventory_system.chest.append(item)
	_notify_changed()

func _on_back_pressed() -> void:
	if gameplay_overlay:
		if close_callback.is_valid():
			close_callback.call()
		return
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
