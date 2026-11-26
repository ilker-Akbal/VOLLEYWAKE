extends RefCounted

# Observes the live arena and uses the same hold, aim and release commands as a finger.
# It receives no extra ammunition, damage, health, XP or time.
static func play(run: RunSession, bank_units: int = 1) -> void:
	if run.state == RunSession.State.CHOOSING:
		run.select(0)
		return
	if not run.active():
		return
	var threat: EnergyBolt = null
	var eta := INF
	for bolt: EnergyBolt in run.field.hostile:
		if bolt.passed_shield:
			continue
		var arrival := (bolt.pos.length() - run.balance.shield_radius) / bolt.velocity.length()
		if arrival < eta:
			eta = arrival
			threat = bolt
	var target: OrbitEnemy = null
	var difference := INF
	for enemy: OrbitEnemy in run.director.enemies:
		if enemy.health <= 0:
			continue
		var angle := absf(angle_difference(run.shield.angle, enemy.pos.angle()))
		if run.shield.ammo.units >= 2 and run.loadout.rank_of(&"chain") > 0:
			for neighbor: OrbitEnemy in run.director.enemies:
				if neighbor != enemy and neighbor.health > 0 and neighbor.pos.distance_squared_to(enemy.pos) <= 220.0 * 220.0:
					angle -= 0.40
					break
		if angle < difference:
			difference = angle
			target = enemy
	var threshold := 1 if run.state == RunSession.State.TRAINING or run.director.wave == 4 else bank_units
	if threshold == 1 and run.loadout.rank_of(&"fusion") > 0 and run.director.enemies.size() >= 3:
		threshold = 4 if run.loadout.rank_of(&"fusion") == 1 else 3
	if target != null and run.shield.ammo.units >= threshold and (eta > run.balance.recovery + 0.18 or run.shield.ammo.units >= run.shield.ammo.capacity):
		_aim(run, target.pos)
		if absf(angle_difference(run.shield.angle, target.pos.angle())) < 0.035:
			run.handle(OrbitInput.Action.RELEASE, target.pos)
	elif threat != null:
		# Wait for the last safe beat, then place the shield like a fresh touch.
		if eta > run.balance.perfect_window * 0.75 and run.shield.ammo.units == 0:
			run.handle(OrbitInput.Action.CANCEL, threat.pos)
		else:
			_aim(run, threat.pos)
	elif target != null:
		_aim(run, target.pos)

static func _aim(run: RunSession, point: Vector2) -> void:
	run.handle(OrbitInput.Action.MOVE if run.shield.held else OrbitInput.Action.HOLD, point)
