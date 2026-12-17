class_name AbilityDefinition
extends Resource

## Definición editable de una habilidad activa (hechizo o técnica). Un talento
## la concede con `granted_ability_id`; el jugador la asigna manualmente a una
## de las 4 ranuras y `AbilityExecutor` la ejecuta por `effect_kind`, sin que
## el código conozca ids concretos. Costes y cooldowns son valores de contenido
## provisionales, ajustables con pruebas de balance.

@export_group("Identidad")
@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
## Arquetipo que aprende la habilidad: "mágico" (hechizo) o "físico" (técnica).
@export var archetype: String = "mágico"

@export_group("Efecto")
@export_enum("fireball_projectile", "shield_bash") var effect_kind: String = "fireball_projectile"
@export var cost_type: String = "mana"
@export var cost: float = 0.0
@export var cooldown: float = 1.0
@export var damage: float = 0.0
@export var damage_type_id: String = "fire"

@export_group("Proyectil")
@export var projectile_speed: float = 22.0
@export var projectile_range: float = 18.0
@export var projectile_color: Color = Color(1.0, 0.45, 0.1, 1.0)

@export_group("Fuego al impactar")
@export var fire_tick_damage: float = 8.0
@export var fire_tick_interval: float = 1.0
@export var fire_linger_duration: float = 4.0
@export var impact_knockback: float = 0.0
@export var impact_stagger: float = 0.0

@export_group("Golpe con escudo")
@export var bash_range: float = 2.8
@export var bash_arc: float = 110.0
@export var bash_max_targets: int = 3
@export var bash_knockback: float = 8.0
@export var bash_stagger: float = 0.8

func is_spell() -> bool:
	return archetype.to_lower() in ["mágico", "magico", "magical"]

func get_display_name() -> String:
	return TranslationServer.translate(name_key) if not name_key.is_empty() else id

func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if id.strip_edges().is_empty():
		errors.append("el id está vacío")
	if name_key.strip_edges().is_empty():
		errors.append("name_key está vacío (no habrá nombre localizado)")
	if description_key.strip_edges().is_empty():
		errors.append("description_key está vacío (no habrá descripción)")
	if not archetype.to_lower() in ["mágico", "magico", "magical", "físico", "fisico", "physical"]:
		errors.append("archetype debe ser mágico o físico")
	if not cost_type in ["mana", "energy"]:
		errors.append("cost_type debe ser mana o energy")
	if cost < 0.0:
		errors.append("cost no puede ser negativo")
	if cooldown <= 0.0:
		errors.append("cooldown debe ser mayor que 0")
	if damage < 0.0:
		errors.append("damage no puede ser negativo")
	if damage_type_id.strip_edges().is_empty():
		errors.append("damage_type_id está vacío")
	match effect_kind:
		"fireball_projectile":
			if projectile_speed <= 0.0:
				errors.append("projectile_speed debe ser mayor que 0")
			if projectile_range <= 0.0:
				errors.append("projectile_range debe ser mayor que 0")
			if fire_tick_damage < 0.0 or fire_tick_interval <= 0.0 or fire_linger_duration < 0.0:
				errors.append("los parámetros de fuego deben ser válidos")
			if impact_knockback < 0.0 or impact_stagger < 0.0:
				errors.append("impact_knockback e impact_stagger no pueden ser negativos")
		"shield_bash":
			if bash_range <= 0.0:
				errors.append("bash_range debe ser mayor que 0")
			if bash_arc <= 0.0 or bash_arc > 360.0:
				errors.append("bash_arc debe estar entre 0 y 360")
			if bash_max_targets < 1:
				errors.append("bash_max_targets debe ser al menos 1")
			if bash_knockback < 0.0 or bash_stagger < 0.0:
				errors.append("knockback y stagger no pueden ser negativos")
		_:
			errors.append("effect_kind desconocido: " + effect_kind)
	return errors
