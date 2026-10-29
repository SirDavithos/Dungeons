extends Control

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_name: Label = $Margin/VBox/CharacterName
@onready var stats_label: Label = $Margin/VBox/StatsPanel/StatsLabel
@onready var back_button: Button = %BackButton

var character_data: Dictionary = {}
var draft: Dictionary = {}
var portrait_label: Label
var gold_label: Label
var stats_panel_title: Label
var talents_panel_title: Label
var portrait_panel_title: Label
var inventory_button: Button
var shop_button: Button
var lobby_button: Button
var talent_points_label: Label
var talent_input_hint: Label
var talent_detail_label: Label
var talent_status_label: Label
var restore_button: Button
var reset_button: Button
var save_button: Button
var tree_view: TalentTreeView
var reset_dialog: ConfirmationDialog
var is_dirty: bool = false

func _ready() -> void:
	character_data = RpgScreenStyle.get_managed_character()
	if character_data.is_empty():
		push_error("CharacterSheet: no hay personaje seleccionado para administrar.")
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	draft = character_data.duplicate(true)
	TalentCatalog.sync_talent_points(draft)
	_build_rpg_layout()
	RpgScreenStyle.style_button(back_button)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	tree_view.focus_first()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	tree_view.focus_first()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_MANAGE_CHARACTER") if RpgScreenStyle.is_managing_other_character() else tr("UI_MY_CHARACTER")
	character_name.text = character_data.get("name", tr("UI_CHARACTER"))
	stats_panel_title.text = tr("UI_CHARACTER_INFORMATION")
	portrait_panel_title.text = tr("UI_PORTRAIT")
	talents_panel_title.text = tr("UI_TALENTS")
	portrait_label.text = "◆\n\n" + character_name.text
	inventory_button.text = tr("UI_INVENTORY")
	shop_button.text = tr("UI_SHOP")
	lobby_button.text = tr("UI_TEAM_LOBBY")
	back_button.text = tr("UI_BACK")
	restore_button.text = tr("UI_TALENT_RESTORE")
	reset_button.text = tr("UI_TALENT_RESET")
	save_button.text = tr("UI_TALENT_SAVE")
	talent_input_hint.text = tr("UI_TALENT_INPUT_HINT")
	talent_detail_label.text = tr("UI_TALENT_SELECT_HINT")
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(draft.get("gold", 0)),
		int(draft.get("silver", 0)),
		int(draft.get("copper", 0)),
	]
	if tree_view != null:
		tree_view.refresh()
	_refresh_talent_header()
	_refresh_stats()
	_update_dirty_state()

func _refresh_stats() -> void:
	var stats := TalentCatalog.effective_stats(draft)
	stats_label.text = "%s\n%s\n%s\n%s\n%s\n%s\n%s" % [
		tr("UI_STAT_HEALTH") % stats.get("max_health", 100),
		tr("UI_STAT_MANA") % stats.get("max_mana", 80),
		tr("UI_STAT_ENERGY") % stats.get("max_energy", 100),
		tr("UI_STAT_RESISTANCE") % stats.get("resistance", 10),
		tr("UI_STAT_POWER") % stats.get("power", 10),
		tr("UI_STAT_AGILITY") % stats.get("agility", 10),
		tr("UI_CHARACTER_ARCHETYPE") % _localized_archetype(str(draft.get("archetype", "físico"))),
	]

func _localized_archetype(archetype: String) -> String:
	match archetype.to_lower():
		"físico", "fisico", "physical":
			return tr("UI_ARCHETYPE_PHYSICAL")
		"mágico", "magico", "magical":
			return tr("UI_ARCHETYPE_MAGICAL")
	return archetype.capitalize()

func _refresh_talent_header() -> void:
	talent_points_label.text = tr("UI_AVAILABLE_TALENT_POINTS") % int(draft.get("talent_points", 0))
	restore_button.disabled = TalentCatalog.get_refundable_talents(draft).is_empty()

func _update_dirty_state() -> void:
	is_dirty = _has_draft_changes()
	reset_button.disabled = not is_dirty
	save_button.disabled = not is_dirty
	talent_status_label.text = tr("UI_TALENT_DRAFT_DIRTY") if is_dirty else ""

func _has_draft_changes() -> bool:
	var draft_talents: Array = draft.get("unlocked_talents", [])
	var saved_talents: Array = character_data.get("unlocked_talents", [])
	return (
		draft_talents != saved_talents
		or int(draft.get("talent_points", 0)) != int(character_data.get("talent_points", 0))
		or str(draft.get("talent_tree_id", "")) != str(character_data.get("talent_tree_id", ""))
	)

func _active_tree_id() -> String:
	var unlocked = draft.get("unlocked_talents", [])
	if unlocked is Array:
		for talent_id in unlocked:
			var definition := TalentCatalog.get_definition(str(talent_id))
			if definition != null and definition.is_root():
				return definition.tree_id
	return str(draft.get("talent_tree_id", ""))

## La ficha muestra todas las ramas del arquetipo, no solo la elegida. La rama
## activa se añade si viene de un guardado antiguo y no está en la lista.
func _tree_ids_for_draft() -> Array[String]:
	var ids := TalentCatalog.get_tree_ids_for_archetype(str(draft.get("archetype", "físico")))
	var active_tree := _active_tree_id()
	if not active_tree.is_empty() and not active_tree in ids:
		ids.append(active_tree)
	return ids

func _build_rpg_layout() -> void:
	var vbox = $Margin/VBox
	var stats_panel = $Margin/VBox/StatsPanel
	var scene_talents_panel = $Margin/VBox/TalentsPanel
	vbox.remove_child(stats_panel)
	vbox.remove_child(scene_talents_panel)
	scene_talents_panel.queue_free()
	vbox.remove_child(back_button)
	var body = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var portrait_panel = RpgScreenStyle.make_panel("")
	portrait_panel_title = portrait_panel.get_child(0).get_child(0) as Label
	portrait_panel.custom_minimum_size = Vector2(160.0, 360.0)
	portrait_label = Label.new()
	portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	portrait_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_label.add_theme_font_size_override("font_size", 30)
	portrait_panel.get_child(0).add_child(portrait_label)
	body.add_child(portrait_panel)
	var info_panel = RpgScreenStyle.make_panel("")
	stats_panel_title = info_panel.get_child(0).get_child(0) as Label
	info_panel.custom_minimum_size = Vector2(200.0, 360.0)
	info_panel.get_child(0).add_child(stats_panel)
	body.add_child(info_panel)
	var talents_wrapper = RpgScreenStyle.make_panel("")
	talents_panel_title = talents_wrapper.get_child(0).get_child(0) as Label
	talents_wrapper.custom_minimum_size = Vector2(734.0, 360.0)
	talents_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var talents_box = talents_wrapper.get_child(0) as VBoxContainer
	talent_points_label = Label.new()
	talent_points_label.add_theme_font_size_override("font_size", 18)
	talents_box.add_child(talent_points_label)
	talent_input_hint = Label.new()
	talent_input_hint.text = tr("UI_TALENT_INPUT_HINT")
	talent_input_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talent_input_hint.add_theme_font_size_override("font_size", 13)
	talent_input_hint.modulate = Color(0.78, 0.72, 0.62)
	talents_box.add_child(talent_input_hint)
	var tree_scroll := ScrollContainer.new()
	tree_scroll.custom_minimum_size = Vector2(0.0, 220.0)
	tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tree_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tree_view = TalentTreeView.new()
	tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_view.setup(draft, _tree_ids_for_draft(), true)
	tree_view.talent_focused.connect(_on_talent_focused)
	tree_view.draft_changed.connect(_on_talent_draft_changed)
	tree_view.status_message.connect(_on_talent_status)
	tree_scroll.add_child(tree_view)
	talents_box.add_child(tree_scroll)
	talent_detail_label = Label.new()
	talent_detail_label.custom_minimum_size = Vector2(0.0, 60.0)
	talent_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talent_detail_label.add_theme_font_size_override("font_size", 13)
	talents_box.add_child(talent_detail_label)
	talent_status_label = Label.new()
	talent_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talent_status_label.add_theme_font_size_override("font_size", 13)
	talent_status_label.modulate = Color(1.0, 0.85, 0.55)
	talents_box.add_child(talent_status_label)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	restore_button = RpgScreenStyle.make_nav_button("")
	reset_button = RpgScreenStyle.make_nav_button("")
	save_button = RpgScreenStyle.make_nav_button("")
	restore_button.pressed.connect(_on_restore_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	save_button.pressed.connect(_on_save_pressed)
	action_row.add_child(restore_button)
	action_row.add_child(reset_button)
	action_row.add_child(save_button)
	talents_box.add_child(action_row)
	body.add_child(talents_wrapper)
	vbox.add_child(body)
	gold_label = Label.new()
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(gold_label)
	var nav = HBoxContainer.new()
	nav.name = "Navigation"
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_constant_override("separation", 8)
	inventory_button = RpgScreenStyle.make_nav_button("")
	shop_button = RpgScreenStyle.make_nav_button("")
	lobby_button = RpgScreenStyle.make_nav_button("")
	inventory_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn"))
	shop_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn"))
	lobby_button.pressed.connect(_on_back_pressed)
	nav.add_child(inventory_button)
	nav.add_child(shop_button)
	nav.add_child(lobby_button)
	vbox.add_child(nav)

func _on_talent_focused(talent_id: String) -> void:
	talent_detail_label.text = TalentCatalog.describe_talent(draft, talent_id)

func _on_talent_draft_changed() -> void:
	_refresh_stats()
	_refresh_talent_header()
	_update_dirty_state()

func _on_talent_status(message: String) -> void:
	talent_status_label.text = message

func _on_restore_pressed() -> void:
	var removed := tree_view.respec()
	if removed <= 0:
		talent_status_label.text = tr("UI_TALENT_RESTORE_NONE")
		return
	talent_status_label.text = tr("UI_TALENT_RESTORE_DONE") % removed

func _on_reset_pressed() -> void:
	if not _has_draft_changes():
		talent_status_label.text = tr("UI_TALENT_NO_CHANGES")
		return
	if reset_dialog == null:
		reset_dialog = ConfirmationDialog.new()
		reset_dialog.confirmed.connect(_on_reset_confirmed)
		add_child(reset_dialog)
	reset_dialog.title = tr("UI_TALENT_RESET")
	reset_dialog.dialog_text = tr("UI_TALENT_RESET_CONFIRM")
	reset_dialog.ok_button_text = tr("UI_TALENT_RESET")
	reset_dialog.popup_centered()

func _on_reset_confirmed() -> void:
	draft = character_data.duplicate(true)
	TalentCatalog.sync_talent_points(draft)
	tree_view.setup(draft, _tree_ids_for_draft(), true)
	talent_detail_label.text = tr("UI_TALENT_SELECT_HINT")
	_refresh_talent_header()
	_refresh_stats()
	_update_dirty_state()
	talent_status_label.text = tr("UI_TALENT_DISCARDED")
	tree_view.focus_first()

func _on_save_pressed() -> void:
	var was_applied := bool(character_data.get("starting_kit_applied", false))
	character_data["unlocked_talents"] = draft.get("unlocked_talents", []).duplicate()
	character_data["talent_points"] = int(draft.get("talent_points", 0))
	character_data["talent_tree_id"] = str(draft.get("talent_tree_id", ""))
	var root := TalentCatalog.get_root(str(character_data.get("talent_tree_id", "")))
	if root != null and root.starting_kit != null and not was_applied:
		_grant_starting_kit(root)
	var manager = get_node_or_null("/root/CharacterManager")
	if manager != null:
		manager.save_now()
	_update_dirty_state()
	_refresh_talent_header()
	_refresh_stats()
	talent_status_label.text = tr("UI_TALENT_SAVED")

## El kit se aplica una sola vez, al guardar la primera raíz. Igual que el
## antiguo árbol, activa el inventario del perfil administrado (jugador o bot).
func _grant_starting_kit(root: TalentDefinition) -> void:
	if root == null or root.starting_kit == null:
		return
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		push_error("CharacterSheet: falta InventoryController para entregar el kit.")
		return
	var slot := RpgScreenStyle.get_managed_character_slot()
	if not controller.activate_character(slot):
		push_error("CharacterSheet: no se pudo activar el inventario del personaje.")
		return
	character_data["starting_kit_path"] = root.starting_kit.resource_path
	controller.get_inventory_system().apply_starting_kit(root.starting_kit)
	character_data["starting_kit_applied"] = true
	controller.notify_inventory_changed()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if reset_dialog != null and reset_dialog.visible:
			return
		_on_back_pressed()

func _on_back_pressed() -> void:
	if is_dirty:
		talent_status_label.text = tr("UI_TALENT_SAVE_FIRST")
		return
	if not TalentCatalog.has_root(draft) and not RpgScreenStyle.is_managing_other_character():
		talent_status_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
