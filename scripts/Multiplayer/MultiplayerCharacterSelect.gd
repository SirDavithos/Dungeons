extends Control

@onready var slot_1: Button = %Slot1
@onready var slot_2: Button = %Slot2
@onready var slot_3: Button = %Slot3
@onready var slot_4: Button = %Slot4
@onready var create_button: Button = %CreateButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title

func _ready() -> void:
	slot_1.pressed.connect(func(): _on_slot_selected(1))
	slot_2.pressed.connect(func(): _on_slot_selected(2))
	slot_3.pressed.connect(func(): _on_slot_selected(3))
	slot_4.pressed.connect(func(): _on_slot_selected(4))
	create_button.pressed.connect(_on_create_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	slot_1.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_SELECT_CHARACTER")
	slot_1.text = _character_slot_text(1)
	slot_2.text = _character_slot_text(2)
	slot_3.text = _character_slot_text(3)
	slot_4.text = _character_slot_text(4)
	create_button.text = tr("UI_CREATE_CHARACTER")
	back_button.text = tr("UI_BACK")

func _character_slot_text(slot_number: int) -> String:
	return tr("UI_CHARACTER_SLOT") % slot_number

func _on_slot_selected(slot_number: int) -> void:
	print(tr("UI_CHARACTER_SLOT_SELECTED") % _character_slot_text(slot_number))
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _on_create_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Character/CharacterCreation.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Multiplayer/Multiplayer.tscn")
