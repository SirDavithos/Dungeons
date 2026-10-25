class_name TalentCatalog
extends RefCounted

## Registro de talentos. Escanea `res://resources/talents/` y traduce un id a su
## `TalentDefinition`. Añadir un talento consiste en crear su `.tres` y sus filas
## de `ui.csv`; no hay que editar ningún `match`.

const TALENTS_ROOT := "res://resources/talents"
const TREES_ROOT := "res://resources/talents/trees"
const RESPEC_GOLD_PER_POINT := 20

const _STAT_LABEL_KEYS := {
	"max_health": "UI_STAT_HEALTH_NAME",
	"max_mana": "UI_STAT_MANA_NAME",
	"max_energy": "UI_STAT_ENERGY_NAME",
	"resistance": "UI_STAT_RESISTANCE_NAME",
	"power": "UI_STAT_POWER_NAME",
	"agility": "UI_STAT_AGILITY_NAME",
	"melee_damage_pct": "UI_TALENT_LABEL_MELEE",
	"ranged_damage_pct": "UI_TALENT_LABEL_RANGED",
	"magic_damage_pct": "UI_TALENT_LABEL_MAGIC",
	"backstab_damage_pct": "UI_TALENT_LABEL_BACKSTAB",
	"move_speed_pct": "UI_TALENT_LABEL_SPEED",
}

static var _definitions: Dictionary = {}
static var _trees: Dictionary = {}
static var _loaded: bool = false

static func reload() -> void:
	_definitions.clear()
	_trees.clear()
	_loaded = false
	_ensure_loaded()

static func get_definition(talent_id: String) -> TalentDefinition:
	_ensure_loaded()
	return _definitions.get(talent_id) as TalentDefinition

static func get_tree(tree_id: String) -> TalentTreeDefinition:
	_ensure_loaded()
	return _trees.get(tree_id) as TalentTreeDefinition

static func get_trees() -> Array[TalentTreeDefinition]:
	_ensure_loaded()
	var trees: Array[TalentTreeDefinition] = []
	for tree in _trees.values():
		trees.append(tree)
	trees.sort_custom(func(a: TalentTreeDefinition, b: TalentTreeDefinition) -> bool: return a.id < b.id)
	return trees

static func get_tree_ids_for_archetype(archetype: String) -> Array[String]:
	var ids: Array[String] = []
	for tree in get_trees():
		if tree.archetype == archetype:
			ids.append(tree.id)
	return ids

static func get_tree_name(tree_id: String) -> String:
	var tree := get_tree(tree_id)
	return _t(tree.name_key) if tree != null else tree_id

static func get_tree_description(tree_id: String) -> String:
	var tree := get_tree(tree_id)
	return _t(tree.description_key) if tree != null else ""

static func get_all() -> Array[TalentDefinition]:
	_ensure_loaded()
	var definitions: Array[TalentDefinition] = []
	for definition in _definitions.values():
		definitions.append(definition)
	definitions.sort_custom(func(a: TalentDefinition, b: TalentDefinition) -> bool:
		if a.tier != b.tier:
			return a.tier < b.tier
		return a.id < b.id
	)
	return definitions

static func get_tree_talents(tree_id: String) -> Array[TalentDefinition]:
	var definitions: Array[TalentDefinition] = []
	for definition in get_all():
		if not definition.is_shared() and definition.tree_id == tree_id:
			definitions.append(definition)
	return definitions

static func get_shared_talents() -> Array[TalentDefinition]:
	var definitions: Array[TalentDefinition] = []
	for definition in get_all():
		if definition.is_shared():
			definitions.append(definition)
	return definitions

static func get_root(tree_id: String) -> TalentDefinition:
	for definition in get_tree_talents(tree_id):
		if definition.is_root():
			return definition
	return null

static func has_root(character: Dictionary) -> bool:
	for talent_id in _unlocked_ids(character):
		var definition := get_definition(str(talent_id))
		if definition != null and definition.is_root():
			return true
	return false

static func get_bonuses(unlocked_talents: Array) -> Dictionary:
	var totals: Dictionary = {}
	for talent_id in unlocked_talents:
		var definition := get_definition(str(talent_id))
		if definition == null:
			continue
		for bonus_key in definition.bonuses:
			if not str(bonus_key) in TalentDefinition.BONUS_KEYS:
				continue
			totals[bonus_key] = float(totals.get(bonus_key, 0.0)) + float(definition.bonuses[bonus_key])
	return totals

## Copia de los datos del personaje con los bonus de talentos ya aplicados.
## No muta el guardado: los valores base siguen siendo la fuente de verdad.
static func effective_stats(character: Dictionary) -> Dictionary:
	var stats := character.duplicate(true)
	var bonuses := get_bonuses(character.get("unlocked_talents", []))
	for key in ["max_health", "max_mana", "max_energy", "resistance", "power", "agility"]:
		stats[key] = int(stats.get(key, 0)) + int(bonuses.get(key, 0))
	for current_key in ["health", "mana", "energy"]:
		var max_key := "max_%s" % current_key
		if stats.has(current_key) and stats.has(max_key):
			stats[current_key] = clampi(int(stats[current_key]), 0, int(stats[max_key]))
	return stats

static func get_unlock_block_reason(character: Dictionary, talent_id: String) -> String:
	var definition := get_definition(talent_id)
	if definition == null:
		return _t("UI_TALENT_UNKNOWN")
	var unlocked := _unlocked_ids(character)
	if talent_id in unlocked:
		return _t("UI_TALENT_ALREADY_OWNED")
	if not definition.is_shared() and definition.tree_id != str(character.get("talent_tree_id", "")):
		return _t("UI_TALENT_WRONG_TREE")
	if not has_root(character) and not definition.is_root():
		return _t("UI_TALENT_ROOT_REQUIRED")
	if int(character.get("level", 1)) < definition.min_level:
		return _t("UI_TALENT_LEVEL_REQUIRED") % definition.min_level
	for required_id in definition.requires:
		if not required_id in unlocked:
			var required := get_definition(required_id)
			var required_name := _t(required.name_key) if required != null else required_id
			return _t("UI_TALENT_REQUIRES") % required_name
	if int(character.get("talent_points", 0)) <= 0:
		return _t("UI_NO_TALENT_POINTS")
	return ""

static func can_unlock(character: Dictionary, talent_id: String) -> bool:
	return get_unlock_block_reason(character, talent_id).is_empty()

static func get_refundable_talents(character: Dictionary) -> Array[String]:
	var refundable: Array[String] = []
	for talent_id in _unlocked_ids(character):
		var definition := get_definition(str(talent_id))
		if definition != null and not definition.is_root():
			refundable.append(str(talent_id))
	return refundable

static func get_respec_cost(character: Dictionary) -> int:
	return get_refundable_talents(character).size() * RESPEC_GOLD_PER_POINT

static func describe_bonuses(bonuses: Dictionary) -> String:
	var lines: PackedStringArray = []
	for bonus_key in bonuses:
		if not str(bonus_key) in TalentDefinition.BONUS_KEYS:
			continue
		var label := _t(str(_STAT_LABEL_KEYS.get(bonus_key, bonus_key)))
		var value := int(round(float(bonuses[bonus_key])))
		if str(bonus_key).ends_with("_pct"):
			lines.append(_t("UI_TALENT_BONUS_PERCENT") % [value, label])
		else:
			lines.append(_t("UI_TALENT_BONUS_FLAT") % [value, label])
	return "\n".join(lines)

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_definitions.clear()
	_trees.clear()
	_scan_directory(TALENTS_ROOT)
	_scan_trees()
	_validate_requirements()

static func _scan_directory(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("TalentCatalog: no se pudo abrir '%s'." % directory_path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var resource_path := directory_path.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if resource is TalentDefinition:
			_register(resource as TalentDefinition, resource_path)
	for subdirectory in directory.get_directories():
		_scan_directory(directory_path.path_join(subdirectory))

static func _scan_trees() -> void:
	var directory := DirAccess.open(TREES_ROOT)
	if directory == null:
		push_error("TalentCatalog: no se pudo abrir '%s'." % TREES_ROOT)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var resource_path := TREES_ROOT.path_join(file_name)
		var resource := ResourceLoader.load(resource_path)
		if not resource is TalentTreeDefinition:
			continue
		var tree := resource as TalentTreeDefinition
		for error in tree.validate():
			push_error("TalentCatalog: rama '%s' (%s): %s." % [tree.id, resource_path, error])
		if _trees.has(tree.id):
			push_error("TalentCatalog: rama duplicada '%s' en '%s'." % [tree.id, resource_path])
			continue
		_trees[tree.id] = tree

static func _register(definition: TalentDefinition, resource_path: String) -> void:
	for error in definition.validate():
		push_error("TalentCatalog: '%s' (%s): %s." % [definition.id, resource_path, error])
	if _definitions.has(definition.id):
		push_error("TalentCatalog: id duplicado '%s' en '%s'." % [definition.id, resource_path])
		return
	_definitions[definition.id] = definition

static func _validate_requirements() -> void:
	for definition in _definitions.values():
		var talent := definition as TalentDefinition
		if not talent.is_shared() and not _trees.has(talent.tree_id):
			push_error("TalentCatalog: '%s' pertenece a la rama inexistente '%s'." % [talent.id, talent.tree_id])
		for required_id in talent.requires:
			var required := get_definition(required_id)
			if required == null:
				push_error("TalentCatalog: '%s' requiere '%s', que no existe." % [talent.id, required_id])
			elif required.tree_id != talent.tree_id:
				push_error("TalentCatalog: '%s' requiere '%s' de otra rama." % [talent.id, required_id])
	for tree_id in _trees:
		if get_root(tree_id) == null:
			push_error("TalentCatalog: la rama '%s' no tiene talento raíz." % tree_id)

static func _unlocked_ids(character: Dictionary) -> Array:
	var unlocked = character.get("unlocked_talents", [])
	return unlocked if unlocked is Array else []

static func _t(key: String) -> String:
	if key.is_empty():
		return ""
	return String(TranslationServer.translate(key))
