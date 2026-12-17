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

const AppearanceRowScene = preload("res://scenes/Character/AppearanceRow.tscn")
const PartyActorScene = preload("res://scenes/Gameplay/Actors/PartyActor.tscn")

# Tintes provisionales del preview 3D: raza para el cuerpo y tonos de piel para la personalización.
const RACE_TINTS = {
	"humano": Color(0.55, 0.55, 0.62),
	"elfo": Color(0.5, 0.66, 0.56),
	"enano": Color(0.66, 0.46, 0.3),
}
const SKIN_TONES = [
	Color(0.92, 0.76, 0.62),
	Color(0.82, 0.62, 0.45),
	Color(0.68, 0.47, 0.32),
	Color(0.52, 0.35, 0.24),
	Color(0.38, 0.25, 0.18),
]

var appearance_index: Dictionary = {
	"rostro": 0,
	"piel": 0,
	"peinado": 0,
	"color de pelo": 0,
	"barba": 0,
	"aretes": 0,
}

var appearance_labels: Dictionary = {
	"rostro": "UI_APPEARANCE_FACE",
	"piel": "UI_APPEARANCE_SKIN",
	"peinado": "UI_APPEARANCE_HAIRSTYLE",
	"barba": "UI_APPEARANCE_BEARD",
	"aretes": "UI_APPEARANCE_EARRINGS",
}

@onready var step_title: Label = %StepTitle
@onready var options_box: VBoxContainer = %OptionsBox
@onready var description_label: Label = %DescriptionLabel
@onready var preview_label: Label = %PreviewLabel
@onready var preview_viewport: SubViewportContainer = %PreviewViewport
@onready var previous_button: Button = %PreviousButton
@onready var next_button: Button = %NextButton
@onready var save_button: Button = %SaveButton
@onready var name_edit: LineEdit = %NameEdit

var current_step: int = 0
var current_character: CharacterData = CharacterData.new()
var uses_default_name: bool = true
var talent_draft: Dictionary = {}
var race_buttons: Dictionary = {}
var archetype_buttons: Dictionary = {}
var root_buttons: Dictionary = {}
var appearance_value_labels: Dictionary = {}
var sex_buttons: Dictionary = {}
var summary_label: Label = null
var draft_warning_pending: bool = false
var preview_actor: CharacterBody3D = null
var preview_visuals := GameVisuals.new()

func _ready() -> void:
	current_character.name = tr("UI_NEW_ADVENTURER")
	current_character.sex = "hombre"
	current_character.set_race("humano")
	current_character.set_archetype("físico")
	_reset_talent_draft()

	name_edit.set_block_signals(true)
	name_edit.text = current_character.name
	name_edit.set_block_signals(false)
	name_edit.visible = false

	_build_preview()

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
	update_step()

func _on_name_changed(new_text: String) -> void:
	var cleaned = new_text.strip_edges()
	if cleaned.is_empty():
		current_character.name = tr("UI_NEW_ADVENTURER")
		uses_default_name = true
	else:
		current_character.name = cleaned
		uses_default_name = false
	_update_summary()

func _on_previous_pressed() -> void:
	if current_step > 0:
		current_step -= 1
		update_step()

func _on_next_pressed() -> void:
	if current_step == 1 and not TalentCatalog.has_root(talent_draft):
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
	description_label.visible = current_step < 3

	match current_step:
		0:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_RACE")
			build_origin_step()
		1:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_TALENTS")
			build_talent_step()
		2:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_APPEARANCE")
			build_appearance_step()
		3:
			step_title.text = tr("UI_CHARACTER_CREATION_STEP_SUMMARY")
			build_summary_step()
	_update_preview_visual()
	_focus_first_option()

func clear_options() -> void:
	for child in options_box.get_children():
		child.queue_free()
	race_buttons.clear()
	archetype_buttons.clear()
	root_buttons.clear()
	sex_buttons.clear()
	appearance_value_labels.clear()
	summary_label = null

func _focus_first_option() -> void:
	if current_step == 3:
		name_edit.grab_focus()
		return
	for node in options_box.find_children("*", "Button", true, false):
		if node is Button and not node.is_queued_for_deletion() and node.is_visible_in_tree():
			node.grab_focus()
			return

func create_button(text: String, color: Color = Color(0.2, 0.2, 0.2, 1.0), pressed_callback: Callable = Callable()) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 54)
	button.set_meta("base_text", text)
	# Sin modulate: el tinte de categoría va al fondo y la letra queda café oscuro legible.
	button.add_theme_color_override("font_color", Color(0.23, 0.14, 0.08))
	button.add_theme_color_override("font_hover_color", Color(0.16, 0.1, 0.05))
	button.add_theme_color_override("font_focus_color", Color(0.16, 0.1, 0.05))
	button.add_theme_color_override("font_pressed_color", Color(0.16, 0.1, 0.05))
	var states := {"normal": color.lightened(0.55), "hover": color.lightened(0.45), "pressed": color.lightened(0.35), "focus": color.lightened(0.45)}
	for state in states:
		var style := StyleBoxFlat.new()
		var background: Color = states[state]
		style.bg_color = background
		style.border_color = color.darkened(0.25)
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(3)
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		button.add_theme_stylebox_override(state, style)
	if pressed_callback.is_valid():
		button.pressed.connect(pressed_callback)
	return button

func _mark_button(button: Button, selected: bool) -> void:
	button.text = ("✓ " if selected else "") + str(button.get_meta("base_text"))
	button.modulate = Color(1.0, 0.9, 0.6) if selected else Color.WHITE

func _section_label(key: String) -> Label:
	var label := Label.new()
	label.text = tr(key)
	label.add_theme_font_size_override("font_size", 20)
	options_box.add_child(label)
	return label

func build_origin_step() -> void:
	clear_options()
	_section_label("UI_CHARACTER_CREATION_RACE_SECTION")
	for race_key in ["humano", "elfo", "enano"]:
		var race_info = RACE_INFO[race_key]
		var button = create_button(tr(race_info["name_key"]), Color(0.32, 0.5, 0.7, 1.0), func(): _select_race(race_key))
		button.add_theme_font_size_override("font_size", 22)
		race_buttons[race_key] = button
		options_box.add_child(button)

	_section_label("UI_CHARACTER_CREATION_ARCHETYPE_SECTION")
	for archetype_key in ["físico", "mágico"]:
		if current_character.race == "enano" and archetype_key == "mágico":
			continue
		var archetype_info = ARCHETYPE_INFO[archetype_key]
		var button = create_button(tr(archetype_info["name_key"]), Color(0.62, 0.38, 0.22, 1.0), func(): _select_archetype(archetype_key))
		button.add_theme_font_size_override("font_size", 22)
		archetype_buttons[archetype_key] = button
		options_box.add_child(button)

	_refresh_origin_marks()
	_update_origin_description()

func _refresh_origin_marks() -> void:
	for key in race_buttons:
		_mark_button(race_buttons[key] as Button, key == current_character.race)
	for key in archetype_buttons:
		_mark_button(archetype_buttons[key] as Button, key == current_character.archetype)

func _update_origin_description() -> void:
	if draft_warning_pending:
		description_label.text = tr("UI_CHARACTER_CREATION_DRAFT_WARNING")
		draft_warning_pending = false
		return
	var race_info = RACE_INFO[current_character.race]
	var archetype_info = ARCHETYPE_INFO[current_character.archetype]
	description_label.text = "%s\n\n%s" % [tr(race_info["description_key"]), tr(archetype_info["description_key"])]

func _select_race(race_key: String) -> void:
	var previous_race := current_character.race
	var previous_archetype := current_character.archetype
	current_character.set_race(race_key)
	_on_origin_changed(previous_race, previous_archetype)

func _select_archetype(archetype_key: String) -> void:
	var previous_archetype := current_character.archetype
	current_character.set_archetype(archetype_key)
	_on_origin_changed(current_character.race, previous_archetype)

func _on_origin_changed(previous_race: String, previous_archetype: String) -> void:
	if current_character.race != previous_race or current_character.archetype != previous_archetype:
		if TalentCatalog.has_root(talent_draft):
			draft_warning_pending = true
		_reset_talent_draft()
		# La raza puede forzar el arquetipo (enano sin magia): reconstruir para recalcular opciones.
		build_origin_step()
		_update_preview_visual()
		return
	_refresh_origin_marks()
	_update_origin_description()
	_update_preview_visual()

func build_talent_step() -> void:
	clear_options()
	if str(talent_draft.get("archetype", "")) != current_character.archetype or str(talent_draft.get("race", "")) != current_character.race:
		_reset_talent_draft()
	for tree_id in current_character.get_available_talent_trees():
		var root := TalentCatalog.get_root(str(tree_id))
		if root == null:
			continue
		var button = create_button("%s — %s" % [TalentCatalog.get_tree_name(str(tree_id)), tr(root.name_key)], Color(0.62, 0.45, 0.2, 1.0), func(): _select_root_talent(root.id))
		button.add_theme_font_size_override("font_size", 20)
		root_buttons[root.id] = button
		options_box.add_child(button)
	_refresh_root_marks()
	_update_talent_description()

func _select_root_talent(talent_id: String) -> void:
	var selected := _selected_root()
	if selected != null and selected.id != talent_id:
		_reset_talent_draft()
	if not TalentCatalog.unlock_talent(talent_draft, talent_id):
		description_label.text = TalentCatalog.get_unlock_block_reason(talent_draft, talent_id)
		return
	_refresh_root_marks()
	_update_talent_description()
	_update_preview_visual()

func _refresh_root_marks() -> void:
	var selected := _selected_root()
	var selected_id := selected.id if selected != null else ""
	for talent_id in root_buttons:
		_mark_button(root_buttons[talent_id] as Button, talent_id == selected_id)

func _update_talent_description() -> void:
	var selected := _selected_root()
	if selected != null:
		description_label.text = TalentCatalog.describe_talent(talent_draft, selected.id)
	else:
		description_label.text = tr("UI_TALENT_ROOT_HINT")
	next_button.disabled = selected == null

func _selected_root() -> TalentDefinition:
	if not TalentCatalog.has_root(talent_draft):
		return null
	return TalentCatalog.get_root(str(talent_draft.get("talent_tree_id", "")))

func build_appearance_step() -> void:
	clear_options()
	# El sexo va primero porque condiciona el resto: barba o aretes según sexo y raza.
	_section_label("UI_APPEARANCE_SEX_TITLE")
	var sex_row := HBoxContainer.new()
	sex_row.add_theme_constant_override("separation", 8)
	for sex_value in ["hombre", "mujer"]:
		var label_key := "UI_SEX_MALE" if sex_value == "hombre" else "UI_SEX_FEMALE"
		var tint := Color(0.32, 0.5, 0.7, 1.0) if sex_value == "hombre" else Color(0.72, 0.42, 0.55, 1.0)
		var sex_button := create_button(tr(label_key), tint, func(): _select_sex(sex_value))
		sex_button.add_theme_font_size_override("font_size", 20)
		sex_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sex_buttons[sex_value] = sex_button
		sex_row.add_child(sex_button)
	options_box.add_child(sex_row)
	_refresh_sex_marks()
	for key in ["rostro", "piel", "peinado", "color de pelo"]:
		_build_appearance_row(key)
	_build_appearance_row("barba" if _uses_beard() else "aretes")
	description_label.text = tr("UI_APPEARANCE_DESCRIPTION")

func _select_sex(sex_value: String) -> void:
	if current_character.sex == sex_value:
		_refresh_sex_marks()
		return
	current_character.sex = sex_value
	build_appearance_step()
	var button := sex_buttons.get(sex_value) as Button
	if button != null and is_instance_valid(button):
		button.grab_focus()

func _refresh_sex_marks() -> void:
	for sex_value in sex_buttons:
		_mark_button(sex_buttons[sex_value] as Button, sex_value == current_character.sex)

func _build_appearance_row(key: String) -> void:
	var row := AppearanceRowScene.instantiate()
	var title := row.get_node("TitleLabel") as Label
	title.text = _appearance_title_for(key)
	var prev_button := row.get_node("PrevButton") as Button
	prev_button.pressed.connect(func(): _change_appearance_value(key, -1))
	var value_label := row.get_node("ValueLabel") as Label
	value_label.text = _appearance_name_for(key)
	appearance_value_labels[key] = value_label
	var next_button := row.get_node("NextButton") as Button
	next_button.pressed.connect(func(): _change_appearance_value(key, 1))
	options_box.add_child(row)

func _uses_beard() -> bool:
	# Barba para hombres y para mujeres enanas; aretes solo para el resto de mujeres.
	return current_character.sex == "hombre" or current_character.race == "enano"

func build_summary_step() -> void:
	clear_options()
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.add_theme_font_size_override("font_size", 17)
	options_box.add_child(summary_label)
	_update_summary()

func _update_summary() -> void:
	if summary_label == null or not is_instance_valid(summary_label):
		return
	var display_name := name_edit.text.strip_edges()
	if display_name.is_empty():
		display_name = tr("UI_NEW_ADVENTURER")
	var race_info = RACE_INFO[current_character.race]
	var archetype_info = ARCHETYPE_INFO[current_character.archetype]
	var lines: Array[String] = [
		tr("UI_CHARACTER_RACE") % tr(race_info["name_key"]),
		tr("UI_CHARACTER_ARCHETYPE") % tr(archetype_info["name_key"]),
		tr("UI_CHARACTER_APPEARANCE_PREVIEW") % [
			display_name,
			tr("UI_SEX_MALE") if current_character.sex == "hombre" else tr("UI_SEX_FEMALE"),
			_appearance_name_for("rostro"),
			_appearance_name_for("piel"),
			_appearance_name_for("peinado"),
			_appearance_name_for("color de pelo"),
		],
	]
	var conditional_key := "barba" if _uses_beard() else "aretes"
	lines.append("%s: %s" % [_appearance_title_for(conditional_key), _appearance_name_for(conditional_key)])
	var selected := _selected_root()
	if selected != null:
		lines.append("%s: %s" % [TalentCatalog.get_tree_name(selected.tree_id), tr(selected.name_key)])
		if selected.starting_kit != null:
			lines.append("%s %s" % [tr("UI_TALENT_ROOT_KIT"), _kit_names(selected.starting_kit)])
	summary_label.text = "\n".join(lines)

func _appearance_title_for(key: String) -> String:
	match key:
		"sexo":
			return tr("UI_APPEARANCE_SEX_TITLE")
		"rostro":
			return tr("UI_APPEARANCE_FACE_TITLE")
		"piel":
			return tr("UI_APPEARANCE_SKIN_TITLE")
		"peinado":
			return tr("UI_APPEARANCE_HAIRSTYLE_TITLE")
		"color de pelo":
			return tr("UI_APPEARANCE_HAIR_COLOR_TITLE")
		"barba":
			return tr("UI_APPEARANCE_BEARD_TITLE")
		"aretes":
			return tr("UI_APPEARANCE_EARRINGS_TITLE")
	return tr("UI_APPEARANCE_TITLE")

func _appearance_name_for(key: String) -> String:
	var index = appearance_index[key]
	if key == "color de pelo":
		return tr(["UI_HAIR_BLACK", "UI_HAIR_BROWN", "UI_HAIR_BLONDE", "UI_HAIR_RED", "UI_HAIR_WHITE"][index])
	var translation_key: String = appearance_labels[key]
	return tr(translation_key) % (index + 1)

func _change_appearance_value(key: String, delta: int) -> void:
	var current = appearance_index[key]
	current += delta
	if current < 0:
		current = 4
	elif current > 4:
		current = 0
	appearance_index[key] = current
	# Solo cambia esta fila: reconstruir el paso perdería el foco y el cursor del nombre.
	var value_label := appearance_value_labels.get(key) as Label
	if value_label != null:
		value_label.text = _appearance_name_for(key)
	if key == "piel":
		_update_preview_visual()

func _build_preview() -> void:
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(330, 300)
	preview_viewport.add_child(viewport)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.9, 0.81, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.8, 0.7)
	env.ambient_light_energy = 0.7
	environment.environment = env
	viewport.add_child(environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	light.light_energy = 1.2
	light.shadow_enabled = false
	viewport.add_child(light)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 14.0)
	floor_mesh.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.82, 0.72, 0.54)
	floor_mesh.material_override = floor_material
	viewport.add_child(floor_mesh)

	preview_actor = PartyActorScene.instantiate() as CharacterBody3D
	preview_actor.position = Vector3(0.0, 0.85, 0.0)
	var facing := preview_actor.get_node_or_null("FacingIndicator") as Node3D
	if facing != null:
		facing.visible = false
	viewport.add_child(preview_actor)

	var camera := Camera3D.new()
	camera.position = Vector3(1.6, 1.6, 3.2)
	viewport.add_child(camera)
	camera.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)
	camera.current = true

func _preview_body_color() -> Color:
	if current_step >= 2:
		var skin: Color = SKIN_TONES[appearance_index["piel"]]
		return skin
	if RACE_TINTS.has(current_character.race):
		var tint: Color = RACE_TINTS[current_character.race]
		return tint
	return Color(0.55, 0.55, 0.62)

func _update_preview_visual() -> void:
	if preview_actor == null:
		return
	preview_visuals.set_body_color(preview_actor, _preview_body_color())
	var equipped: Dictionary = {}
	var selected := _selected_root()
	if selected != null and selected.starting_kit != null:
		for slot_name in selected.starting_kit.equipped:
			var item := ItemCatalog.create_instance(str(selected.starting_kit.equipped[slot_name]))
			if item != null:
				equipped[slot_name] = item
		for slot_name in selected.starting_kit.pouch_contents:
			var pouch := equipped.get(slot_name) as ItemInstance
			if pouch != null:
				pouch.contained_item = ItemCatalog.create_instance(str(selected.starting_kit.pouch_contents[slot_name]))
	preview_visuals.update_player_equipment_visuals(preview_actor, equipped)
	_update_preview_text()

func _update_preview_text() -> void:
	var race_info = RACE_INFO[current_character.race]
	var archetype_info = ARCHETYPE_INFO[current_character.archetype]
	var lines: Array[String] = [
		tr("UI_CHARACTER_RACE") % tr(race_info["name_key"]),
		tr("UI_CHARACTER_ARCHETYPE") % tr(archetype_info["name_key"]),
	]
	var selected := _selected_root()
	if selected != null:
		lines.append("%s: %s" % [TalentCatalog.get_tree_name(selected.tree_id), tr(selected.name_key)])
		if selected.starting_kit != null:
			lines.append("%s %s" % [tr("UI_TALENT_ROOT_KIT"), _kit_names(selected.starting_kit)])
	else:
		lines.append(tr(race_info["preview_key"]))
		lines.append(tr(archetype_info["preview_key"]))
	preview_label.text = "\n".join(lines)

func _kit_names(starting_kit: StartingKit) -> String:
	var names: PackedStringArray = []
	for item_id in starting_kit.item_ids:
		names.append(_item_display_name(str(item_id)))
	for slot_name in starting_kit.equipped:
		names.append(_item_display_name(str(starting_kit.equipped[slot_name])))
	return ", ".join(names)

func _item_display_name(item_id: String) -> String:
	var definition := ItemCatalog.get_definition(item_id)
	return definition.get_display_name() if definition != null else item_id

func _reset_talent_draft() -> void:
	talent_draft = current_character.to_dictionary()
	TalentCatalog.sync_talent_points(talent_draft)
	talent_draft["unlocked_talents"] = []
	talent_draft["starting_kit_path"] = ""
	talent_draft["starting_kit_applied"] = false

func _on_save_pressed() -> void:
	if not TalentCatalog.has_root(talent_draft):
		current_step = 1
		update_step()
		description_label.text = tr("UI_TALENT_ROOT_HINT")
		return
	current_character.face = appearance_index["rostro"] + 1
	current_character.skin_tone = appearance_index["piel"] + 1
	current_character.hairstyle = appearance_index["peinado"] + 1
	current_character.hair_color = appearance_index["color de pelo"] + 1
	current_character.beard = appearance_index["barba"] + 1
	current_character.earrings = appearance_index["aretes"] + 1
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
