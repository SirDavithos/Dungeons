class_name WorldLoot
extends RefCounted

const EnemyCorpseScene = preload("res://scenes/Gameplay/Enemies/EnemyCorpse.tscn")
const GroundWeaponScene = preload("res://scenes/Gameplay/Items/GroundWeapon.tscn")

var game: Node3D
var loot_sequence: int = 0
var loot_container: Node3D = null
var loot_items: Array[ItemInstance] = []

func setup(owner: Node3D) -> void:
	game = owner

func kill_enemy(target: CharacterBody3D, defeated_by_player: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	# Dos impactos en el mismo tick no deben contar la baja dos veces.
	if not target.get_meta("alive", true):
		return
	var enemy_system = game.get("enemy_system")
	if enemy_system != null:
		enemy_system.call("interrupt_pounce", target)
	var corpse_position := target.global_position
	var corpse_color: Color = target.get_meta("body_color", Color(0.4, 0.5, 0.3))
	var equipped_value = target.get_meta("enemy_equipped", {})
	var equipped: Dictionary = equipped_value if equipped_value is Dictionary else {}
	# Toda arma o escudo cae al suelo; el cadáver conserva solo la ropa y el
	# equipo. Un arma de dos huecos ocupa dos ranuras con la misma instancia y
	# cae una sola vez.
	var dropped_items: Array[ItemInstance] = []
	var corpse_items: Array[ItemInstance] = []
	for slot_name in equipped:
		var item := equipped[slot_name] as ItemInstance
		if item == null or dropped_items.has(item) or corpse_items.has(item):
			continue
		if str(slot_name).begins_with("weapon"):
			dropped_items.append(item)
		else:
			corpse_items.append(item)
	target.set_meta("alive", false)
	target.visible = false
	target.position.y = -100.0
	game.set("enemies_killed", int(game.get("enemies_killed")) + 1)
	game.set("wave_kills", int(game.get("wave_kills")) + 1)
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr("UI_ENEMY_FALLEN")
	if defeated_by_player:
		target.set_meta("defeated_by_player", true)
	if game.get("boss_enemy") == target:
		# El jefe queda derrotado de forma permanente, incluso si luego
		# su cuerpo cae al vacío o lo remata un aliado.
		var flow = game.get("mission_flow")
		if flow != null:
			flow.call("mark_boss_defeated", target)
	for index in range(dropped_items.size()):
		spawn_ground_weapon(corpse_position, dropped_items[index], index)
	if not corpse_items.is_empty():
		spawn_corpse(corpse_position, corpse_color, corpse_items)

## Crea el cadáver en el anfitrión y replica a los clientes solo los ids.
func spawn_corpse(spawn_position: Vector3, color: Color, items: Array[ItemInstance]) -> void:
	loot_sequence += 1
	var corpse := EnemyCorpseScene.instantiate() as EnemyCorpse
	corpse.loot_id = loot_sequence
	corpse.items = items
	for item in items:
		corpse.display_ids.append(item.definition_id)
	corpse.setup(color)
	corpse.position = Vector3(spawn_position.x, maxf(0.2, spawn_position.y - 1.0), spawn_position.z)
	game.add_child(corpse)
	if _is_host_network():
		game.call("_broadcast_corpse_visual", corpse.loot_id, corpse.global_position, color, corpse.display_ids)

func spawn_corpse_visual(loot_id: int, spawn_position: Vector3, color: Color, item_ids: PackedStringArray) -> void:
	if find_container(loot_id) != null:
		return
	var corpse := EnemyCorpseScene.instantiate() as EnemyCorpse
	corpse.loot_id = loot_id
	corpse.display_ids = item_ids
	corpse.setup(color)
	game.add_child(corpse)
	corpse.global_position = spawn_position

func loot_corpse(corpse: EnemyCorpse, _actor: CharacterBody3D) -> void:
	open_loot_overlay(corpse)

## Abre el menú de equipo con el botín de un contenedor del mundo. Nada pasa al
## cofre en partida: el jugador arrastra el objeto a una ranura y lo sustituido
## vuelve al mismo contenedor.
func open_loot_overlay(container: Node3D) -> void:
	if container == null or not is_instance_valid(container) or bool(game.get("inventory_open")):
		return
	var items := container_loot_items(container)
	if items.is_empty():
		return
	loot_container = container
	loot_items = items
	game.call("_open_inventory_overlay", items, Callable(game, "_pick_loot"))

## Botín del cadáver para el menú: instancias reales en el anfitrión e
## instancias de solo lectura en el cliente, que solo conoce los ids. El arma
## caída no abre menú: se cambia sola al mantener `E`.
func container_loot_items(container: Node3D) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		if not corpse.items.is_empty():
			# Copia: el menú no debe compartir el array autoritativo del cadáver.
			for item in corpse.items:
				items.append(item)
			return items
		return display_instances(corpse.display_ids)
	return items

func display_instances(item_ids: PackedStringArray) -> Array[ItemInstance]:
	var items: Array[ItemInstance] = []
	for item_id in item_ids:
		var item := ItemCatalog.create_instance(item_id)
		if item != null:
			items.append(item)
	return items

## Parte de anfitrión de `_pick_loot` en `Game.gd`, que conserva la petición RPC.
func pick_loot_local(slot_name: String, item_index: int) -> void:
	if item_index < 0 or item_index >= loot_items.size() or loot_container == null:
		return
	var item_id := loot_items[item_index].definition_id
	var system := _local_system()
	if system == null:
		return
	if swap_into_slot(loot_container, system, item_id, slot_name):
		game.call("_notify_inventory_changed")
	refresh_loot_overlay()

## Mueve un objeto del contenedor a la ranura pedida y devuelve al contenedor
## lo que ocupaba. Sin objeto o sin encaje no cambia nada.
func swap_into_slot(container: Node3D, system: InventorySystem, item_id: String, slot_name: String) -> bool:
	var item := take_container_item(container, item_id)
	if item == null:
		return false
	var removed: Variant = system.replace_in_slot(item, slot_name)
	if removed == null:
		add_container_items(container, [item])
		return false
	add_container_items(container, removed)
	refresh_container(container)
	return true

func take_container_item(container: Node3D, item_id: String) -> ItemInstance:
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		if ground.item != null and ground.item.definition_id == item_id:
			var taken := ground.item
			ground.item = null
			return taken
		return null
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for index in range(corpse.items.size()):
			if corpse.items[index].definition_id == item_id:
				var taken := corpse.items[index]
				corpse.items.remove_at(index)
				return taken
		return null
	return null

func add_container_items(container: Node3D, items: Array) -> void:
	if items.is_empty():
		return
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		ground.item = items[0] as ItemInstance
		return
	if container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for item in items:
			if item is ItemInstance:
				corpse.items.append(item as ItemInstance)

## Recalcula los ids visibles, los replica y retira el contenedor si queda vacío.
## Los ids salen del estado autoritativo del contenedor, no de lo que mostraba.
func refresh_container(container: Node3D) -> void:
	if container == null or not is_instance_valid(container):
		return
	var ids := PackedStringArray()
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		if ground.item != null:
			ids.append(ground.item.definition_id)
		ground.display_ids = ids
		ground.set_display_items(ids)
	elif container is EnemyCorpse:
		var corpse := container as EnemyCorpse
		for item in corpse.items:
			ids.append(item.definition_id)
		corpse.display_ids = ids
	if ids.is_empty():
		remove_container(container)
		return
	if _is_host_network():
		game.call("_broadcast_container_contents", container.get("loot_id"), ids)

func remove_container(container: Node3D) -> void:
	if container == null or not is_instance_valid(container):
		return
	var loot_id: int = container.get("loot_id")
	container.queue_free()
	if loot_container == container:
		game.call("_close_inventory_overlay")
	if _is_host_network():
		game.call("_broadcast_remove_container_visual", loot_id)

func find_container(loot_id: int) -> Node3D:
	for node in game.get_tree().get_nodes_in_group("loot_containers"):
		if node is Node3D and (node as Node3D).loot_id == loot_id:
			return node as Node3D
	return null

## Tras un intercambio, la pantalla abierta muestra lo que queda en el contenedor.
func refresh_loot_overlay() -> void:
	var screen = game.get("inventory_overlay_screen") as Control
	if screen == null or not is_instance_valid(screen):
		return
	if loot_container == null or not is_instance_valid(loot_container):
		game.call("_close_inventory_overlay")
		return
	loot_items = container_loot_items(loot_container)
	if loot_items.is_empty():
		game.call("_close_inventory_overlay")
		return
	screen.call("set_pending_items", loot_items)

func sync_container_contents(loot_id: int, item_ids: PackedStringArray) -> void:
	var container := find_container(loot_id)
	if container == null:
		return
	if container is GroundWeapon:
		var ground := container as GroundWeapon
		ground.display_ids = item_ids
		ground.set_display_items(item_ids)
	else:
		(container as EnemyCorpse).display_ids = item_ids
	if loot_container == container:
		refresh_loot_overlay()

func remove_container_visual(loot_id: int) -> void:
	var container := find_container(loot_id)
	if container != null:
		container.queue_free()

func show_message(translation_key: String) -> void:
	var screen = game.get("inventory_overlay_screen") as Control
	if screen != null and is_instance_valid(screen):
		screen.call("show_message", translation_key)
		return
	var status_label := game.get("status_label") as Label
	if status_label != null:
		status_label.text = tr(translation_key)

## Crea el arma caída en el anfitrión y replica a los clientes solo su id.
func spawn_ground_weapon(spawn_position: Vector3, item: ItemInstance, offset_index: int = 0) -> void:
	if item == null:
		return
	loot_sequence += 1
	var ground := GroundWeaponScene.instantiate() as GroundWeapon
	ground.loot_id = loot_sequence
	ground.item = item
	ground.display_ids = PackedStringArray([item.definition_id])
	ground.setup(item.definition_id)
	var offset := Vector3(0.55 + 0.45 * float(offset_index), 0.0, 0.3 * float(offset_index))
	ground.position = Vector3(spawn_position.x, maxf(0.2, spawn_position.y - 1.0), spawn_position.z) + offset
	game.add_child(ground)
	if _is_host_network():
		game.call("_broadcast_ground_weapon_visual", ground.loot_id, ground.global_position, item.definition_id)

func spawn_ground_weapon_visual(loot_id: int, spawn_position: Vector3, item_id: String) -> void:
	if find_container(loot_id) != null:
		return
	var ground := GroundWeaponScene.instantiate() as GroundWeapon
	ground.loot_id = loot_id
	ground.display_ids = PackedStringArray([item_id])
	ground.setup(item_id)
	game.add_child(ground)
	ground.global_position = spawn_position

## Parte de anfitrión de `_take_ground_weapon` en `Game.gd`, que conserva la petición RPC.
## El arma del suelo se cambia automáticamente: el arma va a la mano principal
## del set activo y el escudo a la secundaria, para no reemplazar el arma
## principal. Lo sustituido queda en el mismo montón (o en otro al lado), nunca
## en el cofre.
func take_ground_weapon(ground: GroundWeapon) -> void:
	if ground == null or not is_instance_valid(ground):
		return
	# En un cliente `ground.item` es null: solo conoce el id (lo pide el envoltorio).
	if ground.item == null:
		return
	var system := _local_system()
	if system == null:
		return
	if not swap_ground_weapon(ground, system):
		show_message("UI_WEAPON_SWAP_FAILED")

## Ranura destino del objeto: la secundaria para un escudo, la principal para un
## arma; si no encaja en el set pedido (el activo por defecto), prueba el otro.
func ground_weapon_slot(system: InventorySystem, item: ItemInstance, preferred_set: String = "") -> String:
	if system == null or item == null:
		return ""
	var is_shield := item.get_item_type() == ItemDefinition.TYPE_SHIELD
	var active := preferred_set if preferred_set in ["weapon_1", "weapon_2"] else str(game.call("_active_weapon_slot_group"))
	var sets := [active, "weapon_2" if active == "weapon_1" else "weapon_1"]
	for set_group in sets:
		var slot_name := str(set_group) + ("_2" if is_shield else "_1")
		if system.can_replace(item, slot_name):
			return slot_name
	return ""

## Coloca el objeto del suelo en su ranura y devuelve al montón lo sustituido.
## Si el objeto ocupaba dos ranuras, el segundo objeto retirado va a otro montón
## cercano para no perderlo.
func swap_ground_weapon(ground: GroundWeapon, system: InventorySystem, preferred_set: String = "") -> bool:
	if ground == null or not is_instance_valid(ground) or ground.item == null or system == null:
		return false
	var item := ground.item
	var slot_name := ground_weapon_slot(system, item, preferred_set)
	if slot_name.is_empty():
		return false
	var removed: Variant = system.replace_in_slot(item, slot_name)
	if removed == null:
		return false
	var ground_position := ground.global_position
	ground.item = null
	var leftovers: Array = removed
	if not leftovers.is_empty():
		ground.item = leftovers[0] as ItemInstance
		leftovers.remove_at(0)
	refresh_container(ground)
	for index in range(leftovers.size()):
		spawn_ground_weapon(ground_position, leftovers[index] as ItemInstance, index + 1)
	return true

func get_inventory_weapon_slot(system: InventorySystem, slot_group: String) -> String:
	if system == null or slot_group not in ["weapon_1", "weapon_2"]:
		return ""
	for slot_name in system.equipped.keys():
		if str(slot_name).begins_with(slot_group) and system.equipped[slot_name] != null:
			return str(slot_name)
	return ""

func _local_system() -> InventorySystem:
	var controller = game.get_node_or_null("/root/InventoryController")
	if controller == null:
		return null
	return controller.get_inventory_system()

func _is_host_network() -> bool:
	return bool(game.call("_is_network_game")) and bool(game.call("_is_network_server"))
