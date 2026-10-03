extends Control

const CampaignRouterResource = preload("res://scripts/Campaign/CampaignRouter.gd")
const FIRST_CAMPAIGN_ID: StringName = &"last_bastion"

@onready var chapter_1_button: Button = %Chapter1Button
@onready var chapter_2_button: Button = %Chapter2Button
@onready var chapter_3_button: Button = %Chapter3Button
@onready var play_button: Button = %PlayButton
@onready var back_button: Button = %BackButton

var selected_mission_id: StringName = &"bastion"

func _ready() -> void:
	chapter_1_button.pressed.connect(_on_chapter_1_pressed)
	chapter_2_button.pressed.connect(_on_chapter_2_pressed)
	chapter_3_button.pressed.connect(_on_chapter_3_pressed)
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(_on_back_pressed)

func _on_chapter_1_pressed() -> void:
	selected_mission_id = &"bastion"

func _on_chapter_2_pressed() -> void:
	selected_mission_id = &"gharok"

func _on_chapter_3_pressed() -> void:
	selected_mission_id = &"temple"

func _on_play_pressed() -> void:
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("GameState no está disponible para iniciar la campaña")
		return
	if not CampaignRouterResource.start_campaign(game_state, FIRST_CAMPAIGN_ID, selected_mission_id):
		push_error("No se pudo iniciar la campaña %s" % FIRST_CAMPAIGN_ID)
		return
	var mission = CampaignRouterResource.get_current_mission(game_state)
	if mission == null or mission.scene == null:
		push_error("La misión elegida no tiene escena asociada")
		return
	get_tree().change_scene_to_packed(mission.scene)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/DifficultySelection.tscn")
