class_name Career
extends RefCounted

const RULES: CampaignSpec = preload("res://resources/balance/campaign.tres")
const MODE: GameModeSpec = preload("res://resources/modes/campaign.tres")

static func count() -> int:
	return RULES.itinerary.size() * RULES.worlds.size()

static func encounter(number: int) -> CampaignLevel:
	return CampaignLevel.new(clampi(number, 1, count()), RULES)

static func next_level(data: Dictionary) -> int:
	return mini(count(), int(data.cleared) + 1)

static func gate(mode: String) -> int:
	match mode:
		"endless": return 10
		"boss_rush": return 30
		_: return 0

static func rank(data: Dictionary, id: String) -> int:
	return clampi(int(data.upgrades.get(id, 0)), 0, int(RULES.upgrades[id].cap))

static func cost(id: String, current: int) -> int:
	var family: Dictionary = RULES.upgrades[id]
	var middle := maxi(0, current - 5)
	var late := maxi(0, current - 14)
	return roundi(float(family.base) * (1 + 0.17 * current + 0.032 * middle * middle + 0.085 * late * late))

static func next_price(data: Dictionary) -> int:
	var lowest := 2147483647
	for id: String in RULES.upgrades:
		var current := rank(data, id)
		var spec: Dictionary = RULES.upgrades[id]
		if current < int(spec.cap) and data.cleared >= int(spec.gate):
			lowest = mini(lowest, cost(id, current))
	return 0 if lowest == 2147483647 else lowest

static func contribution(id: String, current: int) -> float:
	return float(RULES.upgrades[id].step) * current

static func shield_half_arc_bonus(current: int) -> float:
	return 0.002*contribution("shield_array",current)

static func shield_rotation_bonus(current: int) -> float:
	return 0.034*contribution("shield_drive",current)

static func shield_recharge_bonus(current: int) -> float:
	return 0.07*contribution("shield_drive",current)

static func effect_text(id: String, current: int) -> String:
	var value := contribution(id,current)
	match id:
		"core_health": return "+%d HP" % roundi(value)
		"shield_array": return "+%s°" % String.num(rad_to_deg(2*shield_half_arc_bonus(current)),2)
		"shield_drive": return "+%s rad/s" % String.num(shield_rotation_bonus(current), 2)
		_: return "+%s%%" % String.num(value, 1)

static func weapon_slots(cleared: int) -> int:
	return 1 + int(cleared >= 10) + int(cleared >= 90)

static func module_slots(cleared: int) -> int:
	return 1 + int(cleared >= 30) + int(cleared >= 120)

static func settle(data: Dictionary, run: RunSession) -> Dictionary:
	var rules := RULES.rewards
	var credits := 0
	var first := 0
	var stars := 0
	var new_stars := 0
	var opened := ""
	if (run.elapsed >= float(rules.min_seconds) or run.boss_count>0) and run.field.impacts + run.kills >= 2:
		var rate := 1.0
		var boss_award := int(rules.boss)
		if run.mode.family == &"endless":
			rate = float(rules.endless_rate)
			credits += (run.sector - 1) * int(rules.sector)
		elif run.mode.family == &"boss_rush":
			rate = float(rules.rush_rate)
			boss_award = int(rules.rush_boss)
			credits += run.boss_count * int(rules.ladder)
		# Cap eligible time by recorded impacts and kills.
		var engaged_seconds := minf(run.elapsed, (run.field.impacts + run.kills) * 4.0)
		credits += floori(engaged_seconds * float(rules.active_per_second) * rate)
		credits += run.kills * int(rules.kill) + run.elite_count * int(rules.elite) + run.boss_count * boss_award
	if run.mode.family == &"campaign" and run.state == RunSession.State.WON and run.course.number <= next_level(data):
		var course := run.course
		var key := str(course.number)
		var prior := int(data.stars.get(key, 0))
		stars = course.fresh_stars(run)
		new_stars = maxi(0, stars - prior)
		data.stars[key] = maxi(prior, stars)
		credits += int(rules.win) + new_stars * int(rules.star)
		if prior == 0:
			first = int(rules.first) + (int(rules.world) if course.slot + 1 == RULES.itinerary.size() else 0)
			credits += first
			data.cleared = maxi(data.cleared, course.number)
			if course.number == 10: opened = "endless"
			elif course.number == 30: opened = "boss_rush"
			elif course.number == count(): opened = "career_mastery"
	credits += floori(credits * LoadoutStats.module_value("collector",run.station.stacks("collector"))/100.0)
	data.credits += credits
	return {"credits":credits,"first_credits":first,"stars":stars,"new_stars":new_stars,"unlocked":opened}
