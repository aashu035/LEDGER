extends "res://shift/vault_sight.gd"
const GOLD := Color("ffcf82")
const ICE := Color("84efff")
const HOT := Color("ff6439")
const INK := Color("0a141c")
var active := true
var room
var target := -1

func read_duel(scene, aim: int):
	room = scene
	target = aim
	queue_redraw()

func _bar(a: Vector2, b: Vector2, color: Color):
	draw_line(a,b,INK,7,true)
	draw_line(a,b,color,3,true)

func _draw():
	super._draw()
	if not active or not show_aim or room == null: return
	var flock = room.flock
	for i in 3:
		var p := Vector2(1130+i*38,43)
		_bar(p,p+Vector2(30,-6),HOT if i < 3-room.fight.wounds else Color.DIM_GRAY)
		if flock.plates[i] <= 0: continue
		var pos: Vector3 = flock.birds[i].global_position
		var point: Vector2 = room.lens.unproject_position(pos)
		if room.lens.is_position_behind(pos): point = CENTRE-(point-CENTRE)*100
		var marker := point.clamp(Vector2(32,104),Vector2(1248,556))
		var tint := HOT if i == flock.shooter else (ICE if i == target else GOLD)
		if marker != point:
			draw_circle(marker,6,INK)
			draw_circle(marker,4,tint)
			continue
		for j in flock.plates[i]:
			p = marker+Vector2(-17+j*12,44)
			_bar(p,p+Vector2(9,0),tint)
	if flock.remaining:
		for i in 5:
			var p := Vector2(1128+i*22,68)
			_bar(p,p+Vector2(16,0),GOLD if i < room.volley else Color.DIM_GRAY)
	for i in 2:
		var a := PI*i-0.48
		var ready: float = 1.0-(room.guard_time/room.GUARD_DELAY if i == 0 else room.step_time/room.STEP_DELAY)
		draw_arc(CENTRE,28,a,a+0.96,20,INK,5,true)
		draw_arc(CENTRE,28,a,a+ready*0.96,20,ICE if i == 0 else GOLD,2,true)
	if room._guarding() or room.flash > 0 or flock.incoming(room.lens.global_position):
		draw_arc(CENTRE,37,0,TAU,48,ICE if room._guarding() or room.flash > 0 else HOT,3,true)
