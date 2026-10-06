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
        "health": -10,
        "mana": 20,
        "energy": 10,
        "resistance": -2,
        "power": 2,
        "agility": 8,
    },
    "enano": {
        "health": 10,
        "mana": -80,
        "energy": -20,
        "resistance": 8,
        "power": 4,
        "agility": -6,
    },
}

const TALENT_TREES: Dictionary = {
    "mágico": {
        "elemental": {"name": "Elemental", "description": "Hechizos y buffs elementales.", "talents": []},
        "arcano": {"name": "Arcano", "description": "Misiles arcanos y hechizos de control.", "talents": []},
        "sacerdote": {"name": "Sacerdote", "description": "Mejoras de equipo y curación.", "talents": []},
    },
    "físico": {
        "arquero_cazador": {"name": "Arquero / Cazador", "description": "Técnicas de disparo y experiencia con el arco.", "talents": []},
        "caballero": {"name": "Caballero", "description": "Armas variadas y técnicas refinadas.", "talents": []},
        "picaro": {"name": "Pícaro", "description": "Mañas, experiencia callejera y técnicas de bajo honor.", "talents": []},
    },
}

var name: String = "Nuevo aventurero"
var sex: String = "hombre"
var race: String = "humano"
var archetype: String = "físico"
var talent_tree_id: String = "arquero_cazador"
var face: int = 1
var skin_tone: int = 1
var hairstyle: int = 1
var hair_color: int = 1

var level: int = 1
var talent_points: int = 0
var unlocked_talents: Array = []
var unlocked_skills: Array = []

var max_health: int = 100
var max_mana: int = 80
var max_energy: int = 100
var health: int = 100
var mana: int = 80
var energy: int = 100

var resistance: int = 10
var power: int = 10
var agility: int = 10

var gold: int = 0
var silver: int = 0
var copper: int = 0
var inventory: Array = []
var equipped: Dictionary = {
    "weapon": null,
    "armor": null,
    "trinket": null,
}

func _init() -> void:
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
        archetype = requested_archetype if requested_archetype in TALENT_TREES else "físico"
    _set_default_talent_tree()
    recalculate_stats()

func _set_default_talent_tree() -> void:
    var trees = get_available_talent_trees()
    if not talent_tree_id in trees:
        talent_tree_id = trees[0] if not trees.is_empty() else ""

func get_available_talent_trees() -> Array:
    return TALENT_TREES.get(archetype, {}).keys()

func set_talent_tree(tree_id: String) -> bool:
    if not tree_id in get_available_talent_trees():
        return false
    talent_tree_id = tree_id
    return true

func get_talent_tree_data() -> Dictionary:
    return TALENT_TREES.get(archetype, {}).get(talent_tree_id, {})

func recalculate_stats() -> void:
    var race_mod = RACE_DATA.get(race, RACE_DATA["humano"])

    max_health = 100 + int(race_mod["health"])
    max_mana = 80 + int(race_mod["mana"])
    max_energy = 100 + int(race_mod["energy"])

    resistance = 10 + int(race_mod["resistance"])
    power = 10 + int(race_mod["power"])
    agility = 10 + int(race_mod["agility"])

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
    talent_points += 1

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

func add_talent(talent_id: String) -> void:
    if talent_id in unlocked_talents:
        return
    if talent_points <= 0:
        return
    unlocked_talents.append(talent_id)
    talent_points -= 1

func get_talent_summary() -> String:
    if unlocked_talents.is_empty():
        return "Sin talentos desbloqueados"
    var summary: Array = []
    var tree_data = get_talent_tree_data()
    for talent_id in unlocked_talents:
        for talent in tree_data.get("talents", []):
            if talent.get("id") == talent_id:
                summary.append(talent.get("name", talent_id))
                break
    return ", ".join(summary)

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
        "level": level,
        "talent_points": talent_points,
        "unlocked_talents": unlocked_talents,
        "unlocked_skills": unlocked_skills,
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
        "inventory": inventory,
        "equipped": equipped,
    }
