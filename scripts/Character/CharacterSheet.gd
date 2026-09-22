extends Control

@onready var title_label: Label = $Margin/VBox/Title
@onready var character_name: Label = $Margin/VBox/CharacterName
@onready var stats_label: Label = $Margin/VBox/StatsPanel/StatsLabel
@onready var talents_label: Label = $Margin/VBox/TalentsPanel/TalentsLabel
@onready var back_button: Button = %BackButton

func _ready() -> void:
	var selected_name = "Personaje"
	var game_state = get_node_or_null("/root/GameState")
	if game_state != null:
		selected_name = game_state.selected_character_name

	title_label.text = "Mi personaje"
	character_name.text = selected_name
	stats_label.text = "Vida: 100\nMana: 80\nEnergía: 100\nResistencia: 10\nPoder: 10\nAgilidad: 10\nArquetipo: Físico"
	talents_label.text = "Talentos: Tajo rápido\nEscudo sereno\nPaso ligero\nRito de recuperación\n\nNota: no puedes cambiar de arquetipo desde esta pantalla."
	back_button.pressed.connect(_on_back_pressed)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Campaign/Lobby.tscn")
