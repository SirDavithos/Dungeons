class_name GameplayHUD
extends CanvasLayer

const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")
const PartyHudRowScene = preload("res://scenes/Gameplay/HUD/PartyHudRow.tscn")

var game: Node
var mission_kill_target: float = 10.0
@onready var player_health_bar: ProgressBar = %PlayerHealthBar
@onready var enemy_health_bar: ProgressBar = %EnemyHealthBar
@onready var player_label: Label = %PlayerLabel
@onready var enemy_label: Label = %EnemyLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var result_panel: PanelContainer = %ResultPanel
@onready var result_label: Label = %ResultLabel
@onready var next_mission_button: Button = %NextMissionButton
@onready var return_button: Button = %ReturnButton
@onready var result_retry_button: Button = %RetryButton
@onready var player_health_value_label: Label = %PlayerHealthValue
@onready var enemy_health_value_label: Label = %EnemyHealthValue
@onready var party_panel: VBoxContainer = %PartyPanel
var party_hud_members: Array = []
@onready var quick_inventory_panel: HBoxContainer = %QuickPanel
var quick_inventory_slots: Array[Button] = []
var ability_slots: Array[Button] = []
@onready var quick_inventory_message: Label = %QuickMessage
@onready var pause_overlay: ColorRect = %PauseOverlay
@onready var pause_title_label: Label = %PauseTitleLabel
@onready var pause_resume_button: Button = %PauseResumeButton
@onready var pause_retry_button: Button = %PauseRetryButton
@onready var pause_lobby_button: Button = %PauseLobbyButton
var current_result_key: String = ""
var pause_menu_open: bool = false
@onready var action_progress_panel: PanelContainer = %ActionProgress
@onready var action_progress_label: Label = %ActionProgressLabel
@onready var action_progress_bar: ProgressBar = %ActionProgressBar
var action_progress_key: String = ""
var action_progress_args: Array = []

func setup(game_owner: Node, kill_target: float) -> void:
	game = game_owner
	mission_kill_target = kill_target
	game.add_child(self)
	pause_resume_button.pressed.connect(func(): _set_paused(false))
	pause_retry_button.pressed.connect(_retry_from_pause)
	pause_lobby_button.pressed.connect(_return_to_lobby_from_pause)
	next_mission_button.pressed.connect(func(): game.call("_on_next_mission_pressed"))
	return_button.pressed.connect(func(): game.call("_on_return_to_lobby"))
	result_retry_button.pressed.connect(func(): game.call("_on_retry_pressed"))
	quick_inventory_slots.assign([%QuickSlot1, %QuickSlot2, %QuickSlot3, %QuickSlot4])
	for index in range(quick_inventory_slots.size()):
		quick_inventory_slots[index].pressed.connect(func(): game.call("_use_quick_inventory_item", index))
	ability_slots.assign([%AbilitySlot1, %AbilitySlot2, %AbilitySlot3, %AbilitySlot4])
	for index in range(ability_slots.size()):
		ability_slots[index].pressed.connect(_on_ability_slot_pressed.bind(index))
	_apply_dark_hud_theme()
	game.set("objective_label", objective_label)
	game.set("status_label", status_label)
	game.set("quick_inventory_message", quick_inventory_message)
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller != null:
		game.set("quick_inventory_items", controller.get_inventory_system().get_quick_consumables())
	var localization_manager = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_signal("language_changed"):
		localization_manager.language_changed.connect(_on_language_changed)
	_apply_language_labels()
	refresh()

func _on_language_changed(_locale_code: String) -> void:
	_apply_language_labels()
	refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if game != null and bool(game.get("inventory_open")):
		return
	if result_panel != null and result_panel.visible:
		return
	_set_paused(not pause_menu_open)
	get_viewport().set_input_as_handled()

func _set_paused(paused: bool) -> void:
	pause_menu_open = paused
	pause_overlay.visible = paused
	if _is_network_game():
		# En red el mundo no se detiene: solo se bloquea la entrada local.
		if game != null:
			game.set("pause_menu_open", paused)
	else:
		get_tree().paused = paused
	if paused:
		pause_resume_button.grab_focus()
	else:
		get_viewport().gui_release_focus()

func _is_network_game() -> bool:
	return game != null and game.has_method("_is_network_game") and bool(game.call("_is_network_game"))

func _apply_language_labels() -> void:
	if pause_title_label == null:
		return
	pause_title_label.text = tr("UI_GAME_PAUSED")
	pause_resume_button.text = tr("UI_CONTINUE")
	pause_retry_button.text = tr("UI_RETRY_MISSION")
	pause_lobby_button.text = tr("UI_RETURN_TO_LOBBY")
	next_mission_button.text = tr("UI_NEXT_LEVEL")
	return_button.text = tr("UI_RETURN_TO_LOBBY")
	result_retry_button.text = tr("UI_RETRY_MISSION")
	if player_label != null:
		player_label.text = tr("UI_PLAYER")
	if enemy_label != null:
		enemy_label.text = tr("UI_WAVE")
	if action_progress_label != null and action_progress_key != "":
		action_progress_label.text = _format_action_progress_text()
	if current_result_key != "":
		result_label.text = tr(current_result_key)

func _retry_from_pause() -> void:
	_set_paused(false)
	game.call("_on_retry_pressed")

func _return_to_lobby_from_pause() -> void:
	_set_paused(false)
	game.call("_on_return_to_lobby")

func set_action_progress(action_key: String, progress: float, format_args: Array = []) -> void:
	action_progress_key = action_key
	action_progress_args = format_args
	action_progress_label.text = _format_action_progress_text()
	action_progress_bar.value = clampf(progress, 0.0, 1.0) * 100.0
	action_progress_panel.visible = true

func _format_action_progress_text() -> String:
	var text = tr(action_progress_key) if action_progress_key.begins_with("UI_") else action_progress_key
	if not action_progress_args.is_empty():
		text %= action_progress_args
	return text

func clear_action_progress() -> void:
	if action_progress_panel != null:
		action_progress_panel.visible = false
	action_progress_key = ""
	action_progress_args.clear()

func _rebuild_party_hud() -> void:
	if party_panel == null:
		return
	for child in party_panel.get_children():
		party_panel.remove_child(child)
		child.queue_free()
	party_hud_members.clear()
	var player = game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		_add_party_member_hud(party_panel, true, tr("UI_PLAYER"), player)
		party_hud_members.append(player)
	for ally in game.get("allied_bots") as Array:
		if ally == null or not is_instance_valid(ally):
			continue
		_add_party_member_hud(party_panel, false, _ally_display_name(ally), ally)
		party_hud_members.append(ally)

func _party_hud_members_changed() -> bool:
	var expected: Array = []
	var player = game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		expected.append(player)
	for ally in game.get("allied_bots") as Array:
		if ally != null and is_instance_valid(ally):
			expected.append(ally)
	if expected.size() != party_hud_members.size():
		return true
	for index in range(expected.size()):
		if expected[index] != party_hud_members[index]:
			return true
	return false

func _ally_display_name(ally: CharacterBody3D) -> String:
	var display_name := str(ally.get_meta("display_name", "")).strip_edges()
	if display_name.is_empty():
		display_name = str(ally.get_meta("player_name", ally.name)).strip_edges()
	if display_name.is_empty():
		display_name = str(ally.name)
	return display_name

# Estado del miembro junto al nombre: el cliente lo recibe del anfitrión y sin
# esto no habría forma de ver que un compañero está derribado o muerto.
func _party_state_suffix(character: CharacterBody3D) -> String:
	if bool(character.get_meta("dead", false)):
		return " " + tr("UI_PARTY_STATE_DEAD")
	if bool(character.get_meta("downed", false)):
		var suffix := " " + tr("UI_PARTY_STATE_DOWNED")
		if bool(character.get_meta("critical", false)):
			suffix += " " + tr("UI_PARTY_STATE_CRITICAL")
		return suffix
	return ""

func _add_party_member_hud(parent: VBoxContainer, is_player: bool, display_name: String, character: CharacterBody3D) -> void:
	var member_box := PartyHudRowScene.instantiate()
	member_box.name = "PlayerFrame" if is_player else "AllyFrame_%s" % display_name
	var face := member_box.get_node("Header/Face") as Label
	face.text = "◆" if is_player else "◇"
	face.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
	var name_label := member_box.get_node("Header/NameLabel") as Label
	name_label.text = display_name
	name_label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
	var item_label := member_box.get_node("Header/ItemLabel") as Label
	item_label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
	var health_bar := member_box.get_node("HealthBar") as ProgressBar
	var resource_bar := member_box.get_node("ResourceBar") as ProgressBar
	if not is_player:
		face.add_theme_font_size_override("font_size", 16)
		health_bar.custom_minimum_size = Vector2(0.0, 10.0)
		resource_bar.custom_minimum_size = Vector2(0.0, 7.0)
	parent.add_child(member_box)
	character.set_meta("party_health_bar", health_bar)
	character.set_meta("party_resource_bar", resource_bar)
	character.set_meta("party_name_label", name_label)
	character.set_meta("party_item_label", item_label)
	var resource_kind := str(game.get("player_resource_kind")) if is_player else str(character.get_meta("resource_kind", "energy"))
	character.set_meta("party_resource_kind", "mana" if resource_kind == "mana" else "energy")
	_update_party_member_hud(character)

func _get_party_item_summary(character: CharacterBody3D, is_player: bool) -> String:
	if is_player:
		var active_weapon := game.call("_get_active_weapon") as ItemInstance
		var weapon_name := _localized_item_name(active_weapon) if active_weapon != null else tr("UI_NO_WEAPON")
		return tr("UI_PARTY_PLAYER_ITEM_SUMMARY") % weapon_name
	var bot_slot = int(character.get_meta("bot_slot", -1))
	return tr("UI_PARTY_ALLY_EQUIPMENT_SUMMARY") if bot_slot >= 0 else tr("UI_PARTY_ALLY_WEAPON_SUMMARY")

func refresh() -> void:
	_update_party_hud()
	_update_quick_inventory_hud()
	_update_ability_hud()
	if player_health_bar != null:
		player_health_bar.max_value = float(game.get("player_max_health"))
		player_health_bar.value = float(game.get("player_health"))
	if player_health_value_label != null:
		player_health_value_label.text = "%d / %d" % [int(game.get("player_health")), int(game.get("player_max_health"))]
	var enemy_health_bar_value = enemy_health_bar
	var enemy_health_value_text = enemy_health_value_label
	var current_mission_id = str(game.get("current_mission_id"))
	var boss_enemy = game.get("boss_enemy") as CharacterBody3D
	if enemy_health_bar_value != null:
		if (current_mission_id == "gharok" or current_mission_id == "temple") and boss_enemy != null and is_instance_valid(boss_enemy):
			var boss_max = max(1.0, float(boss_enemy.get_meta("max_health", boss_enemy.get_meta("health", 300.0))))
			var boss_current = float(boss_enemy.get_meta("health", boss_max))
			enemy_health_bar_value.max_value = boss_max
			enemy_health_bar_value.value = boss_current
		else:
			enemy_health_bar_value.max_value = float(max(1, int(game.get("wave_total"))))
			enemy_health_bar_value.value = float(game.get("wave_kills"))
	if enemy_health_value_text != null:
		if (current_mission_id == "gharok" or current_mission_id == "temple") and boss_enemy != null and is_instance_valid(boss_enemy):
			enemy_health_value_text.text = "%d / %d" % [int(float(boss_enemy.get_meta("health", boss_enemy.get_meta("max_health", 300.0)))), int(float(boss_enemy.get_meta("max_health", 300.0)))]
		else:
			enemy_health_value_text.text = "%d / %d" % [int(game.get("wave_kills")), int(game.get("wave_total"))]
	if objective_label != null:
		if current_mission_id == "gharok" or current_mission_id == "temple":
			if bool(game.get("goal_reached")) and boss_enemy != null and is_instance_valid(boss_enemy):
				objective_label.text = tr("UI_OBJECTIVE_SUMMON_HP") % [int(boss_enemy.get_meta("health", 300.0)), int(boss_enemy.get_meta("max_health", 300.0))]
			else:
				objective_label.text = tr("UI_OBJECTIVE_CLIMB_PYRAMID")
		else:
			var total_waves = int(game.call("_get_total_waves_for_mission"))
			objective_label.text = tr("UI_WAVE_ENEMIES") % [int(game.get("current_wave")), total_waves, int(game.get("wave_kills")), int(game.get("wave_total"))]
	_update_status_label()

func _update_status_label() -> void:
	if status_label == null:
		return
	if bool(game.get("victory")):
		status_label.text = tr("UI_MISSION_COMPLETED")
	elif bool(game.get("defeat")):
		status_label.text = tr("UI_DEFEAT")
	elif str(game.get("current_mission_id")) in ["gharok", "temple"]:
		if not bool(game.get("goal_reached")):
			status_label.text = tr("UI_OBJECTIVE_REACH_RITUAL")
		elif game.get("boss_enemy") != null and is_instance_valid(game.get("boss_enemy")):
			status_label.text = tr("UI_OBJECTIVE_DEFEAT_FINAL_BOSS")
		else:
			status_label.text = tr("UI_OBJECTIVE_SURVIVE_WAVES")
	elif int(game.get("saferoom_waiting")) > 0:
		status_label.text = tr("UI_SAFEROOM_WAITING_ALLIES") % int(game.get("saferoom_waiting"))
		if bool(game.get("saferoom_downed_outside")):
			status_label.text += "\n" + tr("UI_SAFEROOM_ALLY_DOWNED_OUTSIDE")
	elif bool(game.get("wave_transition_active")):
		status_label.text = tr("UI_PREPARING_NEXT_WAVE")
	elif bool(game.get("player_blocking")):
		status_label.text = tr("UI_DEFENSE_ACTIVE")
	elif float(game.get("player_parry_timer")) > 0.0:
		status_label.text = tr("UI_PARRY_ACTIVE")
	else:
		status_label.text = tr("UI_WAVE_ENEMIES_COUNT") % [int(game.get("current_wave")), int(game.get("wave_total"))]
	var player_actor = game.get("player")
	if not bool(game.get("victory")) and not bool(game.get("defeat")) \
			and player_actor != null and is_instance_valid(player_actor) \
			and player_actor.has_meta("on_fire") and bool(player_actor.get_meta("on_fire", false)):
		status_label.text += "\n" + tr("UI_ON_FIRE")

func update_quick_inventory() -> void:
	_update_quick_inventory_hud()

func _on_ability_slot_pressed(slot_index: int) -> void:
	var executor = game.get("ability_executor")
	if executor != null:
		executor.call("try_cast_local", slot_index)

## Barra de habilidades R/F/V/T: nombre asignado y cooldown restante; en gris
## mientras enfría, como los slots del inventario rápido sin carga.
func _update_ability_hud() -> void:
	var assigned: Array = game.get("assigned_abilities")
	var executor = game.get("ability_executor")
	var player = game.get("player")
	for index in range(ability_slots.size()):
		var slot := ability_slots[index]
		var ability_id := str(assigned[index]) if index < assigned.size() else ""
		var definition := AbilityCatalog.get_definition(ability_id) if not ability_id.is_empty() else null
		if definition == null:
			slot.text = "%s\n%s\n" % [AbilityExecutor.SLOT_KEYS[index], tr("UI_ABILITY_SLOT_EMPTY")]
			slot.modulate = Color(0.6, 0.6, 0.6)
			continue
		var left := 0.0
		var shield_on := false
		if executor != null and player != null and is_instance_valid(player):
			left = float(executor.call("cooldown_remaining", player, ability_id))
			shield_on = definition.effect_kind == "mage_shield" and bool(executor.call("is_shield_active", player))
		var cooldown_text := tr("UI_ABILITY_ACTIVE") if shield_on else ("%.1f s" % left if left > 0.0 else "")
		slot.text = "%s\n%s\n%s" % [AbilityExecutor.SLOT_KEYS[index], definition.get_display_name(), cooldown_text]
		slot.modulate = Color(0.55, 0.55, 0.55) if left > 0.0 and not shield_on else Color.WHITE

func _update_quick_inventory_hud() -> void:
	var current_category = int(game.get("quick_inventory_category"))
	var quick_consumable_index = int(game.get("quick_consumable_index"))
	var category_keys: Array[String] = [
		"UI_QUICK_CATEGORY_WEAPON_1",
		"UI_QUICK_CATEGORY_WEAPON_2",
		"UI_QUICK_CATEGORY_HEALING",
		"UI_QUICK_CATEGORY_POTIONS_SCROLLS",
	]
	for index in range(quick_inventory_slots.size()):
		var slot = quick_inventory_slots[index]
		var category_items = game.call("_get_quick_category_items", index)
		var category_name = tr(category_keys[index])
		slot.modulate = Color(1.0, 0.85, 0.35) if index == current_category else Color.WHITE
		if category_items.is_empty():
			slot.text = "%d\n%s\n%s" % [index + 1, category_name, tr("UI_SLOT_EMPTY")]
			continue
		var selected_item_index = 0
		if index == 3:
			selected_item_index = mini(quick_consumable_index, category_items.size() - 1)
		var item: ItemInstance = category_items[selected_item_index]
		var selection_text = ""
		if index == 3:
			selection_text = "%d/%d" % [selected_item_index + 1, category_items.size()]
		elif index == 2 and category_items.size() > 1:
			selection_text = "x%d" % category_items.size()
		var resource_text = ""
		if item.get_attack_mode() == "bow":
			resource_text = tr("UI_QUICK_AMMO") % [item.ammo, item.get_max_ammo()]
		elif item.get_attack_mode() == "arcane_focus":
			resource_text = tr("UI_QUICK_MANA") % float(game.get("player_mana"))
		slot.text = "%d\n%s\n%s %s\n%s" % [
			index + 1,
			category_name,
			_localized_item_name(item),
			selection_text,
			resource_text,
		]

func _localized_item_name(item: ItemInstance) -> String:
	return item.get_display_name()

func show_result(result: String) -> void:
	clear_action_progress()
	result_panel.visible = true
	quick_inventory_panel.visible = false
	quick_inventory_message.visible = false
	current_result_key = ""
	if result == "Misión completada":
		current_result_key = "UI_MISSION_COMPLETED"
	elif result == "Derrota":
		current_result_key = "UI_DEFEAT"
	result_label.text = tr(current_result_key) if current_result_key != "" else result
	result_label.modulate = Color(1.0, 0.85, 0.25, 1.0) if current_result_key == "UI_MISSION_COMPLETED" else Color(1.0, 0.35, 0.35, 1.0)
	var game_state = game.get_node_or_null("/root/GameState")
	next_mission_button.visible = bool(game.get("victory")) and CampaignRouterSystem.has_next_mission(game_state)
	return_button.visible = true
	result_retry_button.visible = true

func _update_party_hud() -> void:
	# El roster puede crecer después de crear el HUD (réplicas de bots del
	# anfitrión, jugadores que entran): hay que rehacer las filas.
	if _party_hud_members_changed():
		_rebuild_party_hud()
	var player = game.get("player") as CharacterBody3D
	if player != null and is_instance_valid(player):
		_update_party_member_hud(player)
	for ally in game.get("allied_bots") as Array:
		if ally != null and is_instance_valid(ally):
			_update_party_member_hud(ally)

func _update_party_member_hud(character: CharacterBody3D) -> void:
	var health_bar = character.get_meta("party_health_bar", false) as ProgressBar
	var resource_bar = character.get_meta("party_resource_bar", false) as ProgressBar
	if health_bar == null or resource_bar == null:
		return
	var is_player = character == game.get("player")
	var name_label = character.get_meta("party_name_label", false) as Label
	if name_label != null:
		var base_name := tr("UI_PLAYER") if is_player else _ally_display_name(character)
		name_label.text = base_name + _party_state_suffix(character)
	var item_label = character.get_meta("party_item_label", false) as Label
	if item_label != null:
		item_label.text = _get_party_item_summary(character, is_player)
	var maximum_health = float(game.get("player_max_health")) if is_player else float(character.get_meta("max_health", 100.0))
	var current_health = float(game.get("player_health")) if is_player else float(character.get_meta("health", maximum_health))
	health_bar.max_value = maximum_health
	health_bar.value = clamp(current_health, 0.0, maximum_health)
	_style_party_bar(health_bar, _health_bar_color(current_health / max(1.0, maximum_health)))
	var resource_kind := "mana" if is_player and str(game.get("player_resource_kind")) == "mana" else "energy"
	if not is_player:
		resource_kind = "mana" if str(character.get_meta("resource_kind", "energy")) == "mana" else "energy"
	var resource_maximum := 100.0
	var resource_current := 100.0
	if is_player:
		resource_maximum = float(game.get("player_max_mana" if resource_kind == "mana" else "player_max_energy"))
		resource_current = float(game.get("player_mana" if resource_kind == "mana" else "player_energy"))
	else:
		resource_maximum = float(character.get_meta("max_mana" if resource_kind == "mana" else "max_energy", 100.0))
		resource_current = float(character.get_meta("mana" if resource_kind == "mana" else "energy", resource_maximum))
	_style_party_bar(resource_bar, Color(0.2, 0.48, 0.95) if resource_kind == "mana" else Color(0.95, 0.72, 0.16))
	resource_bar.max_value = maxf(1.0, resource_maximum)
	resource_bar.value = clampf(resource_current, 0.0, resource_maximum)

func _health_bar_color(ratio: float) -> Color:
	if ratio <= 0.25:
		return Color(0.85, 0.12, 0.1)
	if ratio <= 0.55:
		return Color(0.95, 0.68, 0.1)
	return Color(0.2, 0.78, 0.25)

func _style_party_bar(bar: ProgressBar, fill_color: Color) -> void:
	var background = StyleBoxFlat.new()
	background.bg_color = Color(0.04, 0.05, 0.06, 0.95)
	background.set_corner_radius_all(2)
	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)

# El HUD en partida conserva la paleta oscura anterior: el tema claro es solo para menús.
func _apply_dark_hud_theme() -> void:
	for panel in [result_panel, action_progress_panel]:
		panel.add_theme_stylebox_override("panel", _dark_hud_panel_style())
	var pause_panel := get_node_or_null("PauseOverlay/PauseCenter/PausePanel") as PanelContainer
	if pause_panel != null:
		pause_panel.add_theme_stylebox_override("panel", _dark_hud_panel_style())
	var buttons := [next_mission_button, return_button, result_retry_button, pause_resume_button, pause_retry_button, pause_lobby_button]
	for slot in quick_inventory_slots:
		buttons.append(slot)
	for slot in ability_slots:
		buttons.append(slot)
	for button in buttons:
		button.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
		button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
		button.add_theme_color_override("font_focus_color", Color(1.0, 0.94, 0.78))
		button.add_theme_color_override("font_pressed_color", Color(1.0, 0.94, 0.78))
		button.add_theme_stylebox_override("normal", _dark_hud_button_style(Color(0.1, 0.075, 0.06), Color(0.3, 0.23, 0.15)))
		button.add_theme_stylebox_override("hover", _dark_hud_button_style(Color(0.18, 0.12, 0.075), Color(0.65, 0.48, 0.22)))
		button.add_theme_stylebox_override("pressed", _dark_hud_button_style(Color(0.28, 0.18, 0.09), Color(0.9, 0.7, 0.32)))
		button.add_theme_stylebox_override("focus", _dark_hud_button_style(Color(0.2, 0.14, 0.08), Color(0.82, 0.62, 0.28)))
	for label in [objective_label, status_label, player_label, enemy_label, player_health_value_label, enemy_health_value_label, quick_inventory_message, result_label, action_progress_label, pause_title_label]:
		label.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))

func _dark_hud_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.05, 0.96)
	style.border_color = Color(0.35, 0.27, 0.18, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _dark_hud_button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style