extends SceneTree

const BALANCE := preload("res://resources/balance/arcade.tres")
const PILOT := preload("res://tests/pilot.gd")
const LEGACY := ["core_cyan","core_solar","core_violet","core_emerald","core_crimson","core_arctic","shield_arc","shield_brass","shield_facet","shield_lattice","shield_orbit","shield_polar","trail_line","trail_twin","trail_dots","trail_ribbon"]
const TIERS := {"common":Vector2i(25,75),"rare":Vector2i(100,200),"epic":Vector2i(300,500),"legendary":Vector2i(750,1200),"mythic":Vector2i(1500,2500)}
var checks := 0
var failed := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("PREMIUM FAIL ",label)

func snapshot(core: String) -> String:
	var r := RunSession.new(BALANCE)
	r.selected_looks = MetaCatalog.DEFAULTS.duplicate()
	r.selected_looks.core=core
	r.start(72,false)
	for _i: int in range(2400):
		PILOT.play(r)
		r.tick(1.0/60)
	var state := [r.score,r.health,r.caught_count,r.perfect_catches,r.perfect_returns,r.return_hits,r.reactions,r.elapsed,r.shield.angle,r.shield.ammo.capacity,r.shield.ammo.contents,r.rng.state,r.field.hostile.size(),r.field.returned.size(),r.loadout.ranks,r.balance.shield_half_angle]
	for bolt: EnergyBolt in r.field.hostile: state.append(bolt.pos)
	return var_to_str(state)

func _initialize() -> void:
	call_deferred("exercise")

func exercise() -> void:
	var spec := MetaCatalog.RULES
	var ids := MetaCatalog.premium_ids()
	verify(spec.cosmetics.size()==30 and ids.size()==12,"16 originals, 12 costume themes, 2 exclusive items")
	for id: String in LEGACY: verify(spec.cosmetics.has(id),"Legacy identity "+id)
	var profile:=ProfileStore.new("")
	verify(profile.data.crystals==0 and profile.data.owned.has("core_cyan") and profile.data.owned.has("trail_line"),"Free starting items and balance")
	for id: String in ["core_starter","trail_starter"]:
		verify(not profile.owns(id) and profile.buy(id)=="locked_item" and not profile.equip(id),"Starter pack exclusive cannot be bought with local crystals "+id)
	var base_state:=snapshot("core_cyan")
	var atlas: Image=PremiumArt.SHEET.get_image()
	var tiles: Dictionary={}
	var tones: Dictionary={}
	var sound:=GameAudio.new()
	root.add_child(sound)
	for id: String in spec.cosmetics:
		if MetaCatalog.price(id)>0:
			var band: Vector2i=TIERS[MetaCatalog.rarity(id)]
			verify(MetaCatalog.price(id)>=band.x and MetaCatalog.price(id)<=band.y,"Price band "+id)
	var themed := ids.duplicate()
	themed.append("core_starter")
	for id: String in themed:
		var row:=MetaCatalog.theme(id)
		var tile:=atlas.get_region(Rect2i(0,128*row,128,128))
		var silhouette:=tile.duplicate() as Image
		# Remove color information before comparing geometry.
		for y: int in range(128):
			for x: int in range(128):
				var a:=silhouette.get_pixel(x,y).a
				silhouette.set_pixel(x,y,Color(a,a,a,1))
		var digest:=hash(silhouette.get_data())
		verify(not tiles.has(digest) and tile.get_used_rect().has_area(),"Distinct core silhouette "+id)
		tiles[digest]=id
		sound.set_theme(id)
		for key: StringName in PremiumArt.EVENTS:
			var sample: AudioStreamWAV=sound.costume_sounds[key]
			var pcm:=hash(sample.data) if sample!=null else 0
			verify(sample!=null and sample.get_length()>0.12 and not tones.has(pcm),"Original playable cue "+id+" "+String(key))
			tones[pcm]=true
		verify(snapshot(id)==base_state,"2400 identical seeded physics ticks "+id)
		var looks:=MetaCatalog.DEFAULTS.duplicate()
		looks.core=id
		verify(MetaCatalog.trail_theme(looks)==row,"Costume return trail "+id)
		looks.trail="trail_twin"
		verify(MetaCatalog.trail_theme(looks)==-1,"Deliberately selected legacy trail keeps precedence")
	sound.set_theme("core_cyan")
	verify(sound.costume_sounds.is_empty(),"Changing to legacy returns original sounds")
	sound.free()
	var fx:=ArenaFX.new()
	for quality: String in ["low","standard","high"]:
		for count: int in range(75):
			for key: StringName in PremiumArt.EVENTS: fx.theme_event(count%13,key,Vector2.ZERO,quality,true)
		verify(fx.theme_count==4 and fx.active.is_empty(),"Bounded presentation slots "+quality)
		fx.step(1.0)
		verify(not fx.has_theme_effect(),"Presentation slots expire "+quality)
	print("PREMIUM TESTS checks=%d failed=%d" % [checks,failed])
	quit(0 if failed==0 else 1)
