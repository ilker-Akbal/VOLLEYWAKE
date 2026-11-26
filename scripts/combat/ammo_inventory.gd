class_name AmmoInventory
extends RefCounted

enum Energy { STANDARD, HEAVY, PRISM, PULSE }
var contents: Array[int] = []
var units: int = 0
var capacity: int
var balance: GameBalance

func _init(rules: GameBalance) -> void:
	balance = rules
	capacity = rules.capacity

func store(kind: int) -> bool:
	var cost := balance.costs[kind]
	if units + cost > capacity:
		return false
	contents.append(kind)
	units += cost
	return true

func clear() -> void:
	contents.clear()
	units = 0
