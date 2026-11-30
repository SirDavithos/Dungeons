class_name GameplayHUD
extends CanvasLayer

const CampaignRouterSystem = preload("res://scripts/Campaign/CampaignRouter.gd")

var game: Node
var mission_kill_target: float = 10.0
var player_health_bar: ProgressBar
var enemy_health_bar: ProgressBar
var player_label: Label
var enemy_label: Label
var objective_label: Label
var status_label: Label
var result_panel: PanelContainer
var result_label: Label
var next_mission_button: Button
var return_button: Button
var player_health_value_label: Label
var enemy_health_value_label: Label
var party_panel: VBoxContainer
var party_hud_members: Array = []
var quick_inventory_panel: HBoxContainer
var quick_inventory_slots: Array[Button] = []
var quick_inventory_message: Label
var pause_overlay: ColorRect
var pause_title_label: Label
var pause_resume_button: Button
var pause_retry_button: Button
var pause_lobby_button: Button
var current_result_key: String = ""
var pause_menu_open: bool = false
var action_progress_panel: PanelContainer
var action_progress_label: Label
var action_progress_bar: ProgressBar
var action_progress_key: String = ""
var action_progress_args: Array = []

func setup(game_owner: Node, kill_target: float) -> void:
	game = game_owner
	mission_kill_target = kill_target
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.add_child(self)
	_create_party_hud()
	_create_quick_inventory_hud()
	_create_hud()
	_create_action_progress()
	_create_pause_menu()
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

func _create_pause_menu() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.color = Color(0.015, 0.02, 0.025, 0.82)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	pause_overlay.z_index = 100
	add_child(pause_overlay)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	center.add_child(panel)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	pause_title_label = Label.new()
	pause_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title_label.add_theme_font_size_override("font_size", 30)
	content.add_child(pause_title_label)

	pause_resume_button = _make_pause_button("")
	pause_resume_button.pressed.connect(func(): _set_paused(false))
	content.add_child(pause_resume_button)

	pause_retry_button = _make_pause_button("")
	pause_retry_button.pressed.connect(_retry_from_pause)
	content.add_child(pause_retry_button)

	pause_lobby_button = _make_pause_button("")
	pause_lobby_button.pressed.connect(_return_to_lobby_from_pause)
	content.add_child(pause_lobby_button)

func _apply_language_labels() -> void:
	if pause_title_label == null:
		return
	pause_title_label.text = tr("UI_GAME_PAUSED")
	pause_resume_button.text = tr("UI_CONTINUE")
	pause_retry_button.text = tr("UI_RETRY_MISSION")
	pause_lobby_button.text = tr("UI_RETURN_TO_LOBBY")
	next_mission_button.text = tr("UI_NEXT_LEVEL")
	return_button.text = tr("UI_RETURN_TO_LOBBY")
	result_panel.get_meta("retry_button").text = tr("UI_RETRY_MISSION")
	if player_label != null:
		player_label.text = tr("UI_PLAYER")
	if enemy_label != null:
		enemy_label.text = tr("UI_WAVE")
	if action_progress_label != null and action_progress_key != "":
		action_progress_label.text = _format_action_progress_text()
	if current_result_key != "":
		result_label.text = tr(current_result_key)

func _make_pause_button(button_text: String) -> Button:
	var button = Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(0.0, 48.0)
	return button

func _retry_from_pause() -> void:
	_set_paused(false)
	game.call("_on_retry_pressed")

func _return_to_lobby_from_pause() -> void:
	_set_paused(false)
	game.call("_on_return_to_lobby")

func _create_action_progress() -> void:
	action_progress_panel = PanelContainer.new()
	action_progress_panel.name = "ActionProgress"
	action_progress_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# Si el texto necesita más espacio que el rect configurado, crece hacia los
	# lados y hacia arriba para no salirse por el borde inferior de la ventana.
	action_progress_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	action_progress_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	action_progress_panel.offset_left = -180.0
	action_progress_panel.offset_top = -126.0
	action_progress_panel.offset_right = 180.0
	action_progress_panel.offset_bottom = -72.0
	action_progress_panel.visible = false
	action_progress_panel.z_index = 20
	add_child(action_progress_panel)
	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	action_progress_panel.add_child(content)
	action_progress_label = Label.new()
	action_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(action_progress_label)
	action_progress_bar = ProgressBar.new()
	action_progress_bar.show_percentage = false
	action_progress_bar.custom_minimum_size = Vector2(300.0, 16.0)
	content.add_child(action_progress_bar)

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

func _create_hud() -> void:
	var root = MarginContainer.new()
	root.offset_left = 20
	root.offset_top = 178
	root.offset_right = -20
	root.offset_bottom = -20
	add_child(root)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vbox)

	objective_label = Label.new()
	objective_label.text = tr("UI_DEFEAT_INVADERS")
	objective_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(objective_label)
	game.set("objective_label", objective_label)

	var battle_row = HBoxContainer.new()
	battle_row.add_theme_constant_override("separation", 20)
	vbox.add_child(battle_row)

	var player_box = VBoxContainer.new()
	player_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_box.add_theme_constant_override("separation", 6)
	player_label = Label.new()
	player_label.text = tr("UI_PLAYER")
	player_box.add_child(player_label)
	player_health_bar = ProgressBar.new()
	player_health_bar.max_value = float(game.get("player_max_health"))
	player_health_bar.value = float(game.get("player_health"))
	player_health_bar.custom_minimum_size = Vector2(220, 20)
	player_box.add_child(player_health_bar)
	player_health_value_label = Label.new()
	player_health_value_label.add_theme_font_size_override("font_size", 14)
	player_box.add_child(player_health_value_label)
	battle_row.add_child(player_box)
	player_box.visible = false

	var enemy_box = VBoxContainer.new()
	enemy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_box.add_theme_constant_override("separation", 6)
	enemy_label = Label.new()
	enemy_label.text = tr("UI_WAVE")
	enemy_box.add_child(enemy_label)
	enemy_health_bar = ProgressBar.new()
	enemy_health_bar.max_value = mission_kill_target
	enemy_health_bar.value = 0.0
	enemy_health_bar.custom_minimum_size = Vector2(220, 20)
	enemy_box.add_child(enemy_health_bar)
	enemy_health_value_label = Label.new()
	enemy_health_value_label.add_theme_font_size_override("font_size", 14)
	enemy_box.add_child(enemy_health_value_label)
	battle_row.add_child(enemy_box)

	status_label = Label.new()
	status_label.text = tr("UI_DEFEAT_INVADERS")
	status_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(status_label)
	game.set("status_label", status_label)

	result_panel = PanelContainer.new()
	result_panel.visible = false
	result_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_panel.custom_minimum_size = Vector2(260, 120)
	vbox.add_child(result_panel)

	var result_vbox = VBoxContainer.new()
	result_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_panel.add_child(result_vbox)

	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 24)
	result_vbox.add_child(result_label)

	next_mission_button = Button.new()
	next_mission_button.visible = false
	next_mission_button.pressed.connect(func(): game.call("_on_next_mission_pressed"))
	result_vbox.add_child(next_mission_button)

	return_button = Button.new()
	return_button.visible = false
	return_button.pressed.connect(func(): game.call("_on_return_to_lobby"))
	result_vbox.add_child(return_button)

	var retry_button = Button.new()
	retry_button.visible = false
	retry_button.pressed.connect(func(): game.call("_on_retry_pressed"))
	result_vbox.add_child(retry_button)
	result_panel.set_meta("retry_button", retry_button)

func _create_party_hud() -> void:
	var party_root = PanelContainer.new()
	party_root.position = Vector2(18.0, 18.0)
	party_root.custom_minimum_size = Vector2(310.0, 0.0)
	party_root.add_theme_stylebox_override("panel", _make_hud_panel_style())
	add_child(party_root)
	party_panel = VBoxContainer.new()
	party_panel.add_theme_constant_override("separation", 6)
	party_root.add_child(party_panel)
	_rebuild_party_hud()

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
	var member_box = VBoxContainer.new()
	member_box.name = "PlayerFrame" if is_player else "AllyFrame_%s" % display_name
	member_box.add_theme_constant_override("separation", 3)
	var header = HBoxContainer.new()
	var face = Label.new()
	face.text = "◆" if is_player else "◇"
	face.custom_minimum_size = Vector2(30.0, 30.0)
	face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_theme_font_size_override("font_size", 22 if is_player else 16)
	header.add_child(face)
	var name_label = Label.new()
	name_label.text = display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	var item_label = Label.new()
	item_label.add_theme_font_size_override("font_size", 11)
	item_label.modulate = Color(0.75, 0.7, 0.55)
	header.add_child(item_label)
	member_box.add_child(header)
	var health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.show_percentage = false
	health_bar.custom_minimum_size = Vector2(0.0, 14.0 if is_player else 10.0)
	member_box.add_child(health_bar)
	var resource_bar = ProgressBar.new()
	resource_bar.name = "ResourceBar"
	resource_bar.show_percentage = false
	resource_bar.custom_minimum_size = Vector2(0.0, 9.0 if is_player else 7.0)
	member_box.add_child(resource_bar)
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

func _make_hud_panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.04, 0.055, 0.9)
	style.border_color = Color(0.45, 0.38, 0.25, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func _create_quick_inventory_hud() -> void:
	var quick_root = MarginContainer.new()
	quick_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	# El panel se ancla a la esquina inferior derecha: si el contenido (nombres
	# de objeto largos, textos traducidos) supera el tamaño configurado, debe
	# crecer hacia la izquierda y hacia arriba, nunca fuera de la ventana.
	quick_root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quick_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	quick_root.offset_left = -360.0
	quick_root.offset_top = -86.0
	quick_root.offset_right = -14.0
	quick_root.offset_bottom = -14.0
	quick_root.add_theme_constant_override("margin_left", 4)
	quick_root.add_theme_constant_override("margin_top", 4)
	quick_root.add_theme_constant_override("margin_right", 4)
	quick_root.add_theme_constant_override("margin_bottom", 4)
	quick_root.z_index = 10
	add_child(quick_root)
	quick_inventory_panel = HBoxContainer.new()
	quick_inventory_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_inventory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quick_inventory_panel.add_theme_constant_override("separation", 6)
	quick_root.add_child(quick_inventory_panel)
	quick_inventory_message = Label.new()
	quick_inventory_message.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quick_inventory_message.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quick_inventory_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	quick_inventory_message.z_index = 10
	quick_inventory_message.offset_left = -360.0
	quick_inventory_message.offset_top = -124.0
	quick_inventory_message.offset_right = -14.0
	quick_inventory_message.offset_bottom = -100.0
	quick_inventory_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(quick_inventory_message)
	game.set("quick_inventory_message", quick_inventory_message)
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller != null:
		game.set("quick_inventory_items", controller.get_inventory_system().get_quick_consumables())
	for index in range(4):
		var slot = Button.new()
		slot.custom_minimum_size = Vector2(0.0, 62.0)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.focus_mode = Control.FOCUS_NONE
		slot.pressed.connect(func(): game.call("_use_quick_inventory_item", index))
		quick_inventory_panel.add_child(slot)
		quick_inventory_slots.append(slot)
	_update_quick_inventory_hud()

func refresh() -> void:
	_update_party_hud()
	_update_quick_inventory_hud()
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

func update_quick_inventory() -> void:
	_update_quick_inventory_hud()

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
	var retry_button = result_panel.get_meta("retry_button")
	retry_button.visible = true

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