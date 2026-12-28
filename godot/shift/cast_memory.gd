extends RefCounted
## One encounter, no recording to disk. Remember distance-spaced positions
## so waiting at a pillar cannot erase the approach. Never track camera input.
const RADIUS := 1.32
const STRIDE := 0.35
const LIMIT := 24
var path := PackedVector3Array()
var last_pillar := -1
var pending := false
var active := false

func track(at: Vector3):
	if active or pending: return
	if path.is_empty() or path[-1].distance_to(at) >= STRIDE:
		if path.size() == LIMIT: path.remove_at(0)
		path.append(at)

func block(pillar: int, at: Vector3):
	track(at)
	pending = pillar >= 0 and last_pillar == pillar
	last_pillar = pillar
	if pending:
		path[-1] = at

func on_windup():
	active = pending
	pending = false

func target() -> Vector3:
	return path[-1]

func replay(t: float) -> Vector3:
	var cursor := clampf(t,0.0,1.0)*(path.size()-1)
	var i := floori(cursor)
	return path[i].lerp(path[mini(i+1,path.size()-1)],cursor-i)

func threatens(at: Vector3) -> bool:
	return active and at.distance_squared_to(target()) <= RADIUS*RADIUS

func clear():
	active = false
	pending = false
	last_pillar = -1
	path.clear()
