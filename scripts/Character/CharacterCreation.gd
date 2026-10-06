extends Control

const RACE_INFO = {
	"humano": {
		"name": "Humano",
		"description": "Equilibrado, adaptable y fiable. Buena resistencia general y un estilo flexible para cualquier aventura.",
		"preview": "Ropa clara\nPieles naturales\nApariencia versátil"
	},
	"elfo": {
		"name": "Elfo",
		"description": "Ligero y hábil, con mayor maná y agilidad. Tiene menos aguante que un enano, pero mejor capacidad arcana.",
		"preview": "Túnica fina\nCabello largo\nApariencia etérea"
	},
	"enano": {
		"name": "Enano",
		"description": "Más resistente y robusto. Menos ágil y mágico, pero gana confianza en la supervivencia y el combate físico.",
		"preview": "Armadura sólida\nPelo corto\nApariencia reforzada"
	}
}

const ARCHETYPE_INFO = {
	"físico": {
		"name": "Físico",
		"description": "Define el estilo de habilidades y combate directo sin modificar los stats base.",
		"preview": "Ropa de batalla\nCota ligera\nEstilo duro"
	},
	"mágico": {
		"name": "Mágico",
		"description": "Define el estilo de habilidades mágicas, control y apoyo sin modificar los stats base.",
		"preview": "Túnica larga\nBordados mágicos\nEstilo arcano"
	}
}

var appearance_index: Dictionary = {
	"rostro": 0,
	"piel": 0,
	"peinado": 0,
	"color de pelo": 0,
}

var appearance_labels: Dictionary = {
	"rostro": ["Rostro 1", "Rostro 2", "Rostro 3", "Rostro 4", "Rostro 5"],
	"piel": ["Piel 1", "Piel 2", "Piel 3", "Piel 4", "Piel 5"],
	"peinado": ["Peinado 1", "Peinado 2", "Peinado 3", "Peinado 4", "Peinado 5"],
	"color de pelo": ["Negro", "Castaño", "Rubio", "Rojo", "Blanco"]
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

func _ready() -> void:
	current_character.name = "Nuevo aventurero"
	current_character.sex = "hombre"
	current_character.set_race("humano")
	current_character.set_archetype("físico")

	name_edit.text = current_character.name
	name_edit.text_changed.connect(_on_name_changed)
	name_edit.visible = false
	sex_option.add_item("Hombre")
	sex_option.add_item("Mujer")
	sex_option.item_selected.connect(_on_sex_selected)
	sex_option.visible = false
	sex_option.select(0)

	previous_button.pressed.connect(_on_previous_pressed)
	next_button.pressed.connect(_on_next_pressed)
	save_button.pressed.connect(_on_save_pressed)

	next_button.text = "Siguiente"
	save_button.visible = false
	update_step()

func _on_name_changed(new_text: String) -> void:
	var cleaned = new_text.strip_edges()
	if cleaned.is_empty():
		current_character.name = "Nuevo aventurero"
	else:
		current_character.name = cleaned
	_update_final_preview()

func _on_sex_selected(index: int) -> void:
	current_character.sex = sex_option.get_item_text(index).to_lower()
	_update_final_preview()

func _on_previous_pressed() -> void:
	if current_step > 0:
		current_step -= 1
		update_step()

func _on_next_pressed() -> void:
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
	save_button.visible = current_step == 3
	name_edit.visible = current_step == 3
	sex_option.visible = current_step == 3

	match current_step:
		0:
			step_title.text = "Paso 1: Selecciona la raza"
			build_race_step()
		1:
			step_title.text = "Paso 2: Selecciona el arquetipo"
			build_archetype_step()
		2:
			step_title.text = "Paso 3: Árbol de talentos"
			build_talent_step()
		3:
			step_title.text = "Paso 4: Apariencia y identidad"
			build_appearance_step()

func clear_options() -> void:
	for child in options_box.get_children():
		child.queue_free()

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
		var button = create_button(race_info["name"], Color(0.32, 0.5, 0.7, 1.0), func(): _select_race(race_key))
		button.add_theme_font_size_override("font_size", 22)
		options_box.add_child(button)

	var selected_race_key = current_character.race
	var selected_race_info = RACE_INFO[selected_race_key]
	description_label.text = selected_race_info["description"]
	set_preview(selected_race_info["preview"])

func build_archetype_step() -> void:
	clear_options()
	for archetype_key in ["físico", "mágico"]:
		if current_character.race == "enano" and archetype_key == "mágico":
			continue
		var archetype_info = ARCHETYPE_INFO[archetype_key]
		var button = create_button(archetype_info["name"], Color(0.62, 0.38, 0.22, 1.0), func(): _select_archetype(archetype_key))
		button.add_theme_font_size_override("font_size", 22)
		options_box.add_child(button)

	var selected_archetype_info = ARCHETYPE_INFO[current_character.archetype]
	description_label.text = selected_archetype_info["description"]
	set_preview(selected_archetype_info["preview"])

func build_talent_step() -> void:
	clear_options()
	var tree_ids = current_character.get_available_talent_trees()
	for tree_id in tree_ids:
		var tree_data = CharacterData.TALENT_TREES[current_character.archetype][tree_id]
		var button = create_button(tree_data["name"], Color(0.32, 0.5, 0.7, 1.0), func(): _select_talent_tree(tree_id))
		button.add_theme_font_size_override("font_size", 20)
		if tree_id == current_character.talent_tree_id:
			button.modulate = Color(0.55, 0.9, 0.55, 1.0)
		options_box.add_child(button)

	var selected_tree = current_character.get_talent_tree_data()
	description_label.text = "%s\n\n%s\n\nPlaceholder expandible: aquí se añadirán los talentos." % [selected_tree.get("name", "Árbol"), selected_tree.get("description", "")]
	set_preview("Árbol: %s\nNivel máximo: 10\nPuntos por nivel" % selected_tree.get("name", "Sin seleccionar"))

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

	description_label.text = "Define la identidad final del personaje: nombre, sexo y apariencia. Todo se guarda en el mismo perfil."
	_update_final_preview()

func _appearance_title_for(key: String) -> String:
	match key:
		"rostro":
			return "Rostro"
		"piel":
			return "Piel"
		"peinado":
			return "Peinado"
		"color de pelo":
			return "Color del pelo"
	return "Apariencia"

func _appearance_name_for(key: String) -> String:
	var values = appearance_labels[key]
	var index = appearance_index[key]
	return values[index]

func _update_final_preview() -> void:
	set_preview("Nombre: %s\nSexo: %s\nRostro: %s\nPiel: %s\nPeinado: %s\nColor: %s" % [
		current_character.name,
		current_character.sex.capitalize(),
		appearance_labels["rostro"][appearance_index["rostro"]],
		appearance_labels["piel"][appearance_index["piel"]],
		appearance_labels["peinado"][appearance_index["peinado"]],
		appearance_labels["color de pelo"][appearance_index["color de pelo"]]
	])

func _change_appearance_value(key: String, delta: int) -> void:
	var values = appearance_labels[key]
	var current = appearance_index[key]
	current += delta
	if current < 0:
		current = values.size() - 1
	elif current >= values.size():
		current = 0
	appearance_index[key] = current
	build_appearance_step()

func _select_race(race_key: String) -> void:
	current_character.set_race(race_key)
	build_race_step()

func _select_archetype(archetype_key: String) -> void:
	current_character.set_archetype(archetype_key)
	build_archetype_step()

func _select_talent_tree(tree_id: String) -> void:
	current_character.set_talent_tree(tree_id)
	build_talent_step()

func _on_save_pressed() -> void:
	current_character.face = appearance_index["rostro"] + 1
	current_character.skin_tone = appearance_index["piel"] + 1
	current_character.hairstyle = appearance_index["peinado"] + 1
	current_character.hair_color = appearance_index["color de pelo"] + 1
	current_character.name = name_edit.text.strip_edges()
	if current_character.name.is_empty():
		current_character.name = "Nuevo aventurero"

	var character_manager = get_node_or_null("/root/CharacterManager")
	if character_manager == null:
		push_error("CharacterManager no está cargado en /root.")
		return

	var slot_index = character_manager.get_first_empty_slot()
	if slot_index == -1:
		slot_index = 0

	var data = current_character.to_dictionary()
	character_manager.add_character(slot_index, data)
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterSelect.tscn")
