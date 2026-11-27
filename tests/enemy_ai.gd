extends SceneTree

const RULES := preload("res://resources/balance/arcade.tres")
const DT := 1.0/60.0
var checks := 0
var failures := 0
var hits: Array[float] = []
var volleys := 0
var shells := 0
var clock := 0.0

func _initialize() -> void: call_deferred("exercise")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("ENEMY FAIL ", description)

func director() -> WaveDirector:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4981
	var d := WaveDirector.new(RULES,rng)
	d.formation([],0,0,0,1,1,0)
	d.melee_attack.connect(on_melee)
	d.spawn_bolt.connect(on_shot)
	d.shell_fired.connect(on_shell)
	return d

func on_melee(_e: OrbitEnemy) -> void: hits.append(clock)
func on_shot(_p: Vector2,_kind: int,_speed: float,_damage: float) -> void: volleys+=1
func on_shell(_p: Vector2,_mark: Vector2,_damage: float) -> void: shells+=1

func advance(d: WaveDirector, seconds: float) -> void:
	for t: int in ceili(seconds / DT):
		clock += DT
		d.tick(DT)

func exercise() -> void:
	var d := director()
	var g := d.spawn(WaveDirector.GRUNT,Vector2.RIGHT*435)
	advance(d,3)
	check(g.radius<270 and hits.is_empty() and volleys==0,"grunt approaches before doing damage")
	advance(d,12)
	check(absf(g.radius-g.spec.reach)<2 and hits.size()>=3,"grunt holds a contact slot and repeats attacks")
	for i: int in range(1,hits.size()):
		check(hits[i]-hits[i-1]>=g.spec.cooldown,"contact damage respects cooldown")
	check(volleys==0,"melee family emits zero shots")
	d=director()
	var shooter := d.spawn(WaveDirector.SHOOTER,Vector2.RIGHT*445)
	advance(d,18)
	check(absf(shooter.radius-shooter.spec.reach)<2 and volleys>=2 and absf(shooter.angle)>0.1,"ranged standoff and timed reposition")
	d=director()
	var art := d.spawn(WaveDirector.ARTILLERY,Vector2.UP*430)
	advance(d,8)
	check(shells>0 and art.attacks>0,"artillery launches a telegraphed area shell")
	var field := ProjectileField.new(RULES)
	var station := StationController.new({},["pulse"],[],{},MetaCatalog.EQUIPMENT.sentinel)
	var breaches: Array[float]=[]
	field.breach.connect(func(power: float) -> void: breaches.append(power))
	field.incoming_shell(Vector2(310,0),Vector2(22,0),9)
	field.incoming_shell(Vector2(310,0),Vector2(105,0),9)
	for i: int in 140: field.step(DT,station,d)
	check(breaches.size()==1 and field.hostile.is_empty(),"blast footprint and one-time damage")
	d=director()
	var fresh := d.spawn(WaveDirector.BURST,Vector2.RIGHT*420)
	var frozen := d.spawn(WaveDirector.BURST,Vector2.LEFT*420)
	frozen.slow_left=4
	advance(d,1.7)
	check(frozen.radius>fresh.radius+60,"frost visibly slows melee approach")
	var berserker := d.spawn(WaveDirector.PULSE,Vector2.DOWN*425)
	var healthy := d.spawn(WaveDirector.PULSE,Vector2.UP*425)
	berserker.health=berserker.max_health*0.4
	advance(d,1.2)
	check(berserker.radius+27<healthy.radius,"wounded berserker accelerates")
	d=director()
	for i: int in 24: d.spawn(WaveDirector.GRUNT,Vector2.from_angle(i*0.11)*410)
	advance(d,18)
	var used := {}
	var closest := INF
	for a: OrbitEnemy in d.enemies:
		used[a.slot]=true
		for b: OrbitEnemy in d.enemies:
			if a!=b: closest=minf(closest,a.pos.distance_to(b.pos))
	check(used.size()==24 and closest>25,"crowd occupies distinct ring positions")
	check(d.enemies.size() < RULES.enemy_limit,"normal crowd stays within production budget")
	var old := d.enemies[0]
	var serial := old.id
	old.health=0
	advance(d,0.1)
	var replacement := d.spawn(WaveDirector.GRUNT,Vector2.UP*430)
	check(d.allocations==24 and replacement.id!=serial,"enemy pool reuses an object with a new generation")
	d=director()
	d.crowd = 5
	var summon := d.spawn(WaveDirector.SUMMONER,Vector2.RIGHT*318)
	advance(d,52)
	check(summon.summons==summon.spec.summon_limit and d.enemies.size()==1+summon.summons,"summoner obeys lifetime and wave budgets")
	d=director()
	var support := d.spawn(WaveDirector.SUPPORT,Vector2.RIGHT*280)
	var ally := d.spawn(WaveDirector.SHOOTER,Vector2(300,18))
	ally.health=2
	advance(d,2.3)
	check(support.attacks>0 and ally.health>2 and ally.buff>0,"support heals and buffs a nearby ally")
	d=director()
	var bomber := d.spawn(WaveDirector.BOMBER,Vector2.RIGHT*120)
	advance(d,1.1)
	check(bomber.state==OrbitEnemy.State.WINDUP and bomber.warning>0.6,"bomber gives a readable fuse")
	advance(d,2)
	check(d.enemies.is_empty(),"bomber detonates once")
	var r := RunSession.new(RULES)
	r.modules=["orbit_shield"]
	r.start(3,false)
	r.director.formation([],0,0,0,1,1,0)
	var attacker:=r.director.spawn(WaveDirector.GRUNT,Vector2.RIGHT*94)
	var durability:=r.station.shield_hp
	r._melee_attack(attacker)
	check(r.health==r.balance.health and r.station.shield_hp==durability-1 and attacker.state==OrbitEnemy.State.STUNNED,"shield blocks contact and interrupts attacker")
	var position:=attacker.radius
	r._melee_attack(attacker)
	check(attacker.health==attacker.max_health and attacker.radius==position,"shield inflicts zero damage and knockback cannot chain")
	r._melee_attack(attacker)
	check(r.health<r.balance.health,"depleted shield exposes the hull")
	d=director()
	var boss := d.spawn(WaveDirector.BOSS,Vector2.RIGHT*300)
	boss.weak_left=1
	d.strike(boss,400,false,false)
	check(boss.phase==1 and boss.guarded(),"health threshold activates escort defense")
	d.strike(boss.guard,400,false,false)
	check(boss.melee(),"uncovered second boss phase switches to melee")
	advance(d,6)
	check(boss.attacks>0 and boss.radius<145,"boss closes and strikes in melee phase")
	boss.weak_left=1
	d.strike(boss,400,false,false)
	if boss.guarded(): d.strike(boss.guard,400,false,false)
	boss.attacks=0
	check(boss.phase==2 and boss.melee(),"mixed phase includes close attack")
	boss.attacks=1
	check(not boss.melee(),"mixed phase alternates to ranged fire")
	# An escort can die mid-telegraph. A distant volley stays ranged until it actually finishes.
	var pivot := director()
	var captain := pivot.spawn(WaveDirector.BOSS,Vector2.RIGHT*WaveDirector.BOSS.reach)
	captain.phase=1
	captain.guard=pivot.spawn(WaveDirector.SHOOTER,Vector2.LEFT*350)
	captain.guard_id=captain.guard.id
	for i: int in 160:
		pivot.tick(DT)
		if captain.state==OrbitEnemy.State.WINDUP: break
	check(captain.state==OrbitEnemy.State.WINDUP and not captain.swing_melee,"boss commits to the ranged telegraph")
	var contact_count := hits.size()
	var shots_before := volleys
	pivot.strike(captain.guard,400,false,false)
	for i: int in 85: pivot.tick(DT)
	check(hits.size()==contact_count and volleys>shots_before,"losing escort cannot turn a distant volley into contact damage")
	var limited := director()
	for i: int in RULES.enemy_limit: limited.spawn(WaveDirector.SWARM,Vector2.from_angle(i)*435)
	check(limited.spawn(WaveDirector.SWARM,Vector2.RIGHT*438)==null,"production cap rejects excess enemies")
	var priority := director()
	var near := priority.spawn(WaveDirector.GRUNT,Vector2.LEFT*180)
	var sniper := priority.spawn(WaveDirector.SNIPER,Vector2.RIGHT*365)
	var st := StationController.new({},["pulse"],[],{},MetaCatalog.EQUIPMENT.sentinel)
	st.tick(DT,priority,field,priority.rng)
	check(near.health>0 and st.target==null and st.fired==0,"near threats advance without commanding idle weapons")
	st.input(OrbitInput.Action.HOLD,sniper.pos)
	st.tick(DT,priority,field,priority.rng)
	check(st.target==sniper,"manual focus can select a distant sniper")
	print("ENEMY AI checks=%d failed=%d"%[checks,failures])
	quit(1 if failures else 0)
