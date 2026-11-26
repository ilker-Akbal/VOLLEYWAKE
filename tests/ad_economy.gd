extends SceneTree

const P4 := preload("res://tests/phase_four.gd")
const QA := "res://build/phase-8b/qa/"
const GAP := 4.0 # Assumed wall time per result/replay, reported separately from combat.

func _initialize() -> void:
	var routes: Array = JSON.parse_string(FileAccess.get_file_as_string(QA+"mode-routes.json"))
	var chain: Dictionary = routes.filter(func(r: Dictionary) -> bool: return r.mode=="chain_master")[0]
	var scenarios := {
		"early_loss":["classic",1,7.0,1,0,false,"standard"], "voluntary":["classic",1,3.0,1,0,false,"abandoned"],
		"beginner":["classic",5,23.0,2,0,false,"standard"], "regular":["classic",18,68.0,3,0,false,"standard"],
		"expert":["classic",50,111.0,5,1,true,"boss_destroyed"], "endless":["endless",150,300.0,15,2,false,"standard"],
		"chain_repeat":["chain_master",chain.catches,chain.seconds,chain.wave,0,true,"objective"]}
	var output := {}
	for id: String in scenarios:
		var f: Array = scenarios[id]
		var p := ProfileStore.new("")
		var paid := 0
		var first := 0
		for i: int in range(51):
			var r := P4.sample(p,f[0],f[1],f[5])
			r.elapsed = f[2]
			r.director.wave = f[3]-1
			r.sector = f[3]
			r.boss_count = f[4]
			r.end_reason = f[6]
			if id=="chain_repeat": r.reactions = r.mode.target
			var receipt := p.record(r)
			if receipt.is_empty(): quit(1); return
			if i==0: first=receipt.base
			else: paid+=int(receipt.base)
		var prior: int = MetaCatalog.quote(f[1],f[2],f[3]-1,f[4],MetaCatalog.MODES[f[0]],id=="chain_repeat").base
		output[id]={"seconds":f[2],"catches":f[1],"first_base":first,"mean_repeat_base":paid/50.0,
			"before_active":prior*60.0/f[2],"before_wall":prior*60.0/(f[2]+GAP),
			"after_active":paid*60.0/(50*f[2]),"after_wall":paid*60.0/(50*(f[2]+GAP))}
	var out := FileAccess.open(QA+"ad-economy.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"source":"synthetic; observed route for chain; wall overhead assumption","ui_seconds":GAP,"rows":output},"  "))
	out.close()
	var passed: bool = output.voluntary.mean_repeat_base==1 and output.chain_repeat.after_active<=20.1 and output.early_loss.first_base==output.early_loss.mean_repeat_base and output.regular.before_active==output.regular.after_active
	print("AD ECONOMY scenarios=7 passed=",passed)
	quit(0 if passed else 1)
