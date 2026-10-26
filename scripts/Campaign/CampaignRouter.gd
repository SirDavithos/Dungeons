class_name CampaignRouter
extends RefCounted

const CampaignCatalogResource = preload("res://scripts/Campaign/CampaignCatalog.gd")

static func start_campaign(game_state: Node, campaign_id: StringName, start_mission_id: StringName = &"") -> bool:
	if game_state == null:
		return false
	var campaign = CampaignCatalogResource.get_campaign(campaign_id)
	if campaign == null or campaign.missions.is_empty():
		return false
	var mission_index = 0
	if start_mission_id != &"":
		mission_index = campaign.missions.find(start_mission_id)
		if mission_index < 0:
			return false
	if game_state.active_campaign_id != campaign.id or mission_index == 0:
		game_state.campaign_missions_completed = 0
	game_state.active_campaign_id = campaign.id
	game_state.campaign_mission_index = mission_index
	_select_mission(game_state, campaign.missions[mission_index])
	game_state.save_game_progress()
	return true

static func get_current_mission(game_state: Node) -> Resource:
	if game_state == null:
		return null
	var campaign = CampaignCatalogResource.get_campaign(game_state.active_campaign_id)
	if campaign == null or game_state.campaign_mission_index < 0 or game_state.campaign_mission_index >= campaign.missions.size():
		return null
	return CampaignCatalogResource.get_mission(campaign.missions[game_state.campaign_mission_index])

## Registra la victoria de la misión actual solo si es la que toca por orden.
## Devuelve true cuando con esa victoria queda completada la campaña entera.
static func record_mission_victory(game_state: Node) -> bool:
	if game_state == null:
		return false
	var campaign = CampaignCatalogResource.get_campaign(game_state.active_campaign_id)
	if campaign == null or game_state.campaign_mission_index != game_state.campaign_missions_completed:
		return false
	game_state.campaign_missions_completed += 1
	game_state.save_game_progress()
	return game_state.campaign_missions_completed >= campaign.missions.size()

static func has_next_mission(game_state: Node) -> bool:
	if game_state == null:
		return false
	var campaign = CampaignCatalogResource.get_campaign(game_state.active_campaign_id)
	return campaign != null and game_state.campaign_mission_index + 1 < campaign.missions.size()

static func advance_to_next_mission(game_state: Node) -> Resource:
	if not has_next_mission(game_state):
		return null
	game_state.campaign_mission_index += 1
	var mission_id: StringName = CampaignCatalogResource.get_campaign(game_state.active_campaign_id).missions[game_state.campaign_mission_index]
	_select_mission(game_state, mission_id)
	game_state.save_game_progress()
	return CampaignCatalogResource.get_mission(mission_id)

static func _select_mission(game_state: Node, mission_id: StringName) -> void:
	var mission := CampaignCatalogResource.get_mission(mission_id)
	if mission == null:
		return
	game_state.selected_mission_id = String(mission.id)
	game_state.selected_mission_name = TranslationServer.translate(mission.name_key)