class_name ExtrasCatalog
extends RefCounted

const CATALOG_PATH: String = "res://extras/catalog/catalog.json"
const CATEGORIES: Array[String] = ["music", "lore", "gallery"]

var _categories: Dictionary = {}

func load_catalog() -> bool:
	var file = FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open Extras catalog at '%s'." % CATALOG_PATH)
		return false

	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK:
		push_error("Could not parse Extras catalog at line %d: %s" % [
			parser.get_error_line(),
			parser.get_error_message(),
		])
		return false
	if not parser.data is Dictionary:
		push_error("Extras catalog root must be a Dictionary.")
		return false

	var loaded_categories = parser.data.get("categories", {})
	if not loaded_categories is Dictionary:
		push_error("Extras catalog must contain a categories Dictionary.")
		return false
	if not _validate_categories(loaded_categories):
		return false

	_categories = loaded_categories
	return true

func get_category_title(category: String, locale_code: String) -> String:
	var category_data: Dictionary = _categories.get(category, {})
	var titles: Dictionary = category_data.get("title", {})
	return str(titles.get(locale_code, titles.get("en", "")))

func get_entries(category: String) -> Array:
	var category_data: Dictionary = _categories.get(category, {})
	return category_data.get("entries", [])

func get_entry(category: String, entry_id: String) -> Dictionary:
	for entry in get_entries(category):
		if str(entry.get("id", "")) == entry_id:
			return entry
	return {}

func get_entry_by_source_path(category: String, source_path: String) -> Dictionary:
	for entry in get_entries(category):
		if str(entry.get("source_path", "")) == source_path:
			return entry
	return {}

func _validate_categories(categories: Dictionary) -> bool:
	var seen_ids: Dictionary = {}
	for category in CATEGORIES:
		var category_data = categories.get(category)
		if not category_data is Dictionary:
			push_error("Extras catalog is missing category '%s'." % category)
			return false
		var titles = category_data.get("title")
		if not _has_localized_text(titles):
			push_error("Extras category '%s' must have Spanish and English titles." % category)
			return false
		var entries = category_data.get("entries")
		if not entries is Array:
			push_error("Extras category '%s' must contain an entries Array." % category)
			return false
		for entry in entries:
			if not _validate_entry(category, entry, seen_ids):
				return false
	return true

func _validate_entry(category: String, entry: Variant, seen_ids: Dictionary) -> bool:
	if not entry is Dictionary:
		push_error("Extras catalog entries must be Dictionaries.")
		return false
	var entry_id = str(entry.get("id", ""))
	if entry_id.is_empty() or seen_ids.has(entry_id):
		push_error("Extras catalog entry IDs must be non-empty and unique: '%s'." % entry_id)
		return false
	if str(entry.get("type", "")) != category:
		push_error("Extras entry '%s' has a type that does not match category '%s'." % [entry_id, category])
		return false
	if not _has_localized_text(entry.get("title")) or not _has_localized_text(entry.get("description")):
		push_error("Extras entry '%s' must have Spanish and English title and description." % entry_id)
		return false
	if not entry.get("source_path") is String:
		push_error("Extras entry '%s' must declare source_path as a String." % entry_id)
		return false
	if not _has_localized_text(entry.get("origin")):
		push_error("Extras entry '%s' must have Spanish and English origin text." % entry_id)
		return false
	var unlock_condition = entry.get("unlock_condition")
	if not _valid_unlock_condition(category, entry_id, unlock_condition):
		push_error("Extras entry '%s' has an invalid unlock_condition for category '%s'." % [entry_id, category])
		return false
	var source_path = str(entry.get("source_path", ""))
	if not source_path.is_empty() and not ResourceLoader.exists(source_path):
		push_error("Extras entry '%s' references missing content at '%s'." % [entry_id, source_path])
		return false
	seen_ids[entry_id] = true
	return true

func _valid_unlock_condition(category: String, entry_id: String, value: Variant) -> bool:
	if not value is Dictionary:
		return false
	match str(value.get("event", "")):
		"default":
			return true
		"music_first_played":
			return category == "music" and not str(value.get("zone_id", "")).is_empty()
		"world_item_collected":
			return category in ["lore", "gallery"] and str(value.get("collectible_id", "")) == entry_id
	return false

func _has_localized_text(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	return value.get("es") is String and value.get("en") is String
