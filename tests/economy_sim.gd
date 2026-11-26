extends SceneTree

const BASE: GameBalance = preload("res://resources/balance/arcade.tres")
# Mode, catches, seconds, final stage, bosses, victory, perfect catches, perfect returns.
const CASES := {
	"early_loss":["classic",1,7,1,0,false,0,0],
	"beginner":["classic",5,23,2,0,false,1,0],
	"regular":["classic",18,68,3,0,false,4,2],
	"expert":["classic",50,111,5,1,true,12,7],
	"long_endless":["endless",150,300,15,2,false,18,10],
	"trial_specialist":["heavy_rain",8,25,1,0,true,2,2]}
const POINTS := [1,5,10,20,50,100]

func _initialize() -> void:
	var report := {"source":"SENTETIK","spending":"no purchases; affordability per item separately","scenarios":{}}
	var products: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/store/products.json"))
	report["packs"] = {}
	for product: String in products:
		if products[product].kind != "consumable": continue
		var amount: int = products[product].crystals
		var tiers := {}
		for id: String in MetaCatalog.RULES.cosmetics:
			var price := MetaCatalog.price(id)
			if price <= 0 or price > amount: continue
			var tier := MetaCatalog.rarity(id)
			if not tiers.has(tier): tiers[tier]=[]
			tiers[tier].append(id)
		report.packs[product]={"crystals":amount,"individually_affordable":tiers}
	for name: String in CASES:
		var p := ProfileStore.new("")
		var checkpoints := {}
		var first_affordable := {}
		for index: int in range(1,101):
			var facts: Array = CASES[name]
			var r := RunSession.new(BASE)
			r.mode=MetaCatalog.MODES[facts[0]]
			r.start(index,false)
			p.register_run(r.run_id)
			r.caught_count=facts[1]
			r.elapsed=facts[2]
			if r.mode.family==&"classic": r.director.wave=facts[3]-1
			else: r.sector=facts[3]
			r.boss_count=facts[4]
			if r.boss_count>0: r.boss_kinds.append("warden" if index%2 else "architect")
			r.state=RunSession.State.WON if facts[5] else RunSession.State.LOST
			r.end_reason=&"objective" if facts[5] else &"standard"
			r.perfect_catches=facts[6]
			r.perfect_returns=facts[7]
			r.heavy_catches=r.caught_count if r.mode.id==&"heavy_rain" else floori(r.caught_count/5.0)
			r.return_hits=floori(r.caught_count/2.0)
			r.peak_combo=mini(r.caught_count,20)
			r.filled=r.caught_count>=18
			r.damage_taken=1
			var reward := p.record(r)
			if reward.is_empty():
				push_error("Missing scenario transaction"); quit(1); return
			var affordable: Array[String] = []
			for id: String in MetaCatalog.RULES.cosmetics:
				var price := MetaCatalog.price(id)
				if price > 0 and price <= int(p.data.crystals):
					affordable.append(id)
					if not first_affordable.has(id): first_affordable[id] = index
			if index in POINTS:
				checkpoints[str(index)]={"crystals":p.data.crystals,"affordable":affordable,"owned":p.data.owned.duplicate(),"achievements":p.data.achieved.size()}
		report.scenarios[name]={"inputs":CASES[name],"checkpoints":checkpoints,"first_affordable":first_affordable}
	var output := ProjectSettings.globalize_path("res://build/phase-8a/qa/economy.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file:=FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("ECONOMY source=SENTETIK scenarios=6 checkpoints=36 ")
	quit()
