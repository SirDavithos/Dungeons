class_name DifficultySeal
extends Control

## Sello de cera dibujado por código: no depende de texturas (los assets no se
## versionan). Se llena cuando la dificultad elegida alcanza su nivel y se
## resalta con un aro dorado si es la dificultad seleccionada.

const FILLED_COLOR: Color = Color(0.62, 0.16, 0.12, 1.0)
const EMPTY_COLOR: Color = Color(0.46, 0.43, 0.38, 1.0)
const HIGHLIGHT_COLOR: Color = Color(0.95, 0.78, 0.35, 1.0)

var filled: bool = false:
	set(value):
		if filled == value:
			return
		filled = value
		queue_redraw()

var highlighted: bool = false:
	set(value):
		if highlighted == value:
			return
		highlighted = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5 - 3.0
	if radius <= 0.0:
		return
	var center := size * 0.5
	var base := FILLED_COLOR if filled else EMPTY_COLOR
	draw_circle(center, radius, base)
	draw_arc(center, radius - 1.5, 0.0, TAU, 48, base.darkened(0.4), 3.0, true)
	draw_circle(center, radius * 0.6, base.darkened(0.16))
	var emblem_radius := radius * 0.32
	var emblem := base.lightened(0.42) if filled else base.lightened(0.1)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -emblem_radius),
		center + Vector2(emblem_radius, 0.0),
		center + Vector2(0.0, emblem_radius),
		center + Vector2(-emblem_radius, 0.0),
	]), emblem)
	if highlighted:
		draw_arc(center, radius + 2.0, 0.0, TAU, 48, HIGHLIGHT_COLOR, 2.0, true)
