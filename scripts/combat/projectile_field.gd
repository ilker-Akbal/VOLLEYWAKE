class_name ProjectileField
extends RefCounted

signal caught(at: Vector2, kind: int)
signal breach(kind: int)
signal effect(key: StringName, at: Vector2, amount: int)

var hostile: Array[EnergyBolt] = []
var returned: Array[EnergyBolt] = []
var recycled: Array[EnergyBolt] = []
signal link(from: Vector2, to: Vector2)
var breach_from_overflow := false
var last_catch_age := INF
var pending_nova := 0.0
var balance: GameBalance

func _init(rules: GameBalance) -> void:
	balance = rules

func _take(origin: Vector2, velocity: Vector2, kind: int, damage: int) -> EnergyBolt:
	var bolt := EnergyBolt.new() if recycled.is_empty() else recycled.pop_back() as EnergyBolt
	bolt.reset(origin, velocity, kind, damage, balance.projectile_life)
	return bolt

func clear_hostile() -> void:
	recycled.append_array(hostile)
	hostile.clear()

func incoming(origin: Vector2, kind: int, speed_scale: float = 1.0) -> void:
	if hostile.size() < balance.hostile_limit:
		var bolt := _take(origin, -origin.normalized() * balance.inbound_speed[kind] * speed_scale, kind, balance.core_damage[kind])
		bolt.passed_shield = origin.length_squared() < balance.shield_radius * balance.shield_radius
		hostile.append(bolt)

func fire(shield: ShieldController, loadout: Loadout) -> bool:
	var ammo := shield.ammo
	if ammo.units == 0 or shield.cooldown > 0.0:
		return false
	var volley := loadout.configure(float(ammo.units) / ammo.capacity)
	volley.timely = last_catch_age <= balance.return_window
	var payload: Array[int] = ammo.contents.duplicate()
	var reserve := -1
	if ammo.units == ammo.capacity and loadout.extra_capacity() > 0 and payload.size() > 1:
		reserve = payload.pop_front()
	var units := ammo.units - (balance.costs[reserve] if reserve >= 0 else 0)
	var fused := volley.fuse_at > 0 and units >= volley.fuse_at
	var count := 1 if fused else payload.size()
	var fans := int(AmmoInventory.Energy.PRISM in payload) if fused else payload.count(AmmoInventory.Energy.PRISM)
	if returned.size() + count + fans * 2 + int(volley.echo_delay > 0) > balance.return_limit:
		return false
	var direction := Vector2.from_angle(shield.angle)
	var origin := direction * balance.shield_radius
	var sound := &"fire"
	for i: int in range(count):
		var energy := AmmoInventory.Energy.HEAVY if fused else payload[i]
		var power := balance.return_damage[energy]
		if fused:
			power = 0
			for item: int in payload:
				power += balance.return_damage[item]
		var spread := float(ceili(i / 2.0)) * balance.spread_step * (1 if i % 2 == 1 else -1)
		var bolt := _take(origin, direction.rotated(spread) * balance.outbound_speed[energy], energy, power)
		bolt.bounces = volley.bounces
		bolt.split_pierces = volley.split_pierces
		bolt.fused = fused
		bolt.pierces = volley.pierces if fused else 0
		bolt.charge = volley if volley.pulse > 0.0 else null
		bolt.native_pulse = energy == AmmoInventory.Energy.PULSE or (fused and AmmoInventory.Energy.PULSE in payload)
		if bolt.native_pulse:
			sound = &"pulse_fire"
		_register(bolt, volley)
		if energy == AmmoInventory.Energy.PRISM or (fused and AmmoInventory.Energy.PRISM in payload):
			sound = &"prism_fire"
			for side: float in [-1.0, 1.0]:
				var wing := _take(origin, bolt.velocity.rotated(side * balance.prism_angle), AmmoInventory.Energy.PRISM, 1)
				wing.primary = false
				wing.fan_axis = bolt.velocity.normalized()
				wing.shard = true
				wing.bounces = volley.bounces
				wing.shared_targets = bolt.shared_targets
				_register(wing, volley)
		if i == 0 and volley.echo_delay > 0.0:
			var echo := _take(origin, bolt.velocity, energy, maxi(1, floori(power * volley.echo_fraction)))
			echo.delay = volley.echo_delay
			echo.bounces = volley.bounces
			echo.primary = false
			echo.shard = true
			_register(echo, volley)
	effect.emit(&"fusion_fire" if fused else sound, origin, units)
	ammo.clear()
	if reserve >= 0:
		ammo.store(reserve)
	last_catch_age = INF
	shield.cooldown = balance.recovery
	return true

func _register(bolt: EnergyBolt, volley: Loadout.Volley) -> void:
	bolt.volley = volley
	volley.live += 1
	returned.append(bolt)

func unfinished_misses() -> int:
	var pending: Array[Loadout.Volley] = []
	for bolt: EnergyBolt in returned:
		if bolt.volley != null and bolt.volley.hits == 0 and not bolt.volley in pending:
			pending.append(bolt.volley)
	return pending.size()

func step_hostile(delta: float, shield: ShieldController) -> void:
	last_catch_age += delta
	for i: int in range(hostile.size() - 1, -1, -1):
		var bolt := hostile[i]
		bolt.previous = bolt.pos
		var end := bolt.pos + bolt.velocity * delta
		var spent := false
		if not bolt.passed_shield:
			var crossing := _crossing(bolt.pos, end, Vector2.ZERO, balance.shield_radius)
			if crossing >= 0.0:
				bolt.passed_shield = true
				var point := bolt.pos.lerp(end, crossing)
				if shield.covers(point):
					if shield.ammo.store(bolt.kind):
						spent = true
						last_catch_age = (1.0 - crossing) * delta
						caught.emit(point, bolt.kind)
					else:
						bolt.storage_rejected = true
						effect.emit(&"overflow", point, balance.costs[bolt.kind])
		if not spent and _crossing(bolt.pos, end, Vector2.ZERO, balance.core_radius) >= 0.0:
			spent = true
			breach_from_overflow = bolt.storage_rejected
			breach.emit(bolt.kind)
			breach_from_overflow = false
		bolt.pos = end
		bolt.life -= delta
		if spent or bolt.life <= 0.0:
			recycled.append(bolt)
			hostile.remove_at(i)

	if pending_nova > 0:
		clear_area(Vector2.ZERO, pending_nova)
		pending_nova = 0.0

func step_returned(delta: float, director: WaveDirector) -> void:
	# Only step the generation present at the start of this tick.
	for i: int in range(returned.size() - 1, -1, -1):
		var bolt := returned[i]
		if bolt.delay > 0:
			bolt.delay -= delta
			if bolt.delay <= 0:
				effect.emit(&"echo_fire", bolt.pos, 1)
			continue
		bolt.previous = bolt.pos
		bolt.life -= delta
		if bolt.life <= 0.0 or not _travel(bolt, delta, director):
			if bolt.volley != null:
				bolt.volley.live -= 1
				if bolt.volley.live == 0 and bolt.volley.hits == 0:
					effect.emit(&"missed_return", bolt.pos, 1)
			bolt.volley = null
			bolt.charge = null
			recycled.append(bolt)
			returned.remove_at(i)

func _travel(bolt: EnergyBolt, delta: float, director: WaveDirector) -> bool:
	var remaining := delta
	while remaining > 0.00001:
		var step := bolt.velocity * remaining
		var wall := GameBalance.ARENA
		var tx := _wall_fraction(bolt.pos.x, step.x, wall.position.x, wall.end.x)
		var ty := _wall_fraction(bolt.pos.y, step.y, wall.position.y, wall.end.y)
		var stop := minf(1.0, minf(tx, ty))
		var end := bolt.pos + step * stop
		if not _collide(bolt, end, director):
			return false
		bolt.pos = end
		if minf(tx, ty) > 1.0:
			return true
		if bolt.bounces <= 0:
			return false
		bolt.bounces -= 1
		bolt.fan_axis = Vector2.ZERO
		if tx <= ty + 0.00001:
			bolt.velocity.x *= -1.0
		if ty <= tx + 0.00001:
			bolt.velocity.y *= -1.0
		effect.emit(&"bounce", end, 1)
		remaining *= 1.0 - stop
	return true

func _wall_fraction(point: float, travel: float, low: float, high: float) -> float:
	if absf(travel) < 0.00001:
		return INF
	return maxf(0.0, ((high if travel > 0.0 else low) - point) / travel)

func _collide(bolt: EnergyBolt, end: Vector2, director: WaveDirector) -> bool:
	while true:
		var victim: OrbitEnemy = null
		var nearest := INF
		for enemy: OrbitEnemy in director.enemies:
			if enemy.health <= 0 or enemy.id in bolt.hit_ids or enemy.id in bolt.shared_targets:
				continue
			var reach := enemy.spec.hit_radius + (13.0 if bolt.fused else 5.0)
			if bolt.fan_axis != Vector2.ZERO:
				# The central lane belongs to the main lance, even on a large boss.
				var offset := enemy.pos - bolt.fan_origin
				if offset.dot(bolt.fan_axis) > 0 and absf(offset.cross(bolt.fan_axis)) <= reach:
					continue
			var fraction := _crossing(bolt.pos, end, enemy.pos, reach)
			if fraction >= 0.0 and fraction < nearest:
				nearest = fraction
				victim = enemy
		if victim == null:
			return true
		var impact := bolt.pos.lerp(end, nearest)
		bolt.hit_ids.append(victim.id)
		bolt.shared_targets.append(victim.id)
		var volley := bolt.volley
		if volley != null:
			volley.hits += 1
			if volley.hits == 1:
				if bolt.fused:
					effect.emit(&"fused_hit", bolt.pos, 1)
				effect.emit(&"return_hit", impact, 1)
			if bolt.primary and volley.timely and not volley.awarded:
				volley.awarded = true
				effect.emit(&"perfect_return", impact, 1)
		_strike(victim, bolt.damage, director, volley)
		var radius := balance.pulse_radius if bolt.native_pulse else 0.0
		var effect_key := &"pulse_impact"
		bolt.native_pulse = false
		if bolt.charge != null and bolt.charge.pulse > 0.0:
			radius = maxf(radius, bolt.charge.pulse)
			bolt.charge.pulse = 0.0
			effect_key = &"pulse"
		if radius > 0:
			_pulse(impact, radius, bolt.damage, victim.id, director, volley)
			effect.emit(effect_key, impact, roundi(radius))
		if bolt.primary and volley != null and volley.jump_range > 0:
			_jump(victim, bolt, director)
		if bolt.split_pierces >= 0:
			_split(impact, bolt)
			bolt.split_pierces = -1
		if bolt.pierces == 0:
			return false
		bolt.pierces -= 1
	return true

func _split(point: Vector2, source: EnergyBolt) -> void:
	for sign_value: float in [-1.0, 1.0]:
		if returned.size() >= balance.return_limit:
			break
		var child := _take(point, source.velocity.rotated(sign_value * 0.44), source.kind, maxi(1, ceili(source.damage * 0.5)))
		child.shard = true
		child.bounces = source.bounces
		child.pierces = source.split_pierces
		child.life = source.life
		child.hit_ids.assign(source.hit_ids)
		_register(child, source.volley)
	effect.emit(&"split", point, 2)

func _strike(enemy: OrbitEnemy, damage: int, director: WaveDirector, volley: Loadout.Volley) -> void:
	if enemy.health <= 0:
		return
	if volley != null:
		if volley.first_target < 0:
			volley.first_target = enemy.id
		elif enemy.id != volley.first_target and not volley.multi_hit:
			volley.multi_hit = true
			effect.emit(&"multi_hit", enemy.pos, 2)
	director.strike(enemy, damage)
	if enemy.health == 0 and volley != null:
		volley.deaths += 1
		if volley.deaths == 2:
			effect.emit(&"reaction", enemy.pos, 2)

func _jump(from: OrbitEnemy, bolt: EnergyBolt, director: WaveDirector) -> void:
	var nearest := bolt.volley.jump_range * bolt.volley.jump_range
	var next: OrbitEnemy = null
	for enemy: OrbitEnemy in director.enemies:
		var distance := enemy.pos.distance_squared_to(from.pos)
		if enemy != from and enemy.health > 0 and distance <= nearest:
			next = enemy
			nearest = distance
	if next != null:
		bolt.volley.jump_range = 0
		link.emit(from.pos, next.pos)
		effect.emit(&"jump", next.pos, 1)
		_strike(next, maxi(1, ceili(bolt.damage * 0.5)), director, bolt.volley)

func _pulse(point: Vector2, radius: float, damage: int, direct_id: int, director: WaveDirector, volley: Loadout.Volley) -> void:
	var radius_squared := radius * radius
	for enemy: OrbitEnemy in director.enemies:
		if enemy.id != direct_id and enemy.pos.distance_squared_to(point) <= radius_squared:
			_strike(enemy, maxi(1, ceili(damage * 0.5)), director, volley)
	clear_area(point, radius)

func clear_area(point: Vector2, radius: float) -> void:
	var radius_squared := radius * radius
	for i: int in range(hostile.size() - 1, -1, -1):
		if hostile[i].pos.distance_squared_to(point) <= radius_squared:
			recycled.append(hostile[i])
			hostile.remove_at(i)

static func _crossing(start: Vector2, end: Vector2, center: Vector2, radius: float) -> float:
	if start.distance_squared_to(center) <= radius * radius:
		return 0.0
	return Geometry2D.segment_intersects_circle(start, end, center, radius)
