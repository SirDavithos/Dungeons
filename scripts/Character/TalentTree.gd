extends Control

## Pantalla del árbol de talentos. Gasta puntos, entrega el kit de la raíz y
## permite reiniciar los talentos no raíz pagando oro. No combate ni equipa:
## solo escribe en el diccionario del personaje y guarda.

const TalentCatalogSystem = preload("res://scripts/Systems/Talents/TalentCatalog.gd")

@onready var title_label: Label = %Title
@onready var header_label: Label = %Header
@onready var tree_title: Label = %TreeTitle
@onready var tree_list: VBoxContainer = %TreeList
@onready var shared_title: Label = %SharedTitle
@onready var shared_list: VBoxContainer = %SharedList
@onready var detail_title: Label = %DetailTitle
@onready var detail_body: Label = %DetailBody
@onready var status_label: Label = %StatusLabel
@onready var unlock_button: Button = %UnlockButton
@onready var respec_button: Button = %RespecButton
@onready var back_button: Button = %BackButton
@onready var tree_panel: PanelContainer = %TreePanel
@onready var side_panel: PanelContainer = %SidePanel

var character: Dictionary = {}
var selected_talent_id: String = ""
var respec_dialog: ConfirmationDialog

func _ready() -> void:
	character = RpgScreenStyle.get_managed_character()
	if character.is_empty():
		push_error("TalentTree: no hay personaje seleccionado.")
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	tree_panel.add_theme_stylebox_override("panel", RpgScreenStyle.panel_style())
	side_panel.add_theme_stylebox_override("panel", RpgScreenStyle.panel_style())
	for button in [unlock_button, respec_button, back_button]:
		RpgScreenStyle.style_button(button)
	unlock_button.pressed.connect(_on_unlock_pressed)
	respec_button.pressed.connect(_on_respec_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_refresh()
	_focus_first_node()

func _on_language_changed(_locale_code: String) -> void:
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _refresh() -> void:
	_apply_language_labels()
	_build_talent_lists()
	_update_detail()
	_update_buttons()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_TALENT_TREE_TITLE")
	var tree_id := str(character.get("talent_tree_id", ""))
	var tree_name := TalentCatalogSystem.get_tree_name(tree_id)
	var level := int(character.get("level", 1))
	var points := int(character.get("talent_points", 0))
	header_label.text = "%s   %s   %s   %s" % [
		str(character.get("name", tr("UI_CHARACTER"))),
		tr("UI_TALENT_LEVEL") % level,
		tr("UI_TALENT_POINTS") % points,
		RpgScreenStyle.gold_text(),
	]
	tree_title.text = tr("UI_TALENT_TREE_HEADER") % tree_name
	shared_title.text = tr("UI_TALENT_SHARED_TITLE")
	unlock_button.text = tr("UI_TALENT_UNLOCK")
	back_button.text = tr("UI_TALENT_BACK")
	var requires_root := _requires_root_talent()
	back_button.disabled = requires_root
	if requires_root:
		status_label.text = tr("UI_TALENT_ROOT_HINT")
	elif status_label.text.is_empty():
		status_label.text = ""
	respec_button.text = tr("UI_TALENT_RESPEC") % TalentCatalogSystem.get_respec_cost(character)

func _build_talent_lists() -> void:
	for child in tree_list.get_children():
		child.queue_free()
	for child in shared_list.get_children():
		child.queue_free()
	var tree_id := str(character.get("talent_tree_id", ""))
	var tiers: Dictionary = {}
	for definition in TalentCatalogSystem.get_tree_talents(tree_id):
		if not tiers.has(definition.tier):
			tiers[definition.tier] = []
		tiers[definition.tier].append(definition)
	var tier_keys := tiers.keys()
	tier_keys.sort()
	for tier in tier_keys:
		for definition in tiers[tier]:
			tree_list.add_child(_make_talent_button(definition))
	for definition in TalentCatalogSystem.get_shared_talents():
		shared_list.add_child(_make_talent_button(definition))

func _make_talent_button(definition: TalentDefinition) -> Button:
	var button := Button.new()
	var owned: bool = definition.id in character.get("unlocked_talents", [])
	var text: String = tr(definition.name_key)
	if definition.is_root():
		text = "★ " + text
	if definition.min_level > 1:
		text += "  (%s)" % (tr("UI_TALENT_LEVEL") % definition.min_level).to_lower()
	if owned:
		text += "  ✓"
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
	button.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.78))
	if owned:
		button.modulate = Color(0.6, 1.0, 0.6)
	elif not TalentCatalogSystem.get_unlock_block_reason(character, definition.id).is_empty():
		button.modulate = Color(0.62, 0.62, 0.62)
	button.tooltip_text = tr(definition.description_key)
	button.pressed.connect(func(): _select_talent(definition.id))
	return button

func _select_talent(talent_id: String) -> void:
	selected_talent_id = talent_id
	status_label.text = ""
	_update_detail()
	_update_buttons()

func _update_detail() -> void:
	var definition := TalentCatalogSystem.get_definition(selected_talent_id)
	if definition == null:
		detail_title.text = tr("UI_TALENT_TREE_TITLE")
		detail_body.text = tr("UI_TALENT_SELECT_HINT")
		return
	var lines: PackedStringArray = [tr(definition.description_key)]
	var bonus_text := TalentCatalogSystem.describe_bonuses(definition.bonuses)
	if not bonus_text.is_empty():
		lines.append("")
		lines.append(bonus_text)
	if definition.is_root() and definition.starting_kit != null:
		lines.append("")
		lines.append(tr("UI_TALENT_ROOT_KIT"))
		lines.append(_kit_description(definition.starting_kit))
	var reason := TalentCatalogSystem.get_unlock_block_reason(character, definition.id)
	if not reason.is_empty():
		lines.append("")
		lines.append(reason)
	else:
		lines.append("")
		lines.append(tr("UI_TALENT_COST"))
	detail_title.text = tr(definition.name_key)
	detail_body.text = "\n".join(lines)

func _kit_description(starting_kit: StartingKit) -> String:
	var names: PackedStringArray = []
	for item_id in starting_kit.item_ids:
		names.append(_item_name(str(item_id)))
	for slot_name in starting_kit.equipped:
		names.append(_item_name(str(starting_kit.equipped[slot_name])))
	return ", ".join(names)

func _item_name(item_id: String) -> String:
	var definition := ItemCatalog.get_definition(item_id)
	return definition.get_display_name() if definition != null else item_id

func _update_buttons() -> void:
	var definition := TalentCatalogSystem.get_definition(selected_talent_id)
	unlock_button.visible = definition != null and not definition.id in character.get("unlocked_talents", [])
	unlock_button.disabled = definition == null or not TalentCatalogSystem.can_unlock(character, definition.id)
	respec_button.disabled = TalentCatalogSystem.get_refundable_talents(character).is_empty()
	back_button.disabled = not TalentCatalogSystem.has_root(character)

func _on_unlock_pressed() -> void:
	var definition := TalentCatalogSystem.get_definition(selected_talent_id)
	if definition == null:
		return
	var reason := TalentCatalogSystem.get_unlock_block_reason(character, definition.id)
	if not reason.is_empty():
		status_label.text = reason
		return
	var unlocked: Array = character.get("unlocked_talents", [])
	unlocked.append(definition.id)
	character["unlocked_talents"] = unlocked
	if definition.is_root():
		_grant_starting_kit(definition)
	character["talent_points"] = maxi(0, int(character.get("level", 1)) - unlocked.size())
	var manager = get_node_or_null("/root/CharacterManager")
	if manager != null:
		manager.save_now()
	status_label.text = "%s: %s" % [tr("UI_TALENT_OWNED"), tr(definition.name_key)]
	_refresh()

## El kit se aplica una sola vez. Los personajes antiguos ya traen su equipo
## (starting_kit_applied) y conservan su kit: la raíz solo cuenta como talento.
func _grant_starting_kit(definition: TalentDefinition) -> void:
	if definition.starting_kit == null:
		return
	if bool(character.get("starting_kit_applied", false)):
		return
	var controller = get_node_or_null("/root/InventoryController")
	var game_state = get_node_or_null("/root/GameState")
	if controller == null or game_state == null:
		push_error("TalentTree: falta InventoryController o GameState para entregar el kit.")
		return
	# Activar antes de fijar la ruta: si el controlador crea el inventario con
	# starting_kit_path ya escrito, el kit se aplicaría dos veces.
	if not controller.activate_character(RpgScreenStyle.get_managed_character_slot()):
		push_error("TalentTree: no se pudo activar el inventario del personaje.")
		return
	character["starting_kit_path"] = definition.starting_kit.resource_path
	controller.get_inventory_system().apply_starting_kit(definition.starting_kit)
	character["starting_kit_applied"] = true
	controller.notify_inventory_changed()

func _on_respec_pressed() -> void:
	var cost := TalentCatalogSystem.get_respec_cost(character)
	if cost <= 0:
		status_label.text = tr("UI_TALENT_RESPEC_NONE")
		return
	if int(character.get("gold", 0)) < cost:
		status_label.text = tr("UI_TALENT_RESPEC_GOLD") % cost
		return
	if respec_dialog == null:
		respec_dialog = ConfirmationDialog.new()
		respec_dialog.confirmed.connect(_on_respec_confirmed)
		add_child(respec_dialog)
	respec_dialog.title = tr("UI_TALENT_TREE_TITLE")
	respec_dialog.dialog_text = tr("UI_TALENT_RESPEC_CONFIRM") % cost
	respec_dialog.ok_button_text = tr("UI_TALENT_RESPEC") % cost
	respec_dialog.popup_centered()

func _on_respec_confirmed() -> void:
	var cost := TalentCatalogSystem.get_respec_cost(character)
	if cost <= 0 or int(character.get("gold", 0)) < cost:
		status_label.text = tr("UI_TALENT_RESPEC_GOLD") % cost
		return
	var kept: Array = []
	for talent_id in character.get("unlocked_talents", []):
		var definition := TalentCatalogSystem.get_definition(str(talent_id))
		if definition != null and definition.is_root():
			kept.append(str(talent_id))
	character["unlocked_talents"] = kept
	character["gold"] = int(character.get("gold", 0)) - cost
	character["talent_points"] = maxi(0, int(character.get("level", 1)) - kept.size())
	var manager = get_node_or_null("/root/CharacterManager")
	if manager != null:
		manager.save_now()
	selected_talent_id = ""
	status_label.text = ""
	_refresh()

func _on_back_pressed() -> void:
	if _requires_root_talent():
		status_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

## La raíz es obligatoria para el personaje jugable, pero un bot administrado
## desde el lobby puede salir sin elegirla.
func _requires_root_talent() -> bool:
	return not TalentCatalogSystem.has_root(character) and not RpgScreenStyle.is_managing_other_character()

func _focus_first_node() -> void:
	call_deferred("_focus_first_node_deferred")

func _focus_first_node_deferred() -> void:
	for container in [tree_list, shared_list]:
		for node in container.get_children():
			if node is Button and not node.is_queued_for_deletion():
				node.grab_focus()
				return
	back_button.grab_focus()
