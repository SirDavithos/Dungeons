extends Control

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_name: Label = $Margin/VBox/CharacterName
@onready var portrait_panel: PanelContainer = %PortraitPanel
@onready var portrait_panel_title: Label = %PortraitTitle
@onready var portrait_label: Label = %PortraitLabel
@onready var info_panel: PanelContainer = %InfoPanel
@onready var stats_panel_title: Label = %StatsTitle
@onready var stats_label: Label = %StatsLabel
@onready var talents_panel: PanelContainer = %TalentsPanel
@onready var talents_panel_title: Label = %TalentsTitle
@onready var talent_points_label: Label = %TalentPointsLabel
@onready var talent_input_hint: Label = %TalentInputHint
@onready var tree_view: TalentTreeView = %TalentTreeView
@onready var talent_detail_label: Label = %TalentDetailLabel
@onready var abilities_title: Label = %AbilitiesTitle
@onready var abilities_hint: Label = %AbilitiesHint
@onready var ability_slot_0: Button = %AbilitySlot0
@onready var ability_slot_1: Button = %AbilitySlot1
@onready var ability_slot_2: Button = %AbilitySlot2
@onready var ability_slot_3: Button = %AbilitySlot3
@onready var learned_abilities_box: VBoxContainer = %LearnedAbilities
@onready var talent_status_label: Label = %TalentStatusLabel
@onready var restore_button: Button = %RestoreButton
@onready var reset_button: Button = %ResetButton
@onready var save_button: Button = %SaveButton
@onready var gold_label: Label = %GoldLabel
@onready var inventory_button: Button = %InventoryButton
@onready var shop_button: Button = %ShopButton
@onready var lobby_button: Button = %LobbyButton
@onready var back_button: Button = %BackButton
@onready var reset_dialog: ConfirmationDialog = %ResetDialog

var character_data: Dictionary = {}
var draft: Dictionary = {}
var is_dirty: bool = false
var selected_ability_slot: int = 0
var ability_slot_buttons: Array = []

func _ready() -> void:
	character_data = RpgScreenStyle.get_managed_character()
	if character_data.is_empty():
		push_error("CharacterSheet: no hay personaje seleccionado para administrar.")
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	draft = character_data.duplicate(true)
	TalentCatalog.sync_talent_points(draft)
	draft["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(draft)
	ability_slot_buttons = [ability_slot_0, ability_slot_1, ability_slot_2, ability_slot_3]
	for slot_button in ability_slot_buttons:
		RpgScreenStyle.style_nav_button(slot_button)
	for panel in [portrait_panel, info_panel, talents_panel]:
		panel.add_theme_stylebox_override("panel", RpgScreenStyle.panel_style())
	for button in [restore_button, reset_button, save_button, inventory_button, shop_button, lobby_button]:
		RpgScreenStyle.style_nav_button(button)
	tree_view.setup(draft, _tree_ids_for_draft(), true)
	RpgScreenStyle.style_button(back_button)
	back_button.focus_mode = Control.FOCUS_NONE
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
	abilities_title.text = tr("UI_ABILITIES")
	abilities_hint.text = tr("UI_ABILITY_ASSIGN_HINT")
	talent_detail_label.text = tr("UI_TALENT_SELECT_HINT")
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(draft.get("gold", 0)),
		int(draft.get("silver", 0)),
		int(draft.get("copper", 0)),
	]
	if tree_view != null:
		tree_view.refresh()
	_refresh_abilities_ui()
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
	var saved_assigned: Array = TalentCatalog.sanitize_assigned_abilities(character_data)
	return (
		draft_talents != saved_talents
		or int(draft.get("talent_points", 0)) != int(character_data.get("talent_points", 0))
		or str(draft.get("talent_tree_id", "")) != str(character_data.get("talent_tree_id", ""))
		or draft.get("assigned_abilities", []) != saved_assigned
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

func _on_talent_focused(talent_id: String) -> void:
	talent_detail_label.text = TalentCatalog.describe_talent(draft, talent_id)

func _on_talent_draft_changed() -> void:
	# Aprender/desaprender talentos puede invalidar asignaciones vigentes.
	draft["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(draft)
	_refresh_stats()
	_refresh_talent_header()
	_refresh_abilities_ui()
	_update_dirty_state()

func _on_ability_slot_pressed(slot_index: int) -> void:
	selected_ability_slot = clampi(slot_index, 0, 3)
	_refresh_abilities_ui()

func _on_learned_ability_pressed(ability_id: String) -> void:
	var assigned: Array = TalentCatalog.sanitize_assigned_abilities(draft)
	var existing_index := assigned.find(ability_id)
	if existing_index >= 0:
		assigned[existing_index] = ""
	else:
		assigned[selected_ability_slot] = ability_id
	draft["assigned_abilities"] = assigned
	_refresh_abilities_ui()
	_update_dirty_state()

func _refresh_abilities_ui() -> void:
	if abilities_title == null or learned_abilities_box == null:
		return
	var assigned: Array = draft.get("assigned_abilities", ["", "", "", ""])
	for index in range(4):
		var button := ability_slot_buttons[index] as Button
		if button == null:
			continue
		var ability_id := str(assigned[index]) if index < assigned.size() else ""
		var label := AbilityCatalog.get_display_name(ability_id) if not ability_id.is_empty() else tr("UI_ABILITY_SLOT_EMPTY")
		button.text = "%s: %s" % [AbilityExecutor.SLOT_KEYS[index], label]
		button.modulate = Color(1.0, 0.9, 0.6) if index == selected_ability_slot else Color.WHITE
	for child in learned_abilities_box.get_children():
		child.queue_free()
	var learned := TalentCatalog.get_learned_abilities(draft)
	if learned.is_empty():
		var empty_label := Label.new()
		empty_label.text = tr("UI_NO_LEARNED_ABILITIES")
		learned_abilities_box.add_child(empty_label)
		return
	for ability_id in learned:
		var button := Button.new()
		button.text = AbilityCatalog.get_display_name(ability_id) + (" ✓" if ability_id in assigned else "")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		RpgScreenStyle.style_nav_button(button)
		button.pressed.connect(_on_learned_ability_pressed.bind(ability_id))
		learned_abilities_box.add_child(button)

func _on_talent_status(message: String) -> void:
	talent_status_label.text = message

func _on_restore_pressed() -> void:
	var removed := tree_view.respec()
	if removed <= 0:
		talent_status_label.text = tr("UI_TALENT_RESTORE_NONE")
		return
	talent_status_label.text = tr("UI_TALENT_RESTORE_DONE") % removed
	draft["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(draft)
	_refresh_abilities_ui()
	_update_dirty_state()

func _on_reset_pressed() -> void:
	if not _has_draft_changes():
		talent_status_label.text = tr("UI_TALENT_NO_CHANGES")
		return
	reset_dialog.title = tr("UI_TALENT_RESET")
	reset_dialog.dialog_text = tr("UI_TALENT_RESET_CONFIRM")
	reset_dialog.ok_button_text = tr("UI_TALENT_RESET")
	reset_dialog.popup_centered()

func _on_reset_confirmed() -> void:
	draft = character_data.duplicate(true)
	TalentCatalog.sync_talent_points(draft)
	draft["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(draft)
	tree_view.setup(draft, _tree_ids_for_draft(), true)
	_refresh_abilities_ui()
	talent_detail_label.text = tr("UI_TALENT_SELECT_HINT")
	_refresh_talent_header()
	_refresh_stats()
	_update_dirty_state()
	talent_status_label.text = tr("UI_TALENT_DISCARDED")
	tree_view.focus_first()

func _on_save_pressed() -> void:
	var was_applied := bool(character_data.get("starting_kit_applied", false))
	character_data["unlocked_talents"] = draft.get("unlocked_talents", []).duplicate()
	character_data["assigned_abilities"] = TalentCatalog.sanitize_assigned_abilities(draft).duplicate()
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
		if reset_dialog.visible:
			return
		_on_back_pressed()

func _on_inventory_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn")

func _on_back_pressed() -> void:
	if is_dirty:
		talent_status_label.text = tr("UI_TALENT_SAVE_FIRST")
		return
	if not TalentCatalog.has_root(draft) and not RpgScreenStyle.is_managing_other_character():
		talent_status_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
