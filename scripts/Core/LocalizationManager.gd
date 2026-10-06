extends Node

signal language_changed(locale_code: String)

const SETTINGS_PATH: String = "user://settings.cfg"
const DEFAULT_LOCALE: String = "es"
const LANGUAGE_NAMES: Dictionary = {
	"es": "Español",
	"en": "English",
}

var current_locale: String = DEFAULT_LOCALE

func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		current_locale = str(settings.get_value("preferences", "locale", DEFAULT_LOCALE))
	_apply_locale(current_locale)

func get_language_names() -> Array[String]:
	return ["Español", "English"]

func get_language_name() -> String:
	return str(LANGUAGE_NAMES.get(current_locale, LANGUAGE_NAMES[DEFAULT_LOCALE]))

func set_language_name(language_name: String) -> void:
	for locale_code in LANGUAGE_NAMES:
		if LANGUAGE_NAMES[locale_code] == language_name:
			_apply_locale(str(locale_code), true)
			return
	_apply_locale(DEFAULT_LOCALE, true)

func set_locale(locale_code: String) -> void:
	_apply_locale(locale_code, true)

func _apply_locale(locale_code: String, persist: bool = false) -> void:
	if not LANGUAGE_NAMES.has(locale_code):
		locale_code = DEFAULT_LOCALE
	var locale_changed := current_locale != locale_code
	current_locale = locale_code
	TranslationServer.set_locale(current_locale)
	if persist:
		_save_locale()
	if locale_changed:
		language_changed.emit(current_locale)

func _save_locale() -> void:
	var settings := ConfigFile.new()
	if FileAccess.file_exists(SETTINGS_PATH):
		settings.load(SETTINGS_PATH)
	settings.set_value("preferences", "locale", current_locale)
	settings.save(SETTINGS_PATH)