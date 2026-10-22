extends Node

const FONT_PATH := "res://assets/fonts/Canterbury.ttf"

var menu_font: Font

func _ready() -> void:
	_load_font()
	_apply_font_to_tree(get_tree().root)
	get_tree().node_added.connect(_on_node_added)

func _load_font() -> void:
	menu_font = load(FONT_PATH) as Font
	if menu_font == null:
		printerr("No se pudo cargar la fuente del menú: %s" % FONT_PATH)

func _on_node_added(node: Node) -> void:
	if node == null:
		return
	call_deferred("_apply_font_to_added_node", node.get_instance_id())

func _apply_font_to_added_node(instance_id: int) -> void:
	var node: Variant = instance_from_id(instance_id)
	if node is Node and is_instance_valid(node):
		_apply_font_to_tree(node)

func _apply_font_to_tree(node: Node) -> void:
	if node == null or menu_font == null:
		return

	if node is Label:
		node.add_theme_font_override("font", menu_font)
	elif node is Button:
		node.add_theme_font_override("font", menu_font)
	elif node is RichTextLabel:
		node.add_theme_font_override("normal_font", menu_font)
		node.add_theme_font_override("bold_font", menu_font)
		node.add_theme_font_override("italics_font", menu_font)
		node.add_theme_font_override("bold_italics_font", menu_font)
		node.add_theme_font_override("mono_font", menu_font)
	elif node is LineEdit:
		node.add_theme_font_override("font", menu_font)
	elif node is ItemList:
		node.add_theme_font_override("font", menu_font)
	elif node is PopupMenu:
		node.add_theme_font_override("font", menu_font)

	for child in node.get_children():
		_apply_font_to_tree(child)
