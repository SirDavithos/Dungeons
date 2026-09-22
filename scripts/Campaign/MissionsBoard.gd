extends Control

@onready var mission_one_button: Button = %MissionOneButton
@onready var mission_two_button: Button = %MissionTwoButton
@onready var mission_three_button: Button = %MissionThreeButton
@onready var start_button: Button = %StartButton
@onready var back_button: Button = %BackButton

var selected_mission_id: String = "bastion"

func _ready() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		selected_mission_id = game_state.selected_mission_id
		_apply_selected_mission_style()
	mission_one_button.pressed.connect(_on_mission_one_pressed)
	mission_two_button.pressed.connect(_on_mission_two_pressed)
	mission_three_button.pressed.connect(_on_mission_three_pressed)
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _apply_selected_mission_style() -> void:
	mission_one_button.modulate = Color(1, 1, 1, 1)
	mission_two_button.modulate = Color(1, 1, 1, 1)
	mission_three_button.modulate = Color(1, 1, 1, 1)
	match selected_mission_id:
		"bastion":
			mission_one_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"gharok":
			mission_two_button.modulate = Color(0.5, 1.0, 0.7, 1.0)
		"temple":
			mission_three_button.modulate = Color(0.5, 1.0, 0.7, 1.0)

func _select_mission(mission_id: String, mission_name: String) -> void:
	selected_mission_id = mission_id
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.selected_mission_id = mission_id
		game_state.selected_mission_name = mission_name
	_apply_selected_mission_style()
	print("Campaña seleccionada: %s" % mission_name)

func _on_mission_one_pressed() -> void:
	_select_mission("bastion", "La caída del bastión")

func _on_mission_two_pressed() -> void:
	_select_mission("gharok", "Minas de Gharok")

func _on_mission_three_pressed() -> void:
	_select_mission("temple", "El templo olvidado")

func _on_start_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		if game_state.selected_mission_id == "":
			game_state.selected_mission_id = "bastion"
		if game_state.selected_mission_name == "":
			game_state.selected_mission_name = "La caída del bastión"
	var target_scene = "res://scenes/Gameplay/Game.tscn"
	if game_state != null:
		if game_state.selected_mission_id == "bastion":
			target_scene = "res://scenes/Gameplay/BastionLevel.tscn"
		elif game_state.selected_mission_id == "gharok":
			target_scene = "res://scenes/Gameplay/GharokLevel.tscn"
		elif game_state.selected_mission_id == "temple":
			target_scene = "res://scenes/Gameplay/TempleLevel.tscn"
	get_tree().change_scene_to_file(target_scene)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
