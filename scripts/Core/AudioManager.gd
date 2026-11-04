extends AudioStreamPlayer

const ExtrasCatalogScript = preload("res://scripts/Systems/Extras/ExtrasCatalog.gd")
const REQUIRED_BUSES: Array[String] = ["Master", "Music", "SFX", "Microphone"]

var extras_catalog = ExtrasCatalogScript.new()
var extras_catalog_loaded: bool = false

func _ready() -> void:
	ensure_buses()
	apply_saved_volumes()
	bus = "Music"
	extras_catalog_loaded = extras_catalog.load_catalog()
	play_music("res://extras/music/th06_01.wav")

## Crea las bocas de audio que faltan. El layout del proyecto solo trae Master,
## así que hay que hacerlo antes de asignar el bus de música o de aplicar ajustes.
func ensure_buses() -> void:
	for bus_name in REQUIRED_BUSES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var bus_index := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bus_index, bus_name)
		match bus_name:
			"Music":
				AudioServer.set_bus_volume_db(bus_index, -3.0)
			"Microphone":
				AudioServer.set_bus_volume_db(bus_index, -6.0)
			_:
				AudioServer.set_bus_volume_db(bus_index, 0.0)

## Aplica los valores guardados en GameState a las bocas del motor de audio.
func apply_saved_volumes() -> void:
	var game_state = get_node_or_null("/root/GameState")
	var master := 80.0
	var music := 70.0
	var sfx := 85.0
	var microphone := 70.0
	var microphone_enabled := true
	if game_state != null:
		master = game_state.master_volume
		music = game_state.music_volume
		sfx = game_state.sfx_volume
		microphone = game_state.microphone_volume
		microphone_enabled = game_state.microphone_enabled
	set_bus_volume_percent("Master", master)
	set_bus_volume_percent("Music", music)
	set_bus_volume_percent("SFX", sfx)
	set_bus_volume_percent("Microphone", microphone)
	set_microphone_enabled(microphone_enabled)

func set_bus_volume_percent(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return
	var normalized := clampf(value / 100.0, 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(normalized))
	AudioServer.set_bus_mute(bus_index, normalized <= 0.0)

func set_microphone_enabled(enabled: bool) -> void:
	var bus_index := AudioServer.get_bus_index("Microphone")
	if bus_index == -1:
		return
	AudioServer.set_bus_mute(bus_index, not enabled)
	if not enabled:
		AudioServer.set_bus_volume_db(bus_index, -80.0)

func _exit_tree() -> void:
	# Libera la reproducción y el stream de música para no dejarlos vivos al
	# cerrar la aplicación.
	stop()
	stream = null

func play_music(path: String) -> void:
	# Sin servidor de audio real (headless) no se reproduce música: el mezclador
	# no llega a liberar la reproducción al cerrar.
	if DisplayServer.get_name() == "headless":
		return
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
