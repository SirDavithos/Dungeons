extends Node

signal rooms_changed

var active_room_id: String = ""
var rooms: Array[Dictionary] = [
	{
		"id": "room_bastion",
		"name": "La guardia del bastion",
		"host": "Anfitrion",
		"players": 1,
		"max_players": 4,
	},
	{
		"id": "room_catacumbas",
		"name": "Exploradores de las catacumbas",
		"host": "Aventurero",
		"players": 2,
		"max_players": 4,
	},
]

func get_rooms() -> Array[Dictionary]:
	return rooms.duplicate(true)

func create_room(room_name: String, max_players: int) -> String:
	var room_id = "room_%s" % str(Time.get_ticks_msec())
	rooms.append({
		"id": room_id,
		"name": room_name,
		"host": "Tu",
		"players": 1,
		"max_players": clampi(max_players, 2, 4),
	})
	active_room_id = room_id
	rooms_changed.emit()
	return room_id

func join_room(room_id: String) -> bool:
	for room in rooms:
		if room["id"] != room_id:
			continue
		if int(room["players"]) >= int(room["max_players"]):
			return false
		room["players"] = int(room["players"]) + 1
		active_room_id = room_id
		rooms_changed.emit()
		return true
	return false

func get_active_room() -> Dictionary:
	for room in rooms:
		if room["id"] == active_room_id:
			return room.duplicate(true)
	return {}
