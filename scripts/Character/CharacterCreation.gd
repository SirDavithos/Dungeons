extends Control

const RACE_INFO = {
	"humano": {
		"name_key": "UI_RACE_HUMAN",
		"description_key": "UI_RACE_HUMAN_DESCRIPTION",
		"preview_key": "UI_RACE_HUMAN_PREVIEW",
	},
	"elfo": {
		"name_key": "UI_RACE_ELF",
		"description_key": "UI_RACE_ELF_DESCRIPTION",
		"preview_key": "UI_RACE_ELF_PREVIEW",
	},
	"enano": {
		"name_key": "UI_RACE_DWARF",
		"description_key": "UI_RACE_DWARF_DESCRIPTION",
		"preview_key": "UI_RACE_DWARF_PREVIEW",
	}
}

const ARCHETYPE_INFO = {
	"físico": {
		"name_key": "UI_ARCHETYPE_PHYSICAL",
		"description_key": "UI_ARCHETYPE_PHYSICAL_DESCRIPTION",
		"preview_key": "UI_ARCHETYPE_PHYSICAL_PREVIEW",
	},
	"mágico": {
		"name_key": "UI_ARCHETYPE_MAGICAL",
		"description_key": "UI_ARCHETYPE_MAGICAL_DESCRIPTION",
		"preview_key": "UI_ARCHETYPE_MAGICAL_PREVIEW",
	}
}

var appearance_index: Dictionary = {
	"rostro": 0,
	"piel": 0,
	"peinado": 0,
	"color de pelo": 0,
}

var appearance_labels: Dictionary = {
	"rostro": "UI_APPEARANCE_FACE",
	"piel": "UI_APPEARANCE_SKIN",
	"peinado": "UI_APPEARANCE_HAIRSTYLE",
}

@onready var step_title: Label = %StepTitle
@onready var options_box: VBoxContainer = %OptionsBox
@onready var description_label: Label = %DescriptionLabel
@onready var preview_label: Label = %PreviewLabel
@onready var previous_button: Button = %PreviousButton
@onready var next_button: Button = %NextButton
@onready var save_button: Button = %SaveButton
@onready var name_edit: LineEdit = %NameEdit
@onready var sex_option: OptionButton = %SexOption

var current_step: int = 0
var current_character: CharacterData = CharacterData.new()
var uses_default_name: bool = true
var talent_draft: Dictionary = {}
var talent_tree_view: TalentTreeView

func _ready() -> void:
	current_character.name = tr("UI_NEW_ADVENTURER")
	current_character.sex = "hombre"
	current_character.set_race("humano")
	current_character.set_archetype("físico")
	_reset_talent_draft()

	name_edit.text = current_character.name
	name_edit.text_changed.connect(_on_name_changed)
	name_edit.visible = false
	sex_option.add_item(tr("UI_SEX_MALE"))
	sex_option.add_item(tr("UI_SEX_FEMALE"))
	sex_option.item_selected.connect(_on_sex_selected)
	sex_option.visible = false
	sex_option.select(0)

	previous_button.pressed.connect(_on_previous_pressed)
	next_button.pressed.connect(_on_next_pressed)
	save_button.pressed.connect(_on_save_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	save_button.visible = false
	_apply_language_labels()

func _on_language_changed(_locale_code: String) -> void:
	if uses_default_name:
		current_character.name = tr("UI_NEW_ADVENTURER")
	_apply_language_labels()

func _apply_language_labels() -> void:
	previous_button.text = tr("UI_PREVIOUS")
	next_button.text = tr("UI_NEXT")
	save_button.text = tr("UI_SAVE_CHARACTER")
	name_edit.placeholder_text = tr("UI_CHARACTER_NAME_PLACEHOLDER")
	sex_option.set_item_text(0, tr("UI_SEX_MALE"))
	sex_option.set_item_text(1, tr("UI_SEX_FEMALE"))
	update_step()

func _on_name_changed(new_text: String) -> void:
	var cleaned = new_text.strip_edges()
	if cleaned.is_empty():
		current_character.name = tr("UI_NEW_ADVENTURER")
		uses_default_name = true
	else:
		current_character.name = cleaned
		uses_default_name = false
	_update_final_preview()

func _on_sex_selected(index: int) -> void:
	current_character.sex = "hombre" if index == 0 else "mujer"
	_update_final_preview()

func _on_previous_pressed() -> void:
	if current_step > 0:
		current_step -= 1
		update_step()

func _on_next_pressed() -> void:
	if current_step == 2 and not TalentCatalog.has_root(talent_draft):
		description_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	if current_step < 3:
		current_step += 1
		update_step()
	else:
		_on_save_pressed()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if current_step > 0:
			_on_previous_pressed()
		else:
			_on_back_pressed()

func update_step() -> void:
	previous_button.disabled = current_step == 0
	next_button.visible = current_step < 3
	next_button.disabled = false
	save_button.visible = current_step == 3
	name_edit.visible = current_step == 3
	sex_option.visible = current_step == 3

	match current_step:
		0:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_RACE")
			build_race_step()
		1:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_ARCHETYPE")
			build_archetype_step()
		2:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_TALENTS")
			build_talent_step()
		3:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_APPEARANCE")
			build_appearance_step()
	_focus_first_option()

func clear_options() -> void:
	talent_tree_view = null
	for child in options_box.get_children():
		child.queue_free()

func _focus_first_option() -> void:
	for node in options_box.find_children("*", "Button", true, false):
		if node is Button and not node.is_queued_for_deletion() and node.is_visible_in_tree():
			node.grab_focus()
			return

func create_button(text: String, color: Color = Color(0.2, 0.2, 0.2, 1.0), pressed_callback: Callable = Callable()) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 54)
	button.modulate = color
	if pressed_callback.is_valid():
		button.pressed.connect(pressed_callback)
	return button

func set_preview(text: String) -> void:
	preview_label.text = text

func build_race_step() -> void:
	clear_options()
	for race_key in ["humano", "elfo", "enano"]:
		var race_info = RACE_INFO[race_key]
		var button = create_button(tr(race_info["name_key"]), Color(0.32, 0.5, 0.7, 1.0), func(): _select_race(race_key))
		button.add_theme_font_size_override("font_size", 22)
		options_box.add_child(button)

	var selected_race_key = current_character.race
	var selected_race_info = RACE_INFO[selected_race_key]
	description_label.text = tr(selected_race_info["description_key"])
	set_preview(tr(selected_race_info["preview_key"]))

func build_archetype_step() -> void:
	clear_options()
	for archetype_key in ["físico", "mágico"]:
		if current_character.race == "enano" and archetype_key == "mágico":
			continue
		var archetype_info = ARCHETYPE_INFO[archetype_key]
		var button = create_button(tr(archetype_info["name_key"]), Color(0.62, 0.38, 0.22, 1.0), func(): _select_archetype(archetype_key))
		button.add_theme_font_size_override("font_size", 22)
		options_box.add_child(button)

	var selected_archetype_info = ARCHETYPE_INFO[current_character.archetype]
	description_label.text = tr(selected_archetype_info["description_key"])
	set_preview(tr(selected_archetype_info["preview_key"]))

func build_talent_step() -> void:
	clear_options()
	if str(talent_draft.get("archetype", "")) != current_character.archetype or str(talent_draft.get("race", "")) != current_character.race:
		_reset_talent_draft()
	var tree_ids: Array[String] = []
	for tree_id in current_character.get_available_talent_trees():
		tree_ids.append(str(tree_id))
	talent_tree_view = TalentTreeView.new()
	talent_tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talent_tree_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	talent_tree_view.setup(talent_draft, tree_ids, true)
	talent_tree_view.talent_focused.connect(_on_talent_focused)
	talent_tree_view.draft_changed.connect(_on_talent_draft_changed)
	talent_tree_view.status_message.connect(_on_talent_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.add_child(talent_tree_view)
	options_box.add_child(scroll)
	_update_talent_step_labels()
	next_button.disabled = not TalentCatalog.has_root(talent_draft)

func build_appearance_step() -> void:
	clear_options()
	var appearance_order = ["rostro", "piel", "peinado", "color de pelo"]

	for key in appearance_order:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var title = Label.new()
		title.text = _appearance_title_for(key)
		title.custom_minimum_size = Vector2(140, 0)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(title)

		var prev_button = create_button("<", Color(0.3, 0.3, 0.3, 1.0), func(): _change_appearance_value(key, -1))
		prev_button.custom_minimum_size = Vector2(60, 40)
		row.add_child(prev_button)

		var value_label = Label.new()
		value_label.text = _appearance_name_for(key)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.custom_minimum_size = Vector2(140, 0)
		row.add_child(value_label)

		var appearance_next_button = create_button(">", Color(0.3, 0.3, 0.3, 1.0), func(): _change_appearance_value(key, 1))
		appearance_next_button.custom_minimum_size = Vector2(60, 40)
		row.add_child(appearance_next_button)

		options_box.add_child(row)

	name_edit.visible = true
	name_edit.text = current_character.name
	sex_option.visible = true
	if current_character.sex == "mujer":
		sex_option.select(1)
	else:
		sex_option.select(0)

	description_label.text = tr("UI_APPEARANCE_DESCRIPTION")
	_update_final_preview()

func _appearance_title_for(key: String) -> String:
	match key:
		"rostro":
			return tr("UI_APPEARANCE_FACE_TITLE")
		"piel":
			return tr("UI_APPEARANCE_SKIN_TITLE")
		"peinado":
			return tr("UI_APPEARANCE_HAIRSTYLE_TITLE")
		"color de pelo":
			return tr("UI_APPEARANCE_HAIR_COLOR_TITLE")
	return tr("UI_APPEARANCE_TITLE")

func _appearance_name_for(key: String) -> String:
	var index = appearance_index[key]
	if key == "color de pelo":
		return tr(["UI_HAIR_BLACK", "UI_HAIR_BROWN", "UI_HAIR_BLONDE", "UI_HAIR_RED", "UI_HAIR_WHITE"][index])
	var translation_key: String = appearance_labels[key]
	return tr(translation_key) % (index + 1)

func _update_final_preview() -> void:
	set_preview(tr("UI_CHARACTER_APPEARANCE_PREVIEW") % [
		current_character.name,
		tr("UI_SEX_MALE") if current_character.sex == "hombre" else tr("UI_SEX_FEMALE"),
		_appearance_name_for("rostro"),
		_appearance_name_for("piel"),
		_appearance_name_for("peinado"),
		_appearance_name_for("color de pelo"),
	])

func _change_appearance_value(key: String, delta: int) -> void:
	var current = appearance_index[key]
	current += delta
	if current < 0:
		current = 4
	elif current > 4:
		current = 0
	appearance_index[key] = current
	build_appearance_step()

func _select_race(race_key: String) -> void:
	var previous_race := current_character.race
	var previous_archetype := current_character.archetype
	current_character.set_race(race_key)
	if current_character.race != previous_race or current_character.archetype != previous_archetype:
		_reset_talent_draft()
	build_race_step()

func _select_archetype(archetype_key: String) -> void:
	var previous_archetype := current_character.archetype
	current_character.set_archetype(archetype_key)
	if current_character.archetype != previous_archetype:
		_reset_talent_draft()
	build_archetype_step()

func _reset_talent_draft() -> void:
	talent_draft = current_character.to_dictionary()
	TalentCatalog.sync_talent_points(talent_draft)
	talent_draft["unlocked_talents"] = []
	talent_draft["starting_kit_path"] = ""
	talent_draft["starting_kit_applied"] = false

func _update_talent_step_labels() -> void:
	var tree_id := str(talent_draft.get("talent_tree_id", ""))
	var tree_name := TalentCatalog.get_tree_name(tree_id) if not tree_id.is_empty() else tr("UI_NO_TALENT_TREE")
	var points := int(talent_draft.get("talent_points", 0))
	var hint := tr("UI_TALENT_CHOOSE_ROOT") if not TalentCatalog.has_root(talent_draft) else tr("UI_TALENT_DRAFT_HINT")
	description_label.text = "%s\n\n%s\n\n%s" % [
		tree_name,
		tr("UI_AVAILABLE_TALENT_POINTS") % points,
		hint,
	]
	set_preview(tr("UI_TALENT_TREE_PREVIEW") % tree_name)

func _on_talent_focused(talent_id: String) -> void:
	description_label.text = TalentCatalog.describe_talent(talent_draft, talent_id)

func _on_talent_draft_changed() -> void:
	next_button.disabled = not TalentCatalog.has_root(talent_draft)
	_update_talent_step_labels()

func _on_talent_status(message: String) -> void:
	description_label.text = message

func _on_save_pressed() -> void:
	if not TalentCatalog.has_root(talent_draft):
		current_step = 2
		update_step()
		description_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	current_character.face = appearance_index["rostro"] + 1
	current_character.skin_tone = appearance_index["piel"] + 1
	current_character.hairstyle = appearance_index["peinado"] + 1
	current_character.hair_color = appearance_index["color de pelo"] + 1
	current_character.name = name_edit.text.strip_edges()
	if current_character.name.is_empty():
		current_character.name = tr("UI_NEW_ADVENTURER")
		uses_default_name = true

	var character_manager = get_node_or_null("/root/CharacterManager")
	if character_manager == null:
		push_error("CharacterManager no está cargado en /root.")
		return

	var slot_index = character_manager.get_first_empty_slot()
	if slot_index == -1:
		slot_index = 0

	var data = current_character.to_dictionary()
	data["unlocked_talents"] = talent_draft.get("unlocked_talents", []).duplicate()
	data["talent_points"] = int(talent_draft.get("talent_points", 0))
	data["talent_tree_id"] = str(talent_draft.get("talent_tree_id", ""))
	var root := TalentCatalog.get_root(str(data["talent_tree_id"]))
	if root != null and root.starting_kit != null:
		data["starting_kit_path"] = root.starting_kit.resource_path
		data["starting_kit_applied"] = true
	character_manager.add_character(slot_index, data)
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
