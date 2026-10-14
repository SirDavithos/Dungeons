extends AudioStreamPlayer

const ExtrasCatalogScript = preload("res://scripts/Systems/Extras/ExtrasCatalog.gd")

var extras_catalog = ExtrasCatalogScript.new()
var extras_catalog_loaded: bool = false

func _ready() -> void:
	bus = "Music"
	extras_catalog_loaded = extras_catalog.load_catalog()
	play_music("res://extras/music/th06_01.wav")

func play_music(path: String) -> void:
	if stream != null and stream.resource_path == path:
		if not playing:
			play()
	else:
		var music_stream = ResourceLoader.load(path) as AudioStream
		if music_stream == null:
			push_error("Could not load music stream at '%s'." % path)
			return
		stream = music_stream
		play()
	_unlock_extra_for_track(path)

func _unlock_extra_for_track(path: String) -> void:
	if not extras_catalog_loaded:
		return
	var entry = extras_catalog.get_entry_by_source_path("music", path)
	if entry.is_empty():
		return
	if str(entry.get("unlock_condition", {}).get("event", "")) != "music_first_played":
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state == null:
		push_error("Cannot unlock music Extra: GameState autoload is unavailable.")
		return
	game_state.unlock_extra("music", str(entry.get("id", "")))
