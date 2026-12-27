extends Control
## The sight is hollow while aiming. Its outer track is the continuous hold.
const CENTRE := Vector2(640,360)
var focused := false
var progress := 0.0
var show_aim := true

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)

func update_aim(in_range: bool, fraction: float, active: bool):
	if focused == in_range and progress == fraction and show_aim == active: return
	focused = in_range
	progress = fraction
	show_aim = active
	queue_redraw()

func _shade(y: float, height: float):
	var ink := Color(0.012,0.021,0.035,0.82)
	var fade := Color(ink,0)
	draw_polygon(PackedVector2Array([Vector2(0,y),Vector2(1280,y),
			Vector2(1280,y+height),Vector2(0,y+height)]),PackedColorArray([ink,ink,fade,fade]))

func _draw():
	_shade(0,138)
	_shade(720,-140)
	var pearl := Color("ffe2af")
	draw_line(Vector2(228,38),Vector2(310,38),Color(pearl,0.65),1.4,true)
	draw_polyline(PackedVector2Array([Vector2(310,38),Vector2(315,33),Vector2(320,38),
			Vector2(315,43),Vector2(310,38)]),pearl,1.4,true)
	if not show_aim: return
	if focused:
		draw_arc(CENTRE,11,0,TAU,32,Color("071418"),4,true)
		draw_arc(CENTRE,11,0,TAU,32,Color("a6edfc"),2,true)
	else:
		draw_circle(CENTRE,3.6,Color("151817"),true,-1,true)
		draw_circle(CENTRE,2.1,Color("fff4dd"),true,-1,true)
	if progress > 0:
		draw_arc(CENTRE,18,-PI/2,TAU*progress-PI/2,48,Color("151817"),6,true)
		draw_arc(CENTRE,18,-PI/2,TAU*progress-PI/2,48,pearl,3.5,true)
