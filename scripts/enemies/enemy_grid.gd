class_name EnemyGrid
extends RefCounted

const CELL := 112.0
const SIDE := 16
var buckets: Array[Array] = []

func _init() -> void:
	for i: int in SIDE * SIDE:
		buckets.append([])

func coordinate(value: float) -> int:
	return clampi(floori(value / CELL) + SIDE / 2, 0, SIDE - 1)

func move(enemy: OrbitEnemy) -> void:
	var cell := coordinate(enemy.pos.y) * SIDE + coordinate(enemy.pos.x)
	if cell == enemy.cell: return
	erase(enemy)
	buckets[cell].append(enemy)
	enemy.cell = cell

func erase(enemy: OrbitEnemy) -> void:
	if enemy.cell < 0: return
	buckets[enemy.cell].erase(enemy)
	enemy.cell = -1

func around(point: Vector2, radius: float, output: Array[OrbitEnemy]) -> void:
	output.clear()
	for y: int in range(coordinate(point.y - radius), coordinate(point.y + radius) + 1):
		for x: int in range(coordinate(point.x - radius), coordinate(point.x + radius) + 1):
			for enemy: OrbitEnemy in buckets[y * SIDE + x]:
				if enemy.health > 0: output.append(enemy)
