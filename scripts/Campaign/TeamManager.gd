extends Control

@onready var add_member_button: Button = %AddMemberButton
@onready var remove_member_button: Button = %RemoveMemberButton
@onready var continue_button: Button = %ContinueButton
@onready var back_button: Button = %BackButton
@onready var title_label: Label = $Margin/VBox/Title
@onready var panel_text: Label = $Margin/VBox/Panel/PanelText

func _ready() -> void:
	add_member_button.pressed.connect(_on_add_member_pressed)
	remove_member_button.pressed.connect(_on_remove_member_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	back_button.pressed.connect(_on_back_pressed)
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	add_member_button.grab_focus()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()

func _apply_language_labels() -> void:
	title_label.text = tr("UI_MANAGE_TEAM")
	panel_text.text = "\n".join([
		tr("UI_TEAM_MEMBERS"),
		"1. " + tr("UI_TEAM_PRIMARY_CHARACTER"),
		"2. " + tr("UI_BOT_OPTION") % tr("UI_PRESET_GUARDIAN"),
		"3. " + tr("UI_BOT_OPTION") % tr("UI_PRESET_HEALER"),
		"4. " + tr("UI_BOT_OPTION") % tr("UI_PRESET_ROGUE"),
		tr("UI_TEAM_MANAGEMENT_HINT"),
	])
	add_member_button.text = tr("UI_ADD_TEAM_MEMBER")
	remove_member_button.text = tr("UI_REMOVE_TEAM_MEMBER")
	continue_button.text = tr("UI_CONTINUE")
	back_button.text = tr("UI_BACK")

func _on_add_member_pressed() -> void:
	print("Añadir miembro al equipo")

func _on_remove_member_pressed() -> void:
	print("Eliminar miembro del equipo")

func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/MissionsBoard.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
