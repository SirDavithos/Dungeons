class_name CampaignCatalog
extends RefCounted

const CampaignDefinitionResource = preload("res://scripts/Campaign/Data/CampaignDefinition.gd")
const MissionDefinitionResource = preload("res://scripts/Campaign/Data/MissionDefinition.gd")
const CAMPAIGN_PATH: String = "res://resources/campaigns/%s.tres"
const MISSION_PATH: String = "res://resources/campaigns/missions/%s.tres"

static func get_campaigns() -> Array[Resource]:
	var campaigns: Array[Resource] = []
	var directory = DirAccess.open("res://resources/campaigns")
	if directory == null:
		return campaigns
	var file_names = directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".tres"):
			continue
		var campaign = ResourceLoader.load("res://resources/campaigns/" + file_name) as CampaignDefinitionResource
		if campaign != null:
			campaigns.append(campaign)
	return campaigns

static func get_campaign(campaign_id: StringName) -> Resource:
	var path = CAMPAIGN_PATH % String(campaign_id)
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as CampaignDefinitionResource

static func get_missions() -> Array[Resource]:
	var missions: Array[Resource] = []
	var directory = DirAccess.open("res://resources/campaigns/missions")
	if directory == null:
		return missions
	var file_names = directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".tres"):
			continue
		var mission = ResourceLoader.load("res://resources/campaigns/missions/" + file_name) as MissionDefinitionResource
		if mission != null:
			missions.append(mission)
	return missions

static func get_mission(mission_id: StringName) -> Resource:
	var path = MISSION_PATH % String(mission_id)
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as MissionDefinitionResource