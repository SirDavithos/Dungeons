extends AudioStreamPlayer

func _ready() -> void:
	bus = "Music"
	play_music("res://extras/music/th06_01.wav")

func play_music(path: String) -> void:
	if stream != null and stream.resource_path == path:
		return
	stream = load(path)
	if not playing:
		play()
