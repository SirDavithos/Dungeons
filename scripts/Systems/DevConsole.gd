extends CanvasLayer

const CampaignCatalogScript = preload("res://scripts/Campaign/CampaignCatalog.gd")
const ItemCatalogScript = preload("res://scripts/Systems/Items/ItemCatalog.gd")
const EnemyCatalogScript = preload("res://scripts/Gameplay/Enemies/EnemyCatalog.gd")

const MAX_OUTPUT_LINES: int = 300
const MAX_SPAWN_COUNT: int = 20
const MAX_GIVE_COUNT: int = 99
## Los jefes aún no son `EnemyDefinition`: tienen su propia función de spawn.
const BOSS_KINDS: Array = ["boss", "ritual_boss"]
const COMMAND_ORDER: Array = ["help", "clear", "map", "give", "spawn", "killall", "heal", "status", "list", "god", "noclip", "wave", "tp"]
const COMMAND_ALIASES: Dictionary = {
	"load": "map",
	"item": "give",
	"give_item": "give",
	"spawn_enemy": "spawn",
}
const COMMANDS: Dictionary = {
	"help": "help [command] - list commands or show their usage",
	"clear": "clear - clear the console output",
	"map": "map <mission_id|res://scene.tscn> - load a level (host/offline)",
	"give": "give <item_id> [amount] - add items to the local chest",
	"spawn": "spawn <raider|brute|blocker|boss|ritual_boss> [count] - spawn enemies (host/offline)",
	"killall": "killall - defeat all living enemies (host/offline)",
	"heal": "heal - restore the whole party (host/offline)",
	"status": "status - show mission, wave, enemies and network role",
	"list": "list <maps|items|enemies> - list available IDs",
	"god": "god [on|off] - toggle local invulnerability (host/offline)",
	"noclip": "noclip [on|off] - toggle collision and flight: jump up, parry down (host/offline)",
	"wave": "wave [next|retry|status] - wave control (host/offline)",
	"tp": "tp <spawn|boss|exit> - teleport the local player (host/offline)",
}

@onready var root: Control = $Root
@onready var title_label: Label = $Root/Panel/Margin/VBox/Header/Title
@onready var hint_label: Label = $Root/Panel/Margin/VBox/Header/Hint
@onready var output: RichTextLabel = $Root/Panel/Margin/VBox/Output
@onready var input_line: LineEdit = $Root/Panel/Margin/VBox/Input

var _open: bool = false
var _was_paused: bool = false
var _lines: Array[String] = []
var _history: Array[String] = []
var _history_index: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	output.bbcode_enabled = false
	output.scroll_following = true
	_pin_dark_console_theme()
	_apply_language()
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_apply_language)
	if not OS.is_debug_build():
		set_process_input(false)
		return
	_append_line(tr("UI_DEV_CONSOLE_WELCOME"))
	_append_line(tr("UI_DEV_CONSOLE_HINT"))

func is_console_open() -> bool:
	return _open

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			var toggle_key := (
				key_event.keycode == KEY_F1
				or key_event.physical_keycode == KEY_F1
				or key_event.keycode == KEY_QUOTELEFT
				or key_event.physical_keycode == KEY_QUOTELEFT
			)
			if toggle_key:
				_toggle()
				get_viewport().set_input_as_handled()
				return
	if not _open:
		return
	if event is InputEventKey:
		var tab_event := event as InputEventKey
		if tab_event.pressed and not tab_event.echo and (tab_event.keycode == KEY_TAB or tab_event.physical_keycode == KEY_TAB):
			_complete_input()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_step_history(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_step_history(1)
		get_viewport().set_input_as_handled()

func _toggle() -> void:
	if _open:
		_close()
	else:
		_open_console()

func _open_console() -> void:
	_open = true
	root.visible = true
	if not _is_network_session():
		_was_paused = get_tree().paused
		get_tree().paused = true
	input_line.grab_focus()
	input_line.caret_column = input_line.text.length()

func _close(restore_pause: bool = true) -> void:
	_open = false
	root.visible = false
	input_line.release_focus()
	if restore_pause and not _is_network_session():
		get_tree().paused = _was_paused

func _is_network_session() -> bool:
	var room_manager = get_node_or_null("/root/RoomManager")
	return room_manager != null and room_manager.is_session_active()

func _is_host() -> bool:
	if not _is_network_session():
		return true
	var room_manager = get_node_or_null("/root/RoomManager")
	return room_manager != null and bool(room_manager.is_host)

func _on_command_submitted(text: String) -> void:
	var command := text.strip_edges()
	input_line.clear()
	if command.is_empty():
		if _open:
			input_line.grab_focus()
		return
	_history.append(command)
	_history_index = _history.size()
	_append_line("> " + command)
	_execute(command)
	if _open:
		input_line.grab_focus()

func _execute(command: String) -> void:
	var parts := command.split(" ", false)
	if parts.is_empty():
		return
	var command_name := str(parts[0]).to_lower()
	command_name = str(COMMAND_ALIASES.get(command_name, command_name))
	var args := parts.slice(1)
	match command_name:
		"help":
			_command_help(args)
		"clear":
			_clear_output()
		"map":
			_command_map(args)
		"give":
			_command_give(args)
		"spawn":
			_command_spawn(args)
		"killall":
			_command_killall()
		"heal":
			_command_heal()
		"status":
			_command_status()
		"list":
			_command_list(args)
		"god":
			_command_god(args)
		"noclip":
			_command_noclip(args)
		"wave":
			_command_wave(args)
		"tp":
			_command_tp(args)
		_:
			_append_line(tr("UI_DEV_CONSOLE_UNKNOWN_COMMAND") % command_name)

func _command_help(args: PackedStringArray) -> void:
	if not args.is_empty():
		var requested := str(args[0]).to_lower()
		requested = str(COMMAND_ALIASES.get(requested, requested))
		if COMMANDS.has(requested):
			_append_line(str(COMMANDS[requested]))
		else:
			_append_line(tr("UI_DEV_CONSOLE_UNKNOWN_COMMAND") % requested)
		return
	_append_line("Commands:")
	for command_name in COMMAND_ORDER:
		_append_line("  " + str(COMMANDS.get(command_name, command_name)))
	_append_line("Type help <command> for details.")

func _command_map(args: PackedStringArray) -> void:
	if args.is_empty():
		_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["map"]))
		return
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var target := str(args[0])
	var scene_path := ""
	var mission_id := ""
	var mission_name := ""
	if target.begins_with("res://"):
		if not ResourceLoader.exists(target):
			_append_line(tr("UI_DEV_CONSOLE_MAP_NOT_FOUND") % target)
			return
		scene_path = target
		mission_id = target.get_file().get_basename().to_lower()
		mission_name = mission_id.capitalize()
	else:
		var mission = CampaignCatalogScript.get_mission(StringName(target.to_lower()))
		if mission == null:
			_append_line(tr("UI_DEV_CONSOLE_MAP_NOT_FOUND") % target)
			return
		var mission_scene = mission.get("scene")
		if mission_scene == null or not (mission_scene is PackedScene):
			_append_line(tr("UI_DEV_CONSOLE_MAP_FAILED"))
			return
		scene_path = (mission_scene as PackedScene).resource_path
		mission_id = String(mission.get("id"))
		mission_name = CampaignCatalogScript.mission_name(mission)
	var room_manager = get_node_or_null("/root/RoomManager")
	if _is_network_session():
		if room_manager == null or not bool(room_manager.call("start_mission", scene_path, mission_id, mission_name)):
			_append_line(tr("UI_DEV_CONSOLE_MAP_FAILED"))
			return
		_close(false)
		return
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		game_state.selected_mission_id = mission_id
		game_state.selected_mission_name = mission_name
		game_state.current_mode = "solo"
	var packed_scene := ResourceLoader.load(scene_path) as PackedScene
	if packed_scene == null:
		_append_line(tr("UI_DEV_CONSOLE_MAP_FAILED"))
		return
	get_tree().paused = false
	var result := get_tree().change_scene_to_packed(packed_scene)
	if result != OK:
		get_tree().paused = _was_paused
		_append_line(tr("UI_DEV_CONSOLE_MAP_FAILED"))
		return
	_close(false)

func _command_give(args: PackedStringArray) -> void:
	if args.is_empty():
		_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["give"]))
		return
	var item_id := str(args[0]).to_lower()
	var definition := ItemCatalogScript.get_definition(item_id)
	if definition == null:
		_append_line(tr("UI_DEV_CONSOLE_ITEM_NOT_FOUND") % item_id)
		return
	var amount := 1
	if args.size() >= 2:
		if not str(args[1]).is_valid_int():
			_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["give"]))
			return
		amount = clampi(int(args[1]), 1, MAX_GIVE_COUNT)
	var controller = get_node_or_null("/root/InventoryController")
	if controller == null:
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var inventory_system = controller.get_inventory_system()
	var granted := 0
	for _index in range(amount):
		var item := ItemCatalogScript.create_instance(definition.id)
		if item == null or not inventory_system.add_to_chest(item):
			break
		granted += 1
	if granted <= 0:
		_append_line(tr("UI_DEV_CONSOLE_CHEST_FULL") % definition.id)
		return
	controller.notify_inventory_changed()
	_append_line(tr("UI_DEV_CONSOLE_ITEM_GRANTED") % [granted, definition.id])
	if _is_network_session():
		_append_line(tr("UI_DEV_CONSOLE_LOCAL_INVENTORY"))

func _command_spawn(args: PackedStringArray) -> void:
	if args.is_empty():
		_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["spawn"]))
		return
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var kind := str(args[0]).to_lower()
	if kind == "enemy":
		kind = "goblin_melee"
	if not (kind in BOSS_KINDS) and not EnemyCatalogScript.has_definition(kind):
		_append_line(tr("UI_DEV_CONSOLE_ENEMY_NOT_FOUND") % kind)
		return
	var count := 1
	if args.size() >= 2:
		if not str(args[1]).is_valid_int():
			_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["spawn"]))
			return
		count = clampi(int(args[1]), 1, MAX_SPAWN_COUNT)
	var game := _get_game()
	if game == null or not game.has_method("debug_spawn_enemy"):
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var spawned := int(game.call("debug_spawn_enemy", kind, count))
	if spawned <= 0:
		_append_line(tr("UI_DEV_CONSOLE_SPAWN_FAILED"))
		return
	_append_line(tr("UI_DEV_CONSOLE_SPAWNED") % [spawned, kind])

func _command_killall() -> void:
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	if game == null or not game.has_method("debug_kill_all_enemies"):
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var killed := int(game.call("debug_kill_all_enemies"))
	_append_line(tr("UI_DEV_CONSOLE_KILLED") % killed)

func _command_heal() -> void:
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	if game == null or not game.has_method("debug_heal_party"):
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var healed := int(game.call("debug_heal_party"))
	_append_line(tr("UI_DEV_CONSOLE_HEALED") % healed)

func _command_status() -> void:
	var room_manager = get_node_or_null("/root/RoomManager")
	var role := "solo"
	var players := 1
	if room_manager != null and room_manager.is_session_active():
		role = "host" if bool(room_manager.is_host) else "client"
		var room_players = room_manager.get("room_players")
		if room_players is Array:
			players = room_players.size()
	var game := _get_game()
	if game == null:
		_append_line(tr("UI_DEV_CONSOLE_STATUS_NO_GAME") % [role, players])
		return
	var mission := str(game.get("current_mission_id"))
	var wave := int(game.get("current_wave"))
	var wave_total := int(game.get("wave_total"))
	var alive := 0
	var enemies = game.get("enemies")
	if enemies is Array:
		for enemy in enemies:
			if enemy != null and is_instance_valid(enemy) and bool(enemy.get_meta("alive", false)):
				alive += 1
	_append_line(tr("UI_DEV_CONSOLE_STATUS") % [mission, wave, wave_total, alive, role, players])
	if game.has_method("debug_awareness_summary"):
		var awareness := str(game.call("debug_awareness_summary"))
		if not awareness.is_empty():
			_append_line(awareness)

func _command_list(args: PackedStringArray) -> void:
	if args.is_empty():
		_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["list"]))
		return
	match str(args[0]).to_lower():
		"maps":
			var missions = CampaignCatalogScript.get_missions()
			if missions.is_empty():
				_append_line("No missions found.")
				return
			for mission in missions:
				var mission_scene = mission.get("scene")
				var scene_path := ""
				if mission_scene != null and mission_scene is PackedScene:
					scene_path = (mission_scene as PackedScene).resource_path
				_append_line("%s - %s (%s)" % [
					str(mission.get("id")),
					CampaignCatalogScript.mission_name(mission),
					scene_path,
				])
		"items":
			_append_line(_join_strings(ItemCatalogScript.get_item_ids()))
		"enemies":
			var ids: Array = EnemyCatalogScript.get_enemy_ids()
			ids.append_array(BOSS_KINDS)
			_append_line(_join_strings(ids))
		_:
			_append_line(tr("UI_DEV_CONSOLE_LIST_UNKNOWN") % str(args[0]))

func _command_god(args: PackedStringArray) -> void:
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	var player: CharacterBody3D = game.get("player") as CharacterBody3D if game != null else null
	if player == null:
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var state := _parse_on_off(args, bool(player.get_meta("god_mode", false)), "god")
	if state >= 0:
		player.set_meta("god_mode", state == 1)
		_append_line(tr("UI_DEV_CONSOLE_GOD_ON") if state == 1 else tr("UI_DEV_CONSOLE_GOD_OFF"))

func _command_noclip(args: PackedStringArray) -> void:
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	var player: CharacterBody3D = game.get("player") as CharacterBody3D if game != null else null
	if player == null:
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var state := _parse_on_off(args, bool(player.get_meta("noclip", false)), "noclip")
	if state >= 0:
		player.set_meta("noclip", state == 1)
		var collider := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if collider != null:
			collider.set_deferred("disabled", state == 1)
		player.velocity = Vector3.ZERO
		_append_line(tr("UI_DEV_CONSOLE_NOCLIP_ON") if state == 1 else tr("UI_DEV_CONSOLE_NOCLIP_OFF"))

func _command_wave(args: PackedStringArray) -> void:
	var sub := str(args[0]).to_lower() if not args.is_empty() else "status"
	if sub == "status":
		_command_status()
		return
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	if game == null:
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	match sub:
		"next":
			var killed := int(game.call("debug_kill_all_enemies"))
			game.call("_check_mission_end")
			_append_line(tr("UI_DEV_CONSOLE_WAVE_NEXT") % killed)
		"retry":
			_append_line(tr("UI_DEV_CONSOLE_WAVE_RETRY"))
			game.call("_on_retry_pressed")
		_:
			_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["wave"]))

func _command_tp(args: PackedStringArray) -> void:
	if args.is_empty():
		_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS["tp"]))
		return
	if not _is_host():
		_append_line(tr("UI_DEV_CONSOLE_HOST_ONLY"))
		return
	var game := _get_game()
	var player: CharacterBody3D = game.get("player") as CharacterBody3D if game != null else null
	if player == null:
		_append_line(tr("UI_DEV_CONSOLE_NO_GAME"))
		return
	var key := str(args[0]).to_lower()
	var destination: Vector3
	match key:
		"spawn":
			var marker := game.get_node_or_null("PlayerSpawn") as Node3D
			if marker == null:
				_append_line(tr("UI_DEV_CONSOLE_TP_UNAVAILABLE") % key)
				return
			destination = marker.global_position
		"boss":
			var boss := game.get("boss_enemy") as CharacterBody3D
			if boss == null or not is_instance_valid(boss):
				_append_line(tr("UI_DEV_CONSOLE_TP_UNAVAILABLE") % key)
				return
			destination = boss.global_position + Vector3(0, 1, 0)
		"exit":
			var exit_node := game.get_node_or_null("MissionExit") as Node3D
			if exit_node == null:
				exit_node = game.get_node_or_null("GoalMarker") as Node3D
			if exit_node == null:
				_append_line(tr("UI_DEV_CONSOLE_TP_UNAVAILABLE") % key)
				return
			destination = exit_node.global_position + Vector3(0, 1, 0)
		_:
			_append_line(tr("UI_DEV_CONSOLE_TP_UNKNOWN") % key)
			return
	player.global_position = destination
	player.velocity = Vector3.ZERO
	_append_line(tr("UI_DEV_CONSOLE_TP_DONE") % key)

## 1 = on, 0 = off, -1 = sin argumento (toggle), -2 = argumento inválido (ya avisado).
func _parse_on_off(args: PackedStringArray, current: bool, command_key: String) -> int:
	if args.is_empty():
		return 0 if current else 1
	match str(args[0]).to_lower():
		"on", "true", "1":
			return 1
		"off", "false", "0":
			return 0
	_append_line(tr("UI_DEV_CONSOLE_USAGE") % str(COMMANDS[command_key]))
	return -2

func _complete_input() -> void:
	var text := input_line.text
	var parts := text.split(" ", true)
	if parts.is_empty():
		return
	var word_index := parts.size() - 1
	var partial := str(parts[word_index]).to_lower()
	var candidates := _completion_candidates(parts, word_index)
	var matches: Array[String] = []
	for candidate in candidates:
		if candidate.begins_with(partial):
			matches.append(candidate)
	if matches.is_empty():
		return
	if matches.size() == 1:
		parts[word_index] = matches[0] + (" " if word_index == 0 else "")
	else:
		var prefix := matches[0]
		for candidate in matches:
			while not candidate.begins_with(prefix):
				prefix = prefix.left(prefix.length() - 1)
		if prefix.length() > partial.length():
			parts[word_index] = prefix
		else:
			_append_line(_join_strings(matches))
			input_line.text = text
			input_line.caret_column = input_line.text.length()
			return
	input_line.text = " ".join(parts)
	input_line.caret_column = input_line.text.length()

func _completion_candidates(parts: PackedStringArray, word_index: int) -> Array[String]:
	var result: Array[String] = []
	if word_index == 0:
		for command_name in COMMAND_ORDER:
			result.append(str(command_name))
		for alias in COMMAND_ALIASES.keys():
			result.append(str(alias))
		return result
	var command_name := str(COMMAND_ALIASES.get(str(parts[0]).to_lower(), str(parts[0]).to_lower()))
	match command_name:
		"map":
			for mission in CampaignCatalogScript.get_missions():
				result.append(str(mission.get("id")))
		"give":
			for item_id in ItemCatalogScript.get_item_ids():
				result.append(str(item_id))
		"spawn":
			for enemy_id in EnemyCatalogScript.get_enemy_ids():
				result.append(str(enemy_id))
			for boss_kind in BOSS_KINDS:
				result.append(str(boss_kind))
		"list":
			result.append_array(["maps", "items", "enemies"])
		"god", "noclip":
			result.append_array(["on", "off"])
		"wave":
			result.append_array(["next", "retry", "status"])
		"tp":
			result.append_array(["spawn", "boss", "exit"])
		"help":
			for key in COMMAND_ORDER:
				result.append(str(key))
	return result

func _get_game() -> Node:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("debug_spawn_enemy"):
		return scene
	return null

func _join_strings(items: Array) -> String:
	var result := ""
	for item in items:
		if not result.is_empty():
			result += ", "
		result += str(item)
	return result

func _step_history(direction: int) -> void:
	if _history.is_empty():
		return
	_history_index = clampi(_history_index + direction, 0, _history.size())
	if _history_index >= _history.size():
		input_line.text = ""
	else:
		input_line.text = _history[_history_index]
	input_line.caret_column = input_line.text.length()

func _append_line(text: String) -> void:
	_lines.append(text)
	while _lines.size() > MAX_OUTPUT_LINES:
		_lines.pop_front()
	var combined := ""
	for index in range(_lines.size()):
		if index > 0:
			combined += "\n"
		combined += _lines[index]
	output.text = combined
	output.scroll_to_line(maxi(0, output.get_line_count() - 1))

func _clear_output() -> void:
	_lines.clear()
	output.text = ""

func _apply_language(_locale_code: String = "") -> void:
	title_label.text = tr("UI_DEV_CONSOLE_TITLE")
	hint_label.text = tr("UI_DEV_CONSOLE_HINT")
	input_line.placeholder_text = tr("UI_DEV_CONSOLE_PLACEHOLDER")

# La consola conserva la paleta oscura anterior: el tema claro es solo para menús.
func _pin_dark_console_theme() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.06, 0.05, 0.96)
	panel_style.border_color = Color(0.35, 0.27, 0.18, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	($Root/Panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)
	var cream := Color(0.9, 0.84, 0.72)
	title_label.add_theme_color_override("font_color", cream)
	output.add_theme_color_override("default_color", cream)
	input_line.add_theme_color_override("font_color", cream)
	input_line.add_theme_color_override("font_placeholder_color", Color(0.55, 0.5, 0.42))
	input_line.add_theme_color_override("font_selected_color", Color(1.0, 0.94, 0.78))
	input_line.add_theme_color_override("selection_color", Color(0.4, 0.3, 0.15, 0.7))
	input_line.add_theme_color_override("caret_color", Color(0.82, 0.62, 0.28))
	var input_style := StyleBoxFlat.new()
	input_style.bg_color = Color(0.06, 0.05, 0.04)
	input_style.border_color = Color(0.3, 0.23, 0.15)
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(3)
	input_style.content_margin_left = 8.0
	input_style.content_margin_right = 8.0
	input_style.content_margin_top = 6.0
	input_style.content_margin_bottom = 6.0
	var input_focus_style := StyleBoxFlat.new()
	input_focus_style.bg_color = Color(0.09, 0.07, 0.05)
	input_focus_style.border_color = Color(0.82, 0.62, 0.28)
	input_focus_style.set_border_width_all(2)
	input_focus_style.set_corner_radius_all(3)
	input_focus_style.content_margin_left = 8.0
	input_focus_style.content_margin_right = 8.0
	input_focus_style.content_margin_top = 6.0
	input_focus_style.content_margin_bottom = 6.0
	input_line.add_theme_stylebox_override("normal", input_style)
	input_line.add_theme_stylebox_override("read_only", input_style)
	input_line.add_theme_stylebox_override("focus", input_focus_style)
