class_name CampaignCatalog
extends RefCounted

const CampaignDefinitionResource = preload("res://scripts/Campaign/Data/CampaignDefinition.gd")
const MissionDefinitionResource = preload("res://scripts/Campaign/Data/MissionDefinition.gd")
const CAMPAIGN_DIRECTORY: String = "res://resources/campaigns"
const CAMPAIGN_PATH: String = "res://resources/campaigns/%s.tres"
const MISSION_DIRECTORY: String = "res://resources/campaigns/missions"
const MISSION_PATH: String = "res://resources/campaigns/missions/%s.tres"

## Campañas jugables ordenadas por nombre de archivo. Se descartan las que no
## declaran misiones para que el tablero nunca muestre un pergamino vacío.
static func get_campaigns() -> Array[CampaignDefinition]:
	var campaigns: Array[CampaignDefinition] = []
	var directory := DirAccess.open(CAMPAIGN_DIRECTORY)
	if directory == null:
		push_error("CampaignCatalog: no se pudo abrir '%s'." % CAMPAIGN_DIRECTORY)
		return campaigns
	var file_names := directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".tres"):
			continue
		var campaign := ResourceLoader.load(CAMPAIGN_DIRECTORY + "/" + file_name) as CampaignDefinition
		if campaign == null:
			continue
		if campaign.missions.is_empty():
			push_warning("CampaignCatalog: la campaña '%s' no declara misiones." % file_name)
			continue
		campaigns.append(campaign)
	return campaigns

static func get_campaign(campaign_id: StringName) -> CampaignDefinition:
	var path := CAMPAIGN_PATH % String(campaign_id)
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as CampaignDefinition

static func get_missions() -> Array[MissionDefinition]:
	var missions: Array[MissionDefinition] = []
	var directory := DirAccess.open(MISSION_DIRECTORY)
	if directory == null:
		return missions
	var file_names := directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".tres"):
			continue
		var mission := ResourceLoader.load(MISSION_DIRECTORY + "/" + file_name) as MissionDefinition
		if mission != null:
			missions.append(mission)
	return missions

static func get_mission(mission_id: StringName) -> MissionDefinition:
	var path := MISSION_PATH % String(mission_id)
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as MissionDefinition

## Primera campaña válida, usada como respaldo si la selección guardada ya no
## existe (por ejemplo, al eliminar una campaña del proyecto).
static func get_default_campaign() -> CampaignDefinition:
	var campaigns := get_campaigns()
	return campaigns[0] if not campaigns.is_empty() else null

static func campaign_name(campaign: CampaignDefinition) -> String:
	if campaign == null or campaign.name_key.is_empty():
		return ""
	return TranslationServer.translate(campaign.name_key)

static func campaign_description(campaign: CampaignDefinition) -> String:
	if campaign == null or campaign.description_key.is_empty():
		return ""
	return TranslationServer.translate(campaign.description_key)

static func mission_name(mission: MissionDefinition) -> String:
	if mission == null or mission.name_key.is_empty():
		return ""
	return TranslationServer.translate(mission.name_key)
