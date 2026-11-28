extends RefCounted

# Version one has stable positions. Only offline career progression has a place in this format.
const GEAR := ["pulse","gatling","railgun","missiles","tesla","plasma","frost","scatter","beam","drone_gun",
	"amplifier","armor_breaker","barrier","blades","booster","collector","cooling","critical","critical_reactor",
	"drone","emp","gravity_well","interceptors","minefield","multi_shot","nanobots","orbit_shield","reactive_armor","repair","targeting"]
const UPGRADES := ["core_health","critical_power","crystal_gain","drone_power","fire_rate","shield_array","shield_drive","weapon_damage"]
const DIGITS := "0123456789ABCDEFGHIJKLMNOPQRSTU"

static func snapshot(data: Dictionary) -> Dictionary:
	var stars := ""
	for n: int in range(1, Career.count()+1):
		var rank := clampi(int(data.stars.get(str(n),0)),0,3)
		if rank == 0: break
		stars += str(rank)
	var gear := ""
	for id: String in GEAR:
		gear += str(1+clampi(int(data.tuning.get(id,0)),0,3)) if id in data.gear else "0"
	var upgrades := ""
	for id: String in UPGRADES:
		upgrades += DIGITS[clampi(Career.rank(data,id),0,Career.RULES.upgrades[id].cap)]
	return {"stars":stars,"gear":gear,"upgrades":upgrades}

static func decode(fields: Dictionary) -> Dictionary:
	if fields.size()!=5 or fields.get("schema")!={"integerValue":"1"}: return {}
	var result := {}
	for key: String in ["stars","gear","upgrades"]:
		var field: Variant = fields.get(key)
		if not field is Dictionary or not field.get("stringValue") is String: return {}
		result[key] = field.stringValue
	var stars: String = result.stars
	var gear: String = result.gear
	var upgrades: String = result.upgrades
	if stars.length()>300 or gear.length()!=GEAR.size() or upgrades.length()!=UPGRADES.size(): return {}
	for digit: String in stars:
		if digit not in "123": return {}
	for digit: String in gear:
		if digit not in "01234": return {}
	for i: int in UPGRADES.size():
		var rank := DIGITS.find(upgrades[i])
		if rank<0 or rank>int(Career.RULES.upgrades[UPGRADES[i]].cap): return {}
	var revision: Variant = fields.get("revision")
	if not revision is Dictionary or not revision.get("integerValue") is String: return {}
	var value: String = revision.integerValue
	if not value.is_valid_int() or value.to_int()<1 or value.to_int()>2147483647: return {}
	return result

static func fields(state: Dictionary, revision: int) -> Dictionary:
	var encoded := {"schema":{"integerValue":"1"},"revision":{"integerValue":str(revision)}}
	for key: String in ["stars","gear","upgrades"]:
		encoded[key]={"stringValue":state[key]}
	return encoded

static func merge_into(data: Dictionary, state: Dictionary) -> void:
	for i: int in state.stars.length():
		var key := str(i+1)
		data.stars[key] = maxi(int(data.stars.get(key,0)),int(state.stars[i]))
	data.cleared = data.stars.size()
	for i: int in GEAR.size():
		var rank := int(state.gear[i])
		if rank==0: continue
		var id: String = GEAR[i]
		if id not in data.gear: data.gear.append(id)
		data.tuning[id] = maxi(int(data.tuning.get(id,0)),rank-1)
	for i: int in UPGRADES.size():
		var id: String = UPGRADES[i]
		data.upgrades[id] = maxi(Career.rank(data,id),DIGITS.find(state.upgrades[i]))
