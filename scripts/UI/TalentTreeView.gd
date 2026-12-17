class_name TalentTreeView
extends Control

## Árbol de talentos visual y reutilizable. No guarda nada: edita el borrador
## que recibe (el mismo formato que un personaje) y avisa con señales. Las ramas
## se dibujan en columnas y los talentos comunes en una columna aparte, sin
## conexiones. El auto-layout sale de `tier` y `requires`; añadir ramas o nodos
## no requiere tocar esta escena.

const TalentCatalogSystem = preload("res://scripts/Systems/Talents/TalentCatalog.gd")

signal talent_focused(talent_id: String)
signal draft_changed()
signal status_message(message: String)

const NODE_SIZE := Vector2(72.0, 72.0)
const H_GAP := 12.0
const V_GAP := 24.0
const BRANCH_GAP := 20.0
const SHARED_GAP := 24.0
const PADDING := 8.0
const BRANCH_HEADER_HEIGHT := 26.0
const SHARED_HEADER_HEIGHT := 26.0
const SHARED_COLUMNS := 2

var character: Dictionary = {}
var branch_ids: Array[String] = []
var editable: bool = true

var _nodes: Dictionary = {}
var _node_positions: Dictionary = {}
var _link_pairs: Array = []
var _branch_titles: Array = []
var _shared_title_rect := Rect2()

var _branches: Array = []
var _max_tiers: int = 0
var _max_per_tier: int = 1
var _column_width: float = 0.0
var _branch_area_width: float = 0.0
var _branch_content_height: float = 0.0
var _shared_defs: Array = []
var _shared_rows: int = 0
var _shared_width: float = 0.0
var _shared_height: float = 0.0
var _content_width: float = 0.0
var _content_height: float = 0.0

func setup(character_data: Dictionary, tree_ids: Array[String], editable_view: bool = true) -> void:
	character = character_data
	branch_ids = tree_ids.duplicate()
	editable = editable_view
	_rebuild()

func refresh() -> void:
	_rebuild()

func focus_first() -> void:
	call_deferred("_focus_first_deferred")

func respec() -> int:
	var removed := TalentCatalogSystem.respec_non_root(character)
	if removed > 0:
		_refresh_states()
		draft_changed.emit()
	return removed

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _nodes.is_empty():
		_apply_layout()

func _rebuild() -> void:
	_clear_nodes()
	if character.is_empty():
		return
	_branches.clear()
	_max_tiers = 0
	_max_per_tier = 1
	for tree_id in branch_ids:
		var tiers: Dictionary = {}
		var branch_max_tier := -1
		for definition in TalentCatalogSystem.get_tree_talents(tree_id):
			var tier := int(definition.tier)
			if not tiers.has(tier):
				tiers[tier] = []
			tiers[tier].append(definition)
			branch_max_tier = maxi(branch_max_tier, tier)
			_max_per_tier = maxi(_max_per_tier, tiers[tier].size())
		for tier in tiers:
			tiers[tier].sort_custom(func(a: TalentDefinition, b: TalentDefinition) -> bool: return a.id < b.id)
		_max_tiers = maxi(_max_tiers, branch_max_tier + 1)
		_branches.append({"tree_id": tree_id, "tiers": tiers})
	_column_width = _max_per_tier * NODE_SIZE.x + maxi(0, _max_per_tier - 1) * H_GAP
	_branch_area_width = _branches.size() * _column_width + maxi(0, _branches.size() - 1) * BRANCH_GAP
	_branch_content_height = BRANCH_HEADER_HEIGHT + _max_tiers * NODE_SIZE.y + maxi(0, _max_tiers - 1) * V_GAP
	_shared_defs = TalentCatalogSystem.get_shared_talents()
	if not _shared_defs.is_empty():
		var columns := mini(SHARED_COLUMNS, _shared_defs.size())
		_shared_rows = int(ceil(float(_shared_defs.size()) / columns))
		_shared_width = columns * NODE_SIZE.x + maxi(0, columns - 1) * H_GAP
		_shared_height = SHARED_HEADER_HEIGHT + _shared_rows * NODE_SIZE.y + maxi(0, _shared_rows - 1) * V_GAP
	else:
		_shared_rows = 0
		_shared_width = 0.0
		_shared_height = 0.0
	_content_width = _branch_area_width
	if not _shared_defs.is_empty():
		_content_width += (SHARED_GAP if not _branches.is_empty() else 0.0) + _shared_width
	_content_height = maxf(_branch_content_height, _shared_height)
	custom_minimum_size = Vector2(_content_width + PADDING * 2.0, _content_height + PADDING * 2.0)
	for branch in _branches:
		var tiers: Dictionary = branch["tiers"]
		for tier in tiers:
			for definition in tiers[tier]:
				_add_node(definition)
	for definition in _shared_defs:
		_add_node(definition)
	_refresh_states()
	_apply_layout()

func _clear_nodes() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_nodes.clear()
	_node_positions.clear()
	_link_pairs.clear()
	_branch_titles.clear()
	_shared_title_rect = Rect2()

func _add_node(definition: TalentDefinition) -> void:
	var button := Button.new()
	button.custom_minimum_size = NODE_SIZE
	button.size = NODE_SIZE
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	RpgScreenStyle.style_button(button)
	button.custom_minimum_size = NODE_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.text = ""
	var label := Label.new()
	label.name = "NodeLabel"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 5.0
	label.offset_top = 4.0
	label.offset_right = -5.0
	label.offset_bottom = -4.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 4
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 11)
	button.add_child(label)
	button.pressed.connect(_on_node_pressed.bind(definition.id))
	button.gui_input.connect(_on_node_gui_input.bind(definition.id))
	button.mouse_entered.connect(_on_node_focused.bind(definition.id))
	button.focus_entered.connect(_on_node_focused.bind(definition.id))
	add_child(button)
	_nodes[definition.id] = button

func _apply_layout() -> void:
	if _nodes.is_empty():
		return
	var available_width := maxf(size.x, custom_minimum_size.x)
	var available_height := maxf(size.y, custom_minimum_size.y)
	var base_x := maxf(PADDING, (available_width - _content_width) * 0.5)
	var base_y := maxf(PADDING, (available_height - _content_height) * 0.5)
	_node_positions.clear()
	_link_pairs.clear()
	_branch_titles.clear()
	_shared_title_rect = Rect2()
	for branch_index in range(_branches.size()):
		var branch: Dictionary = _branches[branch_index]
		var branch_x := base_x + branch_index * (_column_width + BRANCH_GAP)
		_branch_titles.append({
			"rect": Rect2(branch_x, base_y, _column_width, BRANCH_HEADER_HEIGHT - 4.0),
			"tree_id": branch["tree_id"],
		})
		var tiers: Dictionary = branch["tiers"]
		for tier in tiers:
			var definitions: Array = tiers[tier]
			var row_width := definitions.size() * NODE_SIZE.x + maxi(0, definitions.size() - 1) * H_GAP
			var row_x := branch_x + (_column_width - row_width) * 0.5
			var row_y := base_y + BRANCH_HEADER_HEIGHT + int(tier) * (NODE_SIZE.y + V_GAP)
			for node_index in range(definitions.size()):
				var definition := definitions[node_index] as TalentDefinition
				_node_positions[definition.id] = Vector2(
					row_x + node_index * (NODE_SIZE.x + H_GAP),
					row_y,
				)
	if not _shared_defs.is_empty():
		var shared_x := base_x + (_branch_area_width + SHARED_GAP if not _branches.is_empty() else 0.0)
		_shared_title_rect = Rect2(shared_x, base_y, _shared_width, SHARED_HEADER_HEIGHT - 4.0)
		var columns := mini(SHARED_COLUMNS, _shared_defs.size())
		for node_index in range(_shared_defs.size()):
			var row := int(node_index / columns)
			var column := node_index % columns
			var row_count := mini(columns, _shared_defs.size() - row * columns)
			var row_width := row_count * NODE_SIZE.x + maxi(0, row_count - 1) * H_GAP
			var row_x := shared_x + (_shared_width - row_width) * 0.5
			var row_y := base_y + SHARED_HEADER_HEIGHT + row * (NODE_SIZE.y + V_GAP)
			var definition := _shared_defs[node_index] as TalentDefinition
			_node_positions[definition.id] = Vector2(
				row_x + column * (NODE_SIZE.x + H_GAP),
				row_y,
			)
	for branch in _branches:
		var tiers: Dictionary = branch["tiers"]
		for tier in tiers:
			for definition in tiers[tier]:
				for required_id in definition.requires:
					if _node_positions.has(required_id) and _node_positions.has(definition.id):
						var parent_position: Vector2 = _node_positions[required_id]
						var child_position: Vector2 = _node_positions[definition.id]
						_link_pairs.append({
							"from": parent_position + Vector2(NODE_SIZE.x * 0.5, NODE_SIZE.y),
							"to": child_position + Vector2(NODE_SIZE.x * 0.5, 0.0),
						})
	for talent_id in _nodes:
		var button := _nodes[talent_id] as Button
		if button == null:
			continue
		var position: Vector2 = _node_positions.get(talent_id, Vector2.ZERO)
		button.position = position
		button.size = NODE_SIZE
	queue_redraw()

func _refresh_states() -> void:
	var unlocked := _unlocked_ids()
	for talent_id in _nodes:
		var button := _nodes[talent_id] as Button
		if button == null:
			continue
		var definition := TalentCatalogSystem.get_definition(str(talent_id))
		if definition == null:
			continue
		var label := button.get_node_or_null("NodeLabel") as Label
		if label != null:
			var text := tr(definition.name_key)
			if definition.is_root():
				text = "★ " + text
			if str(talent_id) in unlocked:
				text += "\n✓"
			label.text = text
		button.tooltip_text = "%s\n%s" % [tr(definition.name_key), tr(definition.description_key)]
		if str(talent_id) in unlocked:
			button.modulate = Color(0.72, 1.0, 0.72)
		elif TalentCatalogSystem.get_unlock_block_reason(character, str(talent_id)).is_empty():
			button.modulate = Color(1.0, 1.0, 1.0)
		else:
			button.modulate = Color(0.75, 0.75, 0.75)
	queue_redraw()

func _on_node_pressed(talent_id: String) -> void:
	if not editable or talent_id in _unlocked_ids():
		talent_focused.emit(talent_id)
		return
	if TalentCatalogSystem.unlock_talent(character, talent_id):
		_refresh_states()
		draft_changed.emit()
		talent_focused.emit(talent_id)
	else:
		status_message.emit(TalentCatalogSystem.get_unlock_block_reason(character, talent_id))
		talent_focused.emit(talent_id)

func _on_node_gui_input(event: InputEvent, talent_id: String) -> void:
	if not editable:
		return
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_RIGHT or not mouse.pressed:
		return
	var button := _nodes.get(talent_id) as Button
	if button != null:
		button.accept_event()
	var reason := TalentCatalogSystem.get_refund_block_reason(character, talent_id)
	if not reason.is_empty():
		status_message.emit(reason)
		talent_focused.emit(talent_id)
		return
	if TalentCatalogSystem.refund_talent(character, talent_id):
		_refresh_states()
		draft_changed.emit()
		talent_focused.emit(talent_id)

func _on_node_focused(talent_id: String) -> void:
	talent_focused.emit(talent_id)

func _focus_first_deferred() -> void:
	var active_tree := str(character.get("talent_tree_id", ""))
	if not active_tree.is_empty():
		var active_root := TalentCatalogSystem.get_root(active_tree)
		if active_root != null and _nodes.has(active_root.id):
			var active_button := _nodes[active_root.id] as Button
			if active_button != null and active_button.is_visible_in_tree():
				active_button.grab_focus()
				return
	for tree_id in branch_ids:
		var root := TalentCatalogSystem.get_root(tree_id)
		if root != null and _nodes.has(root.id):
			var button := _nodes[root.id] as Button
			if button != null and button.is_visible_in_tree():
				button.grab_focus()
				return
	for talent_id in _nodes:
		var button := _nodes[talent_id] as Button
		if button != null and button.is_visible_in_tree():
			button.grab_focus()
			return

func _unlocked_ids() -> Array:
	var unlocked = character.get("unlocked_talents", [])
	return unlocked if unlocked is Array else []

func _draw() -> void:
	for link in _link_pairs:
		var from_position: Vector2 = link["from"]
		var to_position: Vector2 = link["to"]
		draw_line(from_position, to_position, Color(0.55, 0.42, 0.25, 0.9), 2.0, true)
	var font := get_theme_default_font()
	if font == null:
		return
	var title_color := Color(0.23, 0.14, 0.08)
	for title in _branch_titles:
		var rect: Rect2 = title["rect"]
		var text := TalentCatalogSystem.get_tree_name(str(title["tree_id"]))
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, title_color)
	if _shared_title_rect.size != Vector2.ZERO:
		draw_string(
			font,
			Vector2(_shared_title_rect.position.x, _shared_title_rect.position.y + _shared_title_rect.size.y),
			tr("UI_TALENT_SHARED_TITLE"),
			HORIZONTAL_ALIGNMENT_CENTER,
			_shared_title_rect.size.x,
			13,
			title_color,
		)
