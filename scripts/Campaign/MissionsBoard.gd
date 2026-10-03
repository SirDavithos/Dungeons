extends Control

const CampaignRouterResource = preload("res://scripts/Campaign/CampaignRouter.gd")
const CampaignCatalogResource = preload("res://scripts/Campaign/CampaignCatalog.gd")
const FIRST_CAMPAIGN_ID: StringName = &"last_bastion"

@onready var mission_one_button: Button = %MissionOneButton
@onready var mission_two_button: Button = %MissionTwoButton
@onready var mission_three_button: Button = %MissionThreeButton
@onready var back_button: Button = %BackButton

var selected_mission_id: String = "bastion"
var mission_buttons: Array[Button] = []
var active_campaign: Resource = null

func _ready() -> void:
	mission_buttons = [mission_one_button, mission_two_button, mission_three_button]
	active_campaign = CampaignCatalogResource.get_campaign(FIRST_CAMPAIGN_ID)
	_refresh_mission_buttons()

	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		selected_mission_id = game_state.selected_mission_id
	_apply_selected_mission_style()
	back_button.pressed.connect(_on_back_pressed)
	mission_one_button.grab_focus()

func _refresh_mission_buttons() -> void:
	if active_campaign == null:
		for button in mission_buttons:
			button.disabled = true
		return

	for index in range(mission_buttons.size()):
		var button = mission_buttons[index]
		button.disabled = index >= active_campaign.missions.size()
		if button.disabled:
			button.text = "Próximamente"
			continue
		var mission = CampaignCatalogResource.get_mission(active_campaign.missions[index])
		if mission == null:
			button.disabled = true
			button.text = "Próximamente"
			continue
		button.text = mission.display_name
		button.pressed.disconnect_all()
		button.pressed.connect(_select_mission.bind(String(mission.id), mission.display_name))

func _apply_selected_mission_style() -> void:
	for index in range(mission_buttons.size()):
		var button = mission_buttons[index]
		button.modulate = Color.WHITE
		if active_campaign != null and index < active_campaign.missions.size():
			var mission_id = String(active_campaign.missions[index])
			if mission_id == selected_mission_id:
				button.modulate = Color(0.5, 1.0, 0.7, 1.0)

func _select_mission(mission_id: String, mission_name: String) -> void:
	selected_mission_id = mission_id
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		return
	if not CampaignRouterResource.start_campaign(game_state, FIRST_CAMPAIGN_ID, StringName(mission_id)):
		push_error("No se pudo iniciar la campaña %s" % FIRST_CAMPAIGN_ID)
		return
	mission_name = game_state.selected_mission_name
	_apply_selected_mission_style()
	print("Nivel seleccionado: %s" % mission_name)
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
