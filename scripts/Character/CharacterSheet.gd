extends Control

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_name: Label = $Margin/VBox/CharacterName
@onready var stats_label: Label = $Margin/VBox/StatsPanel/StatsLabel
@onready var talents_label: Label = $Margin/VBox/TalentsPanel/TalentsLabel
@onready var back_button: Button = %BackButton

var character_data: Dictionary = {}
var portrait_label: Label
var gold_label: Label
var stats_panel_title: Label
var talents_panel_title: Label
var portrait_panel_title: Label
var inventory_button: Button
var shop_button: Button
var talents_button: Button
var lobby_button: Button

func _ready() -> void:
	character_data = RpgScreenStyle.get_managed_character()
	if character_data.is_empty():
		push_error("CharacterSheet: no hay personaje seleccionado para administrar.")
		get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
		return
	_build_rpg_layout()
	RpgScreenStyle.style_button(back_button)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_MANAGE_CHARACTER") if RpgScreenStyle.is_managing_other_character() else tr("UI_MY_CHARACTER")
	character_name.text = character_data.get("name", tr("UI_CHARACTER"))
	stats_panel_title.text = tr("UI_CHARACTER_INFORMATION")
	portrait_panel_title.text = tr("UI_PORTRAIT")
	talents_panel_title.text = tr("UI_TALENTS")
	portrait_label.text = "◆\n\n" + character_name.text
	var stats := TalentCatalog.effective_stats(character_data)
	stats_label.text = "%s\n%s\n%s\n%s\n%s\n%s\n%s" % [
		tr("UI_STAT_HEALTH") % stats.get("max_health", 100),
		tr("UI_STAT_MANA") % stats.get("max_mana", 80),
		tr("UI_STAT_ENERGY") % stats.get("max_energy", 100),
		tr("UI_STAT_RESISTANCE") % stats.get("resistance", 10),
		tr("UI_STAT_POWER") % stats.get("power", 10),
		tr("UI_STAT_AGILITY") % stats.get("agility", 10),
		tr("UI_CHARACTER_ARCHETYPE") % _localized_archetype(str(character_data.get("archetype", "físico"))),
	]
	var tree_id = str(character_data.get("talent_tree_id", ""))
	var tree_name = TalentCatalog.get_tree_name(tree_id) if not tree_id.is_empty() else tr("UI_NO_TALENT_TREE")
	var talent_text := _talent_names()
	if not TalentCatalog.has_root(character_data):
		talent_text = tr("UI_TALENT_ROOT_HINT")
	talents_label.text = "%s\n\n%s\n\n%s" % [
		tr("UI_CHARACTER_TALENT_TREE") % tree_name,
		tr("UI_AVAILABLE_TALENT_POINTS") % int(character_data.get("talent_points", 0)),
		talent_text,
	]
	gold_label.text = tr("UI_CURRENCY_BALANCE") % [
		int(character_data.get("gold", 0)),
		int(character_data.get("silver", 0)),
		int(character_data.get("copper", 0)),
	]
	inventory_button.text = tr("UI_INVENTORY")
	shop_button.text = tr("UI_SHOP")
	talents_button.text = tr("UI_TALENTS_OPEN")
	lobby_button.text = tr("UI_TEAM_LOBBY")
	back_button.text = tr("UI_BACK")

func _talent_names() -> String:
	var names: PackedStringArray = []
	for talent_id in character_data.get("unlocked_talents", []):
		var definition := TalentCatalog.get_definition(str(talent_id))
		names.append(tr(definition.name_key) if definition != null else str(talent_id))
	return ", ".join(names) if not names.is_empty() else tr("UI_NO_TALENTS")

func _localized_archetype(archetype: String) -> String:
	match archetype.to_lower():
		"físico", "fisico", "physical":
			return tr("UI_ARCHETYPE_PHYSICAL")
		"mágico", "magico", "magical":
			return tr("UI_ARCHETYPE_MAGICAL")
	return archetype.capitalize()

func _build_rpg_layout() -> void:
	var vbox = $Margin/VBox
	var stats_panel = $Margin/VBox/StatsPanel
	var talents_panel = $Margin/VBox/TalentsPanel
	vbox.remove_child(stats_panel)
	vbox.remove_child(talents_panel)
	vbox.remove_child(back_button)
	var body = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var portrait_panel = RpgScreenStyle.make_panel("")
	portrait_panel_title = portrait_panel.get_child(0).get_child(0) as Label
	portrait_panel.custom_minimum_size = Vector2(300.0, 360.0)
	portrait_label = Label.new()
	portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_label.add_theme_font_size_override("font_size", 30)
	portrait_panel.get_child(0).add_child(portrait_label)
	body.add_child(portrait_panel)
	var info_panel = RpgScreenStyle.make_panel("")
	stats_panel_title = info_panel.get_child(0).get_child(0) as Label
	info_panel.custom_minimum_size = Vector2(300.0, 360.0)
	info_panel.get_child(0).add_child(stats_panel)
	body.add_child(info_panel)
	var talents_wrapper = RpgScreenStyle.make_panel("")
	talents_panel_title = talents_wrapper.get_child(0).get_child(0) as Label
	talents_wrapper.custom_minimum_size = Vector2(360.0, 360.0)
	talents_wrapper.get_child(0).add_child(talents_panel)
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
	talents_button = RpgScreenStyle.make_nav_button("")
	lobby_button = RpgScreenStyle.make_nav_button("")
	inventory_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Inventory.tscn"))
	shop_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Gameplay/Shop.tscn"))
	talents_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Character/TalentTree.tscn"))
	lobby_button.pressed.connect(_on_back_pressed)
	nav.add_child(inventory_button)
	nav.add_child(shop_button)
	nav.add_child(talents_button)
	nav.add_child(lobby_button)
	vbox.add_child(nav)
	inventory_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
