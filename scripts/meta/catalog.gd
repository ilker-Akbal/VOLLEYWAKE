class_name MetaCatalog
extends RefCounted

const RULES: EconomyRules = preload("res://resources/balance/economy.tres")
const EQUIPMENT: Dictionary = {
	"sentinel": preload("res://resources/equipment/sentinel.tres"),
	"titan": preload("res://resources/equipment/titan.tres"),
	"phantom": preload("res://resources/equipment/phantom.tres"),
	"accumulator": preload("res://resources/equipment/accumulator.tres")
}
const MODES: Dictionary = {
	"classic": preload("res://resources/modes/classic.tres"),
	"endless": preload("res://resources/modes/endless.tres"),
	"boss_rush": preload("res://resources/modes/boss_rush.tres"),
	"heavy_rain": preload("res://resources/modes/heavy_rain.tres"),
	"small_pocket": preload("res://resources/modes/small_pocket.tres"),
	"precision_trial": preload("res://resources/modes/precision_trial.tres"),
	"prism_storm": preload("res://resources/modes/prism_storm.tres"),
	"chain_master": preload("res://resources/modes/chain_master.tres"),
	"last_stand": preload("res://resources/modes/last_stand.tres"),
	"fusion_lab": preload("res://resources/modes/fusion_lab.tres"),
	"architect_protocol": preload("res://resources/modes/architect_protocol.tres")
}
const DEFAULTS := {"equipment": "sentinel", "core": "core_cyan", "shield": "shield_arc", "trail": "trail_line"}

static func slot_of(id: String) -> String:
	if EQUIPMENT.has(id):
		return "equipment"
	return RULES.cosmetics.get(id, {}).get("slot", "")

static func condition(id: String) -> String:
	if EQUIPMENT.has(id):
		return EQUIPMENT[id].unlock
	return RULES.cosmetics.get(id, {}).get("unlock", "")

static func price(id: String) -> int:
	return RULES.cosmetics.get(id, {}).get("cost", 0)

static func premium_ids() -> Array[String]:
	var result: Array[String] = []
	for id: String in RULES.cosmetics:
		if RULES.cosmetics[id].get("premium",false): result.append(id)
	return result

static func rarity(id: String) -> String:
	return RULES.cosmetics.get(id,{}).get("rarity","common")

static func theme(id: String) -> int:
	return int(RULES.cosmetics.get(id,{}).get("theme",-1))

static func trail_theme(looks: Dictionary) -> int:
	var trail: String = looks.get("trail","trail_line")
	if trail == "trail_line": return theme(looks.get("core","core_cyan"))
	return theme(trail)

static func quote(catches: int, seconds: float, stages: int, bosses: int, mode: GameModeSpec, completed_objective: bool = false) -> Dictionary:
	if catches <= 0 or (seconds < RULES.participation_seconds and not completed_objective):
		return {"engaged": false, "base": 0}
	var amount := RULES.participation_reward + mini(RULES.catch_cap, floori(float(catches) / RULES.catches_per_crystal))
	amount += stages * RULES.wave_reward + bosses * RULES.boss_reward
	return {"engaged": true, "base": mini(mode.crystal_cap, amount)}
