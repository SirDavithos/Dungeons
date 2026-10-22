extends Control

const ExtrasCatalogScript = preload("res://scripts/Systems/Extras/ExtrasCatalog.gd")

@onready var music_button: Button = %MusicButton
@onready var lore_button: Button = %LoreButton
@onready var gallery_button: Button = %GalleryButton
@onready var open_folder_button: Button = %OpenFolderButton
@onready var back_button: Button = %BackButton
@onready var section_title: Label = %SectionTitle
@onready var status_label: Label = %StatusLabel
@onready var item_list: ItemList = %ItemList
@onready var detail_text: RichTextLabel = %DetailText

var current_category: String = "music"
var extras_catalog = ExtrasCatalogScript.new()
var catalog_loaded: bool = false

func _ready() -> void:
	music_button.pressed.connect(_on_music_pressed)
	lore_button.pressed.connect(_on_lore_pressed)
	gallery_button.pressed.connect(_on_gallery_pressed)
	open_folder_button.pressed.connect(_on_open_folder_pressed)
	back_button.pressed.connect(_on_back_pressed)
	item_list.item_selected.connect(_on_item_selected)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	catalog_loaded = extras_catalog.load_catalog()
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.has_signal("extra_unlocked"):
		game_state.extra_unlocked.connect(_on_extra_unlocked)
	_apply_language_labels()
	if catalog_loaded:
		_select_category("music")
	music_button.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	if catalog_loaded:
		_select_category(current_category)

func _on_extra_unlocked(category: String, _extra_id: String) -> void:
	if category == current_category:
		_refresh_item_list()

func _apply_language_labels() -> void:
	music_button.text = tr("UI_EXTRAS_MUSIC")
	lore_button.text = tr("UI_EXTRAS_LORE")
	gallery_button.text = tr("UI_EXTRAS_GALLERY")
	open_folder_button.text = tr("UI_EXTRAS_OPEN_FOLDER")
	back_button.text = tr("UI_BACK")

func _language() -> String:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.language in ["Español", "English"]:
		return "en" if game_state.language == "English" else "es"
	return "es"

func _select_category(category: String) -> void:
	if not catalog_loaded:
		return
	current_category = category
	section_title.text = extras_catalog.get_category_title(category, _language())
	_refresh_item_list()
	if item_list.get_item_count() > 0:
		item_list.select(0)
		_on_item_selected(0)
	else:
		detail_text.clear()

func _refresh_item_list() -> void:
	item_list.clear()
	if not catalog_loaded:
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot display Extras without the GameState autoload.")
		return
	var entries = extras_catalog.get_entries(current_category)
	var unlocked_count = 0
	for entry in entries:
		var id = entry["id"]
		var unlocked = game_state.is_extra_unlocked(current_category, id)
		if unlocked:
			unlocked_count += 1
		var label = _localized_text(entry["title"]) if unlocked else tr("UI_EXTRAS_LOCKED_MARKER")
		item_list.add_item(label)
		item_list.set_item_metadata(item_list.get_item_count() - 1, {"id": id, "unlocked": unlocked})
	status_label.text = tr("UI_EXTRAS_UNLOCKED_COUNT") % [unlocked_count, entries.size()]

func _on_item_selected(index: int) -> void:
	if index < 0 or index >= item_list.get_item_count():
		return
	var meta = item_list.get_item_metadata(index)
	var id = meta["id"]
	var unlocked = meta["unlocked"]
	var entry = _get_entry_by_id(current_category, id)
	if entry.is_empty():
		return
	detail_text.clear()
	detail_text.append_text(_localized_text(entry["description"]) if unlocked else tr("UI_EXTRAS_LOCKED_DESCRIPTION"))

func _get_entry_by_id(category: String, extra_id: String) -> Dictionary:
	for item in extras_catalog.get_entries(category):
		if item["id"] == extra_id:
			return item
	return {}

func _localized_text(values: Dictionary) -> String:
	return str(values.get(_language(), values.get("en", "")))

func _on_music_pressed() -> void:
	_select_category("music")

func _on_lore_pressed() -> void:
	_select_category("lore")

func _on_gallery_pressed() -> void:
	_select_category("gallery")

func _on_open_folder_pressed() -> void:
	var path = ProjectSettings.globalize_path("res://extras")
	OS.shell_open(path)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
