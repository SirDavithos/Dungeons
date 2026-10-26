class_name CampaignDefinition
extends Resource

## Campaña jugable: agrupa misiones ordenadas y su presentación en el tablero.
## El nombre y la descripción son claves de `translations/ui.csv`, no texto
## literal, para que añadir una campaña no requiera tocar código.

@export var id: StringName
@export var name_key: String
@export var description_key: String
@export var missions: Array[StringName] = []
## Oro que recibe el personaje jugable al completar la última misión. Es
## provisional: se ajusta con pruebas de economía.
@export var completion_reward_gold: int = 0


func has_mission(mission_id: StringName) -> bool:
	return missions.has(mission_id)
