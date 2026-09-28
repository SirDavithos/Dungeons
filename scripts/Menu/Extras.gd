extends Control

@onready var music_button: Button = %MusicButton
@onready var lore_button: Button = %LoreButton
@onready var gallery_button: Button = %GalleryButton
@onready var open_folder_button: Button = %OpenFolderButton
@onready var back_button: Button = %BackButton
@onready var section_title: Label = %SectionTitle
@onready var status_label: Label = %StatusLabel
@onready var item_list: ItemList = %ItemList
@onready var detail_text: RichTextLabel = %DetailText

var current_category: String = "music"
var content_by_category: Dictionary = {
	"music": {
		"title": {"Español": "Sala de música", "English": "Music Room"},
		"items": [
			{"id": "menu_theme", "title": {"Español": "Tema principal", "English": "Main theme"}, "description": {"Español": "La melodía que acompaña la primera guardia del bastión.", "English": "The melody that accompanies the first watch at the bastion."}},
			{"id": "ruins_theme", "title": {"Español": "Tema de las ruinas", "English": "Ruins theme"}, "description": {"Español": "Se desbloquea al completar la campaña de las Ruinas de Ashford.", "English": "Unlocked after finishing the Ashford Ruins campaign."}},
			{"id": "catacombs_theme", "title": {"Español": "Tema de catacumbas", "English": "Catacombs theme"}, "description": {"Español": "Se desbloquea tras superar el paso bajo la ciudad.", "English": "Unlocked after clearing the undercity route."}},
			{"id": "sanctuary_theme", "title": {"Español": "Tema del santuario", "English": "Sanctuary theme"}, "description": {"Español": "Se desbloquea al completar la campaña final del refugio.", "English": "Unlocked after completing the final sanctuary run."}},
		]
	},
	"lore": {
		"title": {"Español": "Lore", "English": "Lore"},
		"items": [
			{"id": "intro", "title": {"Español": "El bastión", "English": "The bastion"}, "description": {"Español": "Los antiguos muros guardan la última señal de la civilización que resistió hasta el amanecer oscuro.", "English": "The old walls keep the last signal of the civilization that resisted until the dark dawn."}},
			{"id": "ruins_history", "title": {"Español": "Ruinas de Ashford", "English": "Ashford ruins"}, "description": {"Español": "Un campamento en ruinas donde cada piedra conserva un recuerdo de guerra y penitencia.", "English": "A ruin camp where every stone keeps the memory of war and penance."}},
			{"id": "catacombs_history", "title": {"Español": "Catacumbas", "English": "Catacombs"}, "description": {"Español": "Bajo la ciudad, los muertos cantan con la voz de los vivos que no pudieron seguir.", "English": "Beneath the city, the dead sing with the voice of the living who could not continue."}},
			{"id": "sanctuary_history", "title": {"Español": "Santuario", "English": "Sanctuary"}, "description": {"Español": "Un refugio en ruinas, protegido por cantos que parecían saber el futuro.", "English": "A ruined sanctuary protected by chants that seemed to know the future."}},
		]
	},
	"gallery": {
		"title": {"Español": "Galería", "English": "Gallery"},
		"items": [
			{"id": "cover_art", "title": {"Español": "Arte principal", "English": "Key art"}, "description": {"Español": "Portada del juego con el bastión y sus murallas ennegrecidas.", "English": "Game cover art displaying the bastion and its blackened walls."}},
			{"id": "ruins_art", "title": {"Español": "Arte de ruinas", "English": "Ruins art"}, "description": {"Español": "Capturas del paisaje devastado y la antigua fortaleza.", "English": "Scenery art of the devastated landscape and the ancient fortress."}},
			{"id": "catacombs_art", "title": {"Español": "Arte de catacumbas", "English": "Catacombs art"}, "description": {"Español": "Fantasmas, roca y luz tenue bajo la ciudad.", "English": "Ghosts, rock, and dim light beneath the city."}},
			{"id": "sanctuary_art", "title": {"Español": "Arte del santuario", "English": "Sanctuary art"}, "description": {"Español": "Momentos finales con la luz del amanecer y la última esperanza.", "English": "Final moments with dawn light and the last spark of hope."}},
		]
	}
}

func _ready() -> void:
	music_button.pressed.connect(_on_music_pressed)
	lore_button.pressed.connect(_on_lore_pressed)
	gallery_button.pressed.connect(_on_gallery_pressed)
	open_folder_button.pressed.connect(_on_open_folder_pressed)
	back_button.pressed.connect(_on_back_pressed)
	item_list.item_selected.connect(_on_item_selected)
	_select_category("music")

func _language() -> String:
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null and game_state.language in ["Español", "English"]:
		return game_state.language
	return "Español"

func _select_category(category: String) -> void:
	current_category = category
	section_title.text = content_by_category[category]["title"][_language()]
	_refresh_item_list()
	item_list.select(0)
	_on_item_selected(0)

func _refresh_item_list() -> void:
	item_list.clear()
	var game_state = get_node_or_null("/root/GameState")
	var entries = content_by_category[current_category]["items"]
	var unlocked_count = 0
	for entry in entries:
		var id = entry["id"]
		var unlocked = game_state != null and game_state.is_extra_unlocked(current_category, id)
		if unlocked:
			unlocked_count += 1
		var label = entry["title"][_language()]
		if not unlocked:
			if _language() == "Español":
				label += "  [Bloqueado]"
			else:
				label += "  [Locked]"
		item_list.add_item(label)
		item_list.set_item_metadata(item_list.get_item_count() - 1, {"id": id, "unlocked": unlocked})
	if _language() == "Español":
		status_label.text = "%d/%d desbloqueados" % [unlocked_count, entries.size()]
	else:
		status_label.text = "%d/%d unlocked" % [unlocked_count, entries.size()]

func _on_item_selected(index: int) -> void:
	if index < 0 or index >= item_list.get_item_count():
		return
	var meta = item_list.get_item_metadata(index)
	var game_state = get_node_or_null("/root/GameState")
	var id = meta["id"]
	var unlocked = meta["unlocked"]
	var entry = _get_entry_by_id(current_category, id)
	if entry == null:
		return
	var text = entry["description"][_language()]
	if not unlocked:
		if _language() == "Español":
			text += "\n\nAún no está desbloqueado. Completa objetivos específicos del juego para liberarlo."
		else:
			text += "\n\nIt is still locked. Complete specific in-game objectives to unlock it."
	detail_text.clear()
	detail_text.append_text(text)

func _get_entry_by_id(category: String, extra_id: String) -> Dictionary:
	for item in content_by_category[category]["items"]:
		if item["id"] == extra_id:
			return item
	return {}

func _on_music_pressed() -> void:
	_select_category("music")

func _on_lore_pressed() -> void:
	_select_category("lore")

func _on_gallery_pressed() -> void:
	_select_category("gallery")

func _on_open_folder_pressed() -> void:
	var path = ProjectSettings.globalize_path("res://extras")
	OS.shell_open(path)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Menu/MainMenu.tscn")
