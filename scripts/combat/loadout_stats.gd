class_name LoadoutStats
extends RefCounted

const CATALOG: ArsenalSpec = preload("res://resources/balance/arsenal.tres")
const WARMUP := {"pulse":0.0,"gatling":0.07,"railgun":0.28,"missiles":0.34,"tesla":0.18,"plasma":0.38,"frost":0.12,"scatter":0.06,"beam":0.1,"drone_gun":0.46}
const OFFSETS := {"pulse":Vector2(56,0),"gatling":Vector2(48,-22),"railgun":Vector2(75,0),"missiles":Vector2(20,49),"plasma":Vector2(47,31),"frost":Vector2(42,-39),"scatter":Vector2(51,12),"beam":Vector2(58,-13)}

static func initial(tune: int) -> int:
	return 2 if tune >= 3 else 1

static func mount(id: String, aim: Vector2, phase: float, volley: int) -> Vector2:
	if id == "tesla": return Vector2.from_angle(phase*1.7)*88.0
	if id == "drone_gun": return Vector2.from_angle(-phase*1.3)*115.0
	var at: Vector2 = OFFSETS[id]
	if id == "missiles" and volley%2: at.y *= -1
	if id == "gatling": at.y += sin(volley*TAU/3)*5
	return aim*at.x + aim.orthogonal()*at.y

static func damage(id: String, rank: int, tune: int, permanent: Dictionary, mods: Dictionary) -> float:
	var scale := 1.0 + (rank-1)*0.24 + tune*0.055 + Career.contribution("weapon_damage",int(permanent.get("weapon_damage",0)))/100.0 + module_value("amplifier",int(mods.get("amplifier",0)))/100.0
	if id == "drone_gun": scale *= 1.0 + Career.contribution("drone_power",int(permanent.get("drone_power",0)))/100.0 + 0.10*int(mods.get("drone",0))
	return float(CATALOG.weapons[id].damage)*scale

static func interval(id: String, rank: int, permanent: Dictionary, mods: Dictionary) -> float:
	return float(CATALOG.weapons[id].interval)/(1.0 + Career.contribution("fire_rate",int(permanent.get("fire_rate",0)))/100.0 + module_value("booster",int(mods.get("booster",0)))/100.0 + (rank-1)*0.095)

static func targets(rank: int) -> int:
	return [3,5,6,7][clampi(rank-1,0,3)]

static func goal(id: String, rank: int) -> int:
	return maxi(2, int(CATALOG.modules[id].get("hits",0))-rank+1)

static func module_value(id: String, rank: int) -> float:
	if rank <= 0: return 0.0
	match id:
		"orbit_shield": return rank+1
		"barrier": return 12.0-1.5*rank
		"repair": return rank+1
		"blades": return 5+2*rank
		"drone": return 2+rank
		"amplifier": return 10*rank
		"booster": return 9*rank
		"critical": return 4.5*rank
		"cooling": return 0.8+0.24*rank
		"collector": return 4*rank
		"gravity_well","minefield","emp","interceptors","nanobots": return goal(id,rank)
		"reactive_armor": return (1.0-(0.63-0.035*rank))*100
		"armor_breaker","targeting": return float(CATALOG.modules[id].seconds)+0.5*(rank-1)
		"multi_shot","critical_reactor": return float(CATALOG.modules[id].cooldown)/(1.0+0.25*(rank-1))
	return 0.0

static func unit(id: String) -> String:
	match id:
		"orbit_shield","repair": return "stat_hp"
		"drone","blades": return "stat_damage"
		"gravity_well","minefield","emp","interceptors","nanobots": return "stat_hits"
		"barrier","multi_shot","critical_reactor": return "stat_interval"
		"armor_breaker","targeting": return "stat_duration"
		"cooling": return "stat_cooling"
	return "stat_percent"
