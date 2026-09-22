class_name CharacterData
extends RefCounted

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

const ARCHETYPE_DATA = {
    "físico": {
        "power": 8,
        "energy": 12,
        "resistance": 4,
        "mana": -10,
        "health": 0,
        "agility": 2,
    },
    "mágico": {
        "power": 6,
        "mana": 18,
        "energy": -4,
        "resistance": -2,
        "health": -4,
        "agility": 2,
    },
}

const TALENT_TREE = [
    {
        "id": "talento_01",
        "name": "Tajo rápido",
        "description": "Reduce ligeramente el tiempo de recarga de ataques directos.",
        "type": "offense",
    },
    {
        "id": "talento_02",
        "name": "Escudo sereno",
        "description": "Reduce ligeramente el daño recibido al bloquear.",
        "type": "defense",
    },
    {
        "id": "talento_03",
        "name": "Paso ligero",
        "description": "Mejora ligeramente la agilidad y la evasión.",
        "type": "mobility",
    },
    {
        "id": "talento_04",
        "name": "Rito de recuperación",
        "description": "Aumenta la velocidad de recuperación de salud y recursos.",
        "type": "utility",
    },
]

var name: String = "Nuevo aventurero"
var sex: String = "hombre"
var race: String = "humano"
var archetype: String = "físico"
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
    recalculate_stats()

func set_archetype(value: String) -> void:
    archetype = value.to_lower()
    recalculate_stats()

func recalculate_stats() -> void:
    var race_mod = RACE_DATA.get(race, RACE_DATA["humano"])
    var archetype_mod = ARCHETYPE_DATA.get(archetype, ARCHETYPE_DATA["físico"])

    max_health = 100 + int(race_mod["health"]) + int(archetype_mod["health"])
    max_mana = 80 + int(race_mod["mana"]) + int(archetype_mod["mana"])
    max_energy = 100 + int(race_mod["energy"]) + int(archetype_mod["energy"])

    resistance = 10 + int(race_mod["resistance"]) + int(archetype_mod["resistance"])
    power = 10 + int(race_mod["power"]) + int(archetype_mod["power"])
    agility = 10 + int(race_mod["agility"]) + int(archetype_mod["agility"])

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
    gold += amount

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
    for talent_id in unlocked_talents:
        for talent in TALENT_TREE:
            if talent["id"] == talent_id:
                summary.append(talent["name"])
                break
    return ", ".join(summary)

func to_dictionary() -> Dictionary:
    return {
        "name": name,
        "sex": sex,
        "race": race,
        "archetype": archetype,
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
        "inventory": inventory,
        "equipped": equipped,
    }
