class_name CharacterData
extends RefCounted

const CurrencySystem = preload("res://scripts/Systems/CurrencySystem.gd")

const RACE_DATA = {
    "humano": {
        "health": 0,
        "mana": 0,
        "energy": 0,
        "resistance": 0,
        "power": 0,
        "agility": 0,
    },
    "elfo": {
        "health": -20,
        "mana": 20,
        "energy": 10,
        "resistance": -2,
        "power": 2,
        "agility": 8,
    },
    "enano": {
        "health": 5,
        "mana": -80,
        "energy": -20,
        "resistance": 8,
        "power": 4,
        "agility": -6,
    },
}

var name: String = "Nuevo aventurero"
var sex: String = "hombre"
var race: String = "humano"
var archetype: String = "físico"
var talent_tree_id: String = ""
var face: int = 1
var skin_tone: int = 1
var hairstyle: int = 1
var hair_color: int = 1
var beard: int = 1
var earrings: int = 1

var level: int = 1
var talent_points: int = 0
var unlocked_talents: Array = []
var unlocked_skills: Array = []
## Asignación manual a las 4 ranuras R/F/V/T (ids de habilidad o "").
var assigned_abilities: Array = ["", "", "", ""]

var max_health: int = 100
var max_mana: int = 80
var max_energy: int = 100
var health: int = 100
var mana: int = 80
var energy: int = 100

var resistance: int = 2
var power: int = 10
var agility: int = 10

var gold: int = 0
var silver: int = 0
var copper: int = 0

func _init() -> void:
    _set_default_talent_tree()
    sync_talent_points()
    recalculate_stats()

func set_race(value: String) -> void:
    race = value.to_lower()
    if race == "enano" and archetype == "mágico":
        archetype = "físico"
        _set_default_talent_tree()
    recalculate_stats()

func set_archetype(value: String) -> void:
    var requested_archetype = value.to_lower()
    if requested_archetype == "mágico" and race == "enano":
        archetype = "físico"
    else:
        archetype = requested_archetype if requested_archetype in ["físico", "mágico"] else "físico"
    _set_default_talent_tree()
    recalculate_stats()

func _set_default_talent_tree() -> void:
    var trees = get_available_talent_trees()
    if not talent_tree_id in trees:
        talent_tree_id = trees[0] if not trees.is_empty() else ""

func get_available_talent_trees() -> Array:
    return TalentCatalog.get_tree_ids_for_archetype(archetype)

func set_talent_tree(tree_id: String) -> bool:
    if not tree_id in get_available_talent_trees():
        return false
    talent_tree_id = tree_id
    return true

## Un punto por nivel, empezando en el nivel 1. Se deriva del nivel y de los
## talentos ya gastados, así que el respec y las partidas antiguas cuadran solos.
func sync_talent_points() -> void:
    talent_points = maxi(0, level - unlocked_talents.size())

func can_unlock_talent(talent_id: String) -> bool:
    return get_talent_block_reason(talent_id).is_empty()

func get_talent_block_reason(talent_id: String) -> String:
    return TalentCatalog.get_unlock_block_reason(to_dictionary(), talent_id)

func recalculate_stats() -> void:
    var race_mod = RACE_DATA.get(race, RACE_DATA["humano"])

    max_health = 100 + int(race_mod["health"])
    max_mana = 80 + int(race_mod["mana"])
    max_energy = 100 + int(race_mod["energy"])

    resistance = 2 + int(race_mod["resistance"])
    power = 10 + int(race_mod["power"])
    agility = 10 + int(race_mod["agility"])

    # Los bonus de talentos no se hornean aquí: el guardado conserva los valores
    # base y TalentCatalog.effective_stats() los aplica al leer. Así un cambio
    # de talentos o un respec no acumula bonificaciones.
    max_health = maxi(30, max_health)
    max_mana = maxi(0, max_mana)
    max_energy = maxi(20, max_energy)

    health = max_health
    mana = max_mana
    energy = max_energy

func gain_level() -> void:
    if level >= 10:
        return
    level += 1
    sync_talent_points()

func gain_gold(amount: int) -> void:
    _add_currency("gold", amount)

func gain_silver(amount: int) -> void:
    _add_currency("silver", amount)

func gain_copper(amount: int) -> void:
    _add_currency("copper", amount)

func _add_currency(denomination: String, amount: int) -> void:
    var balance: Dictionary = {"gold": gold, "silver": silver, "copper": copper}
    CurrencySystem.add_coins(balance, denomination, amount)
    gold = int(balance["gold"])
    silver = int(balance["silver"])
    copper = int(balance["copper"])

func add_talent(talent_id: String) -> bool:
    if not can_unlock_talent(talent_id):
        return false
    unlocked_talents.append(talent_id)
    sync_talent_points()
    return true

func get_talent_summary() -> String:
    if unlocked_talents.is_empty():
        return TranslationServer.translate("UI_NO_TALENTS")
    var names: Array = []
    for talent_id in unlocked_talents:
        var talent = TalentCatalog.get_definition(talent_id)
        names.append(TranslationServer.translate(talent.name_key) if talent != null else talent_id)
    return ", ".join(names)

func to_dictionary() -> Dictionary:
    return {
        "name": name,
        "sex": sex,
        "race": race,
        "archetype": archetype,
        "talent_tree_id": talent_tree_id,
        "face": face,
        "skin_tone": skin_tone,
        "hairstyle": hairstyle,
        "hair_color": hair_color,
        "beard": beard,
        "earrings": earrings,
        "level": level,
        "talent_points": talent_points,
        "unlocked_talents": unlocked_talents,
        "unlocked_skills": unlocked_skills,
        "assigned_abilities": assigned_abilities,
        "max_health": max_health,
        "max_mana": max_mana,
        "max_energy": max_energy,
        "health": health,
        "mana": mana,
        "energy": energy,
        "resistance": resistance,
        "power": power,
        "agility": agility,
        "gold": gold,
        "silver": silver,
        "copper": copper,
        "starting_kit_path": "",
        "starting_kit_applied": false,
    }
