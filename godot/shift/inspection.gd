extends RefCounted
## Evidence is a set of witnessed measurements. Removing a suspect component
## too early makes the untouched reading unavailable until it is re-fitted.
enum Load { BAG_LEFT, BAG_RIGHT, EMPTY }
const BAG := 600
const STANDARD := 600
const BIAS := 40
var loadout := Load.BAG_LEFT
var collar := true
var private_visit: bool
var remaining: float
var observations := {}
var caught := false

func _init(unattended: bool, bonus: float):
	private_visit = unattended
	remaining = 16.0 + bonus
	observe()

func offset() -> int:
	var bias := BIAS if collar else 0
	match loadout:
		Load.BAG_LEFT: return STANDARD + bias - BAG
		Load.BAG_RIGHT: return BAG + bias - STANDARD
	return bias

func observe():
	observations[Vector2i(loadout, int(collar))] = offset()

func move(action: String):
	match action:
		"reverse":
			loadout = Load.BAG_RIGHT if loadout == Load.BAG_LEFT else Load.BAG_LEFT
		"unload":
			loadout = Load.BAG_LEFT if loadout == Load.EMPTY else Load.EMPTY
		"collar":
			if private_visit and loadout == Load.EMPTY:
				collar = not collar
	observe()

func reversed_bias() -> bool:
	return observations.get(Vector2i(Load.BAG_LEFT, 1)) == BIAS and observations.get(Vector2i(Load.BAG_RIGHT, 1)) == BIAS

func proved() -> bool:
	return reversed_bias() and observations.get(Vector2i(Load.EMPTY, 1)) == BIAS and observations.get(Vector2i(Load.EMPTY, 0)) == 0

func tick(delta: float) -> bool:
	if not private_visit or caught:
		return false
	remaining = maxf(0.0, remaining - delta)
	caught = remaining == 0.0
	return caught

func reading() -> String:
	var contents := ["Fruit     /     Standard", "Standard     /     Fruit", "Both pans empty"]
	var balance := "Level" if offset() == 0 else "Right pan  +%d g" % offset()
	return "%s\n%s" % [contents[loadout], balance]
