class_name CampaignLevel
extends RefCounted

var number: int
var world_index: int
var slot: int
var roster: Array
var world: Dictionary
var objective: String
var crowd: int
var groups: int
var quota: int
var target: int
var deadline: float
var spacing: float
var pressure: int
var speed: float
var budget: int
var boss_style: int
var draft_power: int

func _init(n: int, spec: CampaignSpec) -> void:
	number = n
	slot = (n - 1) % spec.itinerary.size()
	world_index = floori(float(n - 1) / spec.itinerary.size())
	world = spec.worlds[world_index]
	roster = world.deck
	for intro: Dictionary in spec.introductions:
		if n <= int(intro.last):
			roster = intro.deck
			break
	var band: Dictionary = spec.bands.back()
	for entry: Dictionary in spec.bands:
		if n <= int(entry.last):
			band = entry
			break
	objective = spec.itinerary[slot]
	crowd = int(band.crowd)
	groups = int(band.groups)
	quota = int(band.quota) + int(slot % 3 == 2)
	spacing = float(band.spacing)
	pressure = int(band.pressure)
	speed = float(band.speed)
	budget = int(band.budget)
	boss_style = (int(world.style) + floori(float(slot + 1) / 10) - 1) % 5 if n >= 20 else 0
	draft_power = (slot + int(world.motif) * 3) % StationController.CATALOG.weapons.size()
	match objective:
		"survive": target = int(band.hold) + (slot % 4) * 2
		"hits": target = 23 + pressure * 8 + slot % 3
		"elite","boss","final": target = 1
		"waves": target = groups
		_: target = groups * quota
	deadline = target + 8.0 if objective == "survive" else (83.0 if n <= 10 else minf(165.0, 109 + pressure * 10))

func survival_volleys() -> int:
	return ceili(target / 10.0)

func survival_mastery_kills() -> int:
	return ceili(target / 5.0)

func fresh_stars(run: RunSession) -> int:
	if run.state != RunSession.State.WON: return 0
	var clean := run.health * 4 >= run.balance.health * 3
	var accurate := run.field.impacts * 5 >= run.field.discharges * 3 and run.field.impacts > 0
	var quick := run.elapsed <= deadline * 0.76
	match objective:
		"survive": return 1 + int(clean) + int(run.kills >= survival_mastery_kills())
		"hits","mixed": return 1 + int(accurate) + int(run.criticals >= 3 + pressure)
		"elite","boss","final": return 1 + int(clean) + int(quick)
		_: return 1 + int(quick) + int(run.damage_taken == 0)

func mastery_text() -> String:
	match objective:
		"survive": return TranslationServer.translate("stars_survive") % survival_mastery_kills()
		"hits","mixed": return TranslationServer.translate("stars_hits") % (3+pressure)
		"elite","boss","final": return TranslationServer.translate("stars_boss") % floori(deadline*0.76)
		_: return TranslationServer.translate("stars_clear") % floori(deadline*0.76)
