extends Node3D
## A torsion-driven bailiff. The chain winds on the side that will be struck.
const Fight := preload("res://shift/ambush.gd")
var body := Node3D.new()
var shoulder := Node3D.new()
var rear := Node3D.new()
var chain := Node3D.new()
var mask := Node3D.new()
var eye: MeshInstance3D
var gear: MeshInstance3D
var core: MeshInstance3D
var light := OmniLight3D.new()
var lean := 0.0

func build(s):
	var dark: Material = s.patina
	var edge: Material = s.brass
	var gold: Material = s.trim
	var rust: Material = s.iron
	add_child(body)
	body.add_child(shoulder)
	body.add_child(rear)
	body.add_child(mask)
	shoulder.add_child(chain)
	# A bell-shaped breastplate over a ribbed column.
	s._peg(self,Vector3(0,0.29,0),0.29,0.58,dark,0.135)
	for i in 6:
		s._loop(self,Vector3(0,0.12+i*0.076,0),0.27-i*0.022,0.014,edge)
	s._peg(body,Vector3(0,0.25,0),0.16,0.46,dark,0.36).scale.z = 0.79
	for i in 7:
		s._loop(body,Vector3(0,i*0.045,0),0.157+i*0.019,0.011,edge).scale.z = 0.83
	for side in [-1,1]:
		s._bead(body,Vector3(side*0.352,0.395,0),0.147,dark)
		s._bead(body,Vector3(side*0.352,0.395,0.119),0.081,edge)
		s._loop(body,Vector3(side*0.352,0.395,0.124),0.098,0.006,gold).rotation.x = PI/2
		s._rod(body,Vector3(0,0.13,0.22),Vector3(side*0.295,0.445,0.15),0.03,edge)
		for j in 3:
			s._peg(body,Vector3(side*(0.21+0.048*j),0.475,0),0.04,0.32-0.041*j,edge,0.004)
	# The eye slit is a separate hot emitter behind the guard grille.
	mask.position = Vector3(0,0.545,0.081)
	s._bead(mask,Vector3.ZERO,0.164,dark).scale.y = 1.18
	s._peg(mask,Vector3(0,0.065,0),0.19,0.08,edge,0.14)
	s._loop(mask,Vector3(0,0.028,0),0.192,0.006,gold)
	s._peg(mask,Vector3(0,0.17,0),0.054,0.139,edge,0.005)
	var coal := StandardMaterial3D.new()
	coal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coal.albedo_color = Color("ff582b")
	eye = s._bead(mask,Vector3(0,0.004,0.139),0.105,coal)
	eye.scale = Vector3(1.14,0.14,0.27)
	for i in range(-4,5):
		s._rod(mask,Vector3(0.019*i,-0.022,0.145),Vector3(0.013*i,-0.118,0.125),0.006,edge)
	mask.add_child(light)
	light.position = Vector3(0,0.01,0.191)
	light.light_color = Color("ff320b")
	light.omni_range = 0.52
	light.light_energy = 0.092
	gear = s._loop(body,Vector3(0,0.257,0.243),0.142,0.025,edge)
	gear.rotation.x = PI/2
	for i in 16:
		s._peg(gear,Vector3(0.147,0,0).rotated(Vector3.UP,i*TAU/16),0.015,0.064,gold)
	core = s._bead(body,Vector3(0,0.257,0.252),0.103,s.Finish.memory())
	# Piston arm on the far side and a swinging weighted chain in front.
	s._rod(rear,Vector3(-0.352,0.395,0),Vector3(-0.49,0.074,0.12),0.07,rust)
	s._bead(rear,Vector3(-0.49,0.074,0.12),0.112,edge)
	s._rod(rear,Vector3(-0.49,0.074,0.12),Vector3(-0.4,-0.22,0.23),0.086,dark)
	shoulder.position = Vector3(0.352,0.395,0)
	s._rod(shoulder,Vector3.ZERO,Vector3(0,-0.25,0.265),0.077,rust)
	s._bead(shoulder,Vector3(0,-0.25,0.265),0.115,edge)
	chain.position = Vector3(0,-0.25,0.265)
	for i in 7:
		var link = s._loop(chain,Vector3(0,-0.06*i,0),0.035,0.009,edge if i%2 else gold)
		link.rotation.x = PI/2
		link.rotation.y = i*PI/2
		link.scale.z = 1.25
	s._bead(chain,Vector3(0,-0.51,0),0.132,rust)
	for y in [-0.55,-0.47]:
		s._loop(chain,Vector3(0,y,0),0.126,0.012,edge)
	for i in 8:
		var axis := Vector3(0.19,0,0).rotated(Vector3.UP,i*TAU/8)
		s._rod(chain,Vector3(0,-0.51,0),Vector3(0,-0.51,0)+axis,0.022,edge)

func pose(f: Fight, dt: float):
	var rise := clampf(f.t/Fight.WINDUP,0,1)
	var swing := smoothstep(0.0,Fight.SWEEP,f.t)
	var draw := 1.0
	var strike := 0.0
	var fall := 0.0
	match f.phase:
		"windup": draw = smoothstep(0.0,0.8,rise)
		"sweep": strike = swing
		"fall":
			fall = smoothstep(0,1.2,f.t)
			strike = 1.0
		_: strike = 1.0
	var t := f.t
	lean = lerpf(lean, f.dodge*0.29, 1.0-exp(-9*dt))
	body.position.y = 0.454 + sin(t*4.0)*0.009 - 0.26*fall
	body.position.z = 0.24*strike
	body.rotation.x = 0.28*strike+0.49*fall
	body.rotation.y = -0.24 + f.side*(0.51*draw-0.72*strike)
	mask.rotation.y = -body.rotation.y - 0.24
	mask.rotation.x = -0.09+fall*0.82
	gear.rotation.y = draw*1.8+strike*1.16
	rear.rotation.y = PI if f.side == -1 else 0.0
	shoulder.position.x = f.side*0.352
	shoulder.rotation.x = -draw*1.01 + strike*0.72
	shoulder.rotation.z = f.side*(draw*0.69-1.72*strike)
	chain.rotation.z = f.side*(0.16*sin(t*9)+draw*0.57+strike*0.4)
	chain.rotation.x = -draw*0.17-strike*1.05+fall*0.83
	light.light_energy = (0.042+0.07*draw)*(1.0-fall)
	eye.visible = fall < 0.35
