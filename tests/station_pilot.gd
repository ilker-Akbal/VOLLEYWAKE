extends RefCounted

# Uses player input and the visible enemy/shot field. It cannot alter simulation state.
static func play(r: RunSession, strategy: String = "priority") -> void:
	if r.state==RunSession.State.CHOOSING:
		var preference := ["gatling","railgun","tesla","plasma","amplifier","barrier","repair","booster","chain","orbit_shield"]
		for id: String in preference:
			var index := r.choices.find(id)
			if index>=0:
				r.select(index)
				return
		r.select(0)
		return
	if not r.active() or strategy=="idle": return
	var target: OrbitEnemy
	var best := -INF
	for e: OrbitEnemy in r.director.enemies:
		if e.health<=0: continue
		var urgency := (500-e.radius)*0.015 + (3 if e.warning>0 else 0) + (2 if e.weak_left>0 else 0) + (1 if e.spec==WaveDirector.SNIPER else 0)
		if e.spec in [WaveDirector.BOMBER,WaveDirector.SUPPORT,WaveDirector.SUMMONER]: urgency+=1.5
		if e==r.station.target: urgency+=1.2
		if e.spec.boss and e.guarded(): urgency-=10
		if urgency>best:
			best=urgency
			target=e
	for b: EnergyBolt in r.field.hostile:
		if b.pos.length()<230 and r.station.point_defense<=0:
			r.handle(OrbitInput.Action.MOVE,b.pos)
			return
	if target!=null: r.handle(OrbitInput.Action.HOLD,target.pos)
