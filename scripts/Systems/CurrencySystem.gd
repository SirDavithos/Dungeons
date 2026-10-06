extends RefCounted

const COPPER_PER_SILVER: int = 80
const SILVER_PER_GOLD: int = 12
const COPPER_PER_GOLD: int = COPPER_PER_SILVER * SILVER_PER_GOLD

static func total_copper(balance: Dictionary) -> int:
	return maxi(
		0,
		int(balance.get("gold", 0)) * COPPER_PER_GOLD
		+ int(balance.get("silver", 0)) * COPPER_PER_SILVER
		+ int(balance.get("copper", 0))
	)

static func normalize(balance: Dictionary) -> void:
	_set_total_copper(balance, total_copper(balance))

static func add_coins(balance: Dictionary, denomination: String, amount: int) -> void:
	if amount <= 0:
		return
	var value_per_coin: int = _value_per_coin(denomination)
	if value_per_coin == 0:
		return
	_set_total_copper(balance, total_copper(balance) + value_per_coin * amount)

static func can_afford(balance: Dictionary, cost_copper: int) -> bool:
	return cost_copper >= 0 and total_copper(balance) >= cost_copper

static func spend(balance: Dictionary, cost_copper: int) -> bool:
	if not can_afford(balance, cost_copper):
		return false
	_set_total_copper(balance, total_copper(balance) - cost_copper)
	return true

static func format_balance(balance: Dictionary) -> String:
	var total: int = total_copper(balance)
	var gold: int = floori(float(total) / COPPER_PER_GOLD)
	var silver: int = floori(float(total % COPPER_PER_GOLD) / COPPER_PER_SILVER)
	var copper: int = total % COPPER_PER_SILVER
	return "Oro: %d | Plata: %d | Cobre: %d" % [gold, silver, copper]

static func _set_total_copper(balance: Dictionary, total: int) -> void:
	var normalized_total: int = maxi(0, total)
	balance["gold"] = floori(float(normalized_total) / COPPER_PER_GOLD)
	balance["silver"] = floori(float(normalized_total % COPPER_PER_GOLD) / COPPER_PER_SILVER)
	balance["copper"] = normalized_total % COPPER_PER_SILVER

static func _value_per_coin(denomination: String) -> int:
	match denomination:
		"gold":
			return COPPER_PER_GOLD
		"silver":
			return COPPER_PER_SILVER
		"copper":
			return 1
	return 0