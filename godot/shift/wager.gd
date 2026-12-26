extends RefCounted
## Each entry is a pair of adjacent slots or the two outer slots.
## Store the moves so a player can ask to see the exact same hand again.
const PAIRS := [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]
var start: int
var moves: Array[Vector2i] = []
var replayed := false

func _init(rng: RandomNumberGenerator, count := 5):
	start = rng.randi_range(0, 2)
	for i in count:
		var pair: Vector2i = PAIRS[rng.randi_range(0, 2)]
		while i > 0 and moves.back() == pair:
			pair = PAIRS[rng.randi_range(0, 2)]
		moves.append(pair)

func answer() -> int:
	var slot := start
	for pair in moves:
		if slot == pair.x:
			slot = pair.y
		elif slot == pair.y:
			slot = pair.x
	return slot
