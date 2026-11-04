class_name NoiseSystem
extends RefCounted

## Ruido emitido durante el tick actual. Las fuentes (pasos, ataques, puertas,
## hechizos) emiten eventos con su radio; los sentidos deciden quién los oye.
## `consume()` vacía la cola, así que solo se emite donde se simulan enemigos.

var _events: Array = []

func emit(position: Vector3, radius: float, source: Node = null) -> void:
	if radius <= 0.0:
		return
	_events.append({"position": position, "radius": radius, "source": source})

func consume() -> Array:
	var events := _events
	_events = []
	return events

func clear() -> void:
	_events.clear()
