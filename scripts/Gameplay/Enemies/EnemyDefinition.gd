class_name EnemyDefinition
extends Resource

## Datos compartidos e inmutables de un tipo de enemigo. Un `.tres` por tipo bajo
## `res://resources/enemies/`; el `id` es lo que piden los spawns y la red.
##
## `special` comparte criatura y habilidades entre control por IA y humano;
## en cooperativo la controla la IA. La aparición dinámica del Director sigue
## pendiente.

const CATEGORY_COMMON := "common"
const CATEGORY_ELITE := "elite"
const CATEGORY_BOSS := "boss"
const CATEGORY_SPECIAL := "special"

@export_group("Identidad")
@export var id: String = ""
@export_enum("common", "elite", "boss", "special") var category: String = CATEGORY_COMMON

@export_group("Combate")
## `power` y `resistance` son las mismas estadísticas que usa el jugador. El
## daño total es `power + daño del arma`; la armadura y el bloqueo salen del
## equipo, no de aquí.
@export var max_health: float = 40.0
@export var power: float = 35.0
@export var resistance: float = 0.0
@export var move_speed: float = 2.0
## Tipo de daño del ataque natural, solo cuando no lleva arma.
@export var damage_type_id: String = "bludgeoning"
@export var equipment_profile: EnemyEquipmentProfile = null
## Solo para enemigos que atacan a distancia; un melee lo deja en `null`.
@export var ai_profile: EnemyAIProfile = null
## Habilidad de pounce compartida por los controladores compatibles.
@export var pounce_profile: EnemyPounceProfile = null

@export_group("Aspecto")
@export_enum("humanoid", "quadruped") var visual_kind: String = "humanoid"
@export var body_size: Vector3 = Vector3(1.0, 1.6, 1.0)
@export var body_color: Color = Color(0.9, 0.22, 0.22, 1.0)

@export_group("Sentidos")
@export var sight_range: float = 14.0
@export var sight_angle_deg: float = 110.0
@export var hearing_acuity: float = 1.0
@export var shout_radius: float = 12.0
@export var forget_time: float = 6.0

func validate() -> Array[String]:
	var errors: Array[String] = []
	if id.strip_edges().is_empty():
		errors.append("id vacío")
	if max_health <= 0.0:
		errors.append("max_health debe ser mayor que 0")
	if power < 0.0:
		errors.append("power no puede ser negativo")
	if resistance < 0.0:
		errors.append("resistance no puede ser negativa")
	if move_speed <= 0.0:
		errors.append("move_speed debe ser mayor que 0")
	if sight_range <= 0.0:
		errors.append("sight_range debe ser mayor que 0")
	if sight_angle_deg <= 0.0 or sight_angle_deg > 360.0:
		errors.append("sight_angle_deg debe estar entre 0 y 360")
	if hearing_acuity <= 0.0:
		errors.append("hearing_acuity debe ser mayor que 0")
	if forget_time < 0.0:
		errors.append("forget_time no puede ser negativo")
	if ai_profile != null:
		errors.append_array(ai_profile.validate())
	if pounce_profile != null:
		if category != CATEGORY_SPECIAL:
			errors.append("pounce_profile solo se permite para category 'special'")
		errors.append_array(pounce_profile.validate())
	return errors
