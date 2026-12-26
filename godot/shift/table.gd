extends Node3D
## First-person props. All interactions are in local metres.
const Finish := preload("res://shift/finishes.gd")
const Hand := preload("res://shift/memory_hand_rig.gd")
const Wager := preload("res://shift/wager.gd")
const ScaleTest := preload("res://shift/inspection.gd")
signal sound(effect: String)
signal settled
var brass := Finish.metal("916039", 0.31, 0.6)
var trim := Finish.metal("c8a472", 0.24, 0.62)
var patina := Finish.metal("1d2927", 0.35, 0.61)
var iron := Finish.metal("352b2b", 0.45, 0.55)
var red := Finish.wool("661925")
var lens := Camera3D.new()
var board := Node3D.new()
var cups: Array[Node3D] = []
var ball: Node3D
var animation: Tween
var beam: Node3D
var trays: Array[Node3D] = []
var collar: Node3D
var bag: Node3D
var standard: Node3D
var hand: Hand
var time := 0.0
var aim := Vector2.ZERO
var mode := ""
var sentinel
var fight
var impact := 0.0

func _ready():
	add_child(lens)
	add_child(board)
	lens.near = 0.01
	lens.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f0ded8")
	env.ambient_light_energy = 0.24
	lens.environment = env
	var key := DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees = Vector3(-48,-32,0)
	key.light_color = Color("ffdab0")
	key.light_energy = 0.69
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 4
	key.shadow_bias = 0.04
	key.shadow_normal_bias = 0.6
	_lamp(self, Vector3(0.92,0.65,-0.55), "9edfff", 0.78, 2.4)
	_lamp(self, Vector3(-0.52,0.54,0.56), "ffb470", 0.22, 1.9)
	hand = Hand.new()
	lens.add_child(hand)
	hand.hide()
	hand.gesture_completed.connect(func(action):
		if mode == "fight": return
		if action == &"deposit":
			ball.show()
			sound.emit("clink")
		settled.emit())
	hand.gesture_phase_changed.connect(func(phase):
		if phase == &"touch": sound.emit("glass"))

func _lamp(parent, at, tint, energy, radius):
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = at
	light.light_color = Color(tint)
	light.light_energy = energy
	light.omni_range = radius

func _part(parent, at, shape, material) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	parent.add_child(p)
	p.position = at
	p.mesh = shape
	p.material_override = material
	return p

func _peg(parent, at, radius, height, material, top := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.radial_segments = 48
	c.top_radius = radius if top < 0 else top
	c.bottom_radius = radius
	c.height = height
	return _part(parent, at, c, material)

func _loop(parent, at, r, thickness, material):
	var ring := TorusMesh.new()
	ring.inner_radius = r - thickness
	ring.outer_radius = r + thickness
	ring.rings = 64
	ring.ring_segments = 10
	return _part(parent, at, ring, material)

func _rod(parent, a: Vector3, b: Vector3, width: float, material):
	var rod := _peg(parent,(a+b)*0.5,width,a.distance_to(b),material)
	rod.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _bead(parent, at, r: float, material) -> MeshInstance3D:
	var bead := SphereMesh.new()
	bead.radius = r
	bead.height = 2*r
	return _part(parent,at,bead,material)

func _process(delta):
	time += delta
	if mode == "": return
	var mouse := get_viewport().get_mouse_position()
	var vp := Vector2(get_viewport().size)
	aim = aim.lerp((mouse / vp - Vector2(0.5,0.5)).clamp(Vector2(-0.5,-0.5),Vector2(0.5,0.5)), 1-exp(-delta*4))
	var angle := Vector3(aim.x*0.10, sin(time*1.6)*0.006 - aim.y*0.05,0)
	var scale_view := mode == "scales"
	if mode == "fight":
		sentinel.pose(fight,delta)
		impact = maxf(0,impact-delta*2.8)
		lens.position = Vector3(sentinel.lean,0.76,1.76)+Vector3(0,sin(time*65)*impact*0.06,0)
		lens.look_at(Vector3(0,0.625,0))
	elif mode == "hand":
		lens.position = Vector3(0,0.93,1.22) + angle
		lens.look_at(Vector3(0,0.25,0))
	else:
		lens.position = (Vector3(0,0.92,1.94) if scale_view else Vector3(0,1.33,1.58)) + angle
		lens.look_at(Vector3(0,0.39 if scale_view else 0.145,0))

func clear():
	if animation and animation.is_valid(): animation.kill()
	hand.reset_pose()
	hand.hide()
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	mode = ""
	trays.clear()
	cups.clear()

func _prepare(kind: String):
	clear()
	mode = kind
	lens.fov = 48 if kind == "hand" else 40
	board.position = Vector3(0.39,0,0) if kind != "hand" else Vector3.ZERO
	_process(0)
	_peg(board,Vector3(0,-0.11,0),1.07,0.16,iron,1.1)
	_peg(board,Vector3(0,-0.024,0),1.1,0.028,brass)
	_peg(board,Vector3(0,-0.008,0),1.06,0.015,Finish.metal("14282a",0.94,0.04))
	_loop(board,Vector3.ZERO,1.078,0.022,patina)
	for r in [0.866,0.875,0.956,1.039]:
		_loop(board, Vector3.ZERO,r,0.003,brass)
	for i in 48:
		_rod(board, Vector3(0.897,0,0).rotated(Vector3.UP,TAU*i/48), Vector3(0.94 if i%4==0 else 0.914,0,0).rotated(Vector3.UP,TAU*i/48),0.003,trim)

func _slot(index: int) -> Vector3:
	return Vector3((index-1)*0.48,0,0)

func _cup(index: int):
	var cup := Node3D.new()
	board.add_child(cup)
	cups.append(cup)
	cup.position = _slot(index)
	_peg(cup,Vector3(0,0.145,0),0.145,0.29,brass,0.108)
	for y in [0.014,0.036,0.067,0.222,0.252,0.279]:
		_loop(cup,Vector3(0,y,0),0.146-0.127*y,0.009 if y<0.02 or y>0.27 else 0.004, trim)
	_peg(cup,Vector3(0,0.145,0),0.138,0.144,patina,0.119)
	for i in 12:
		var inset := _bead(cup,Vector3(0,0.145,0.127).rotated(Vector3.UP,i*TAU/12),0.015,brass)
		inset.scale.y = 2.4
	_peg(cup,Vector3(0,0.291,0),0.085,0.008,patina)
	_loop(cup,Vector3(0,0.297,0),0.056,0.004,trim)
	_bead(cup,Vector3(0,0.29,0),0.035,brass).scale.y = 0.56
	for r in [0.176,0.185]:
		_loop(board,_slot(index),r,0.002,brass)

func shuffle(deal: Wager):
	_prepare("cups")
	for i in 3: _cup(i)
	ball = _bead(board,_slot(deal.start)+Vector3.UP*0.067,0.067,Finish.memory())
	_lamp(ball,Vector3(0,0.07,0),"ffb229",0.07,0.34)
	cups[deal.start].position.y = 0.34
	animation = create_tween().set_trans(Tween.TRANS_SINE)
	animation.tween_interval(1.65)
	animation.tween_property(cups[deal.start],"position:y",0.0,0.4)
	animation.tween_callback(ball.hide)
	animation.tween_callback(sound.emit.bind("clink"))
	animation.tween_interval(0.28)
	for pair in deal.moves:
		var duration := 0.73 if pair.y-pair.x == 2 else 0.57
		animation.tween_method(_pass_cups.bind(pair),0.0,1.0,duration*(1.95 if deal.replayed else 1.0))
		animation.tween_callback(_trade.bind(pair))
		animation.tween_interval(0.14)
	animation.tween_callback(settled.emit)

func _pass_cups(t: float, pair: Vector2i):
	# Outer cups must both clear the stationary middle cup.
	var depth := 0.355 if pair.y-pair.x == 2 else 0.183
	_slide(cups[pair.x],_slot(pair.x),_slot(pair.y),t,depth)
	_slide(cups[pair.y],_slot(pair.y),_slot(pair.x),t,-depth)

func _slide(cup, a: Vector3, b: Vector3, t: float, depth: float):
	cup.position = a.lerp(b,t)+Vector3.BACK*depth*sin(PI*t)

func _trade(pair: Vector2i):
	var first := cups[pair.x]
	cups[pair.x] = cups[pair.y]
	cups[pair.y] = first
	sound.emit("slide")

func cup_at(point: Vector2) -> int:
	for i in cups.size():
		var centre := lens.unproject_position(cups[i].global_position+Vector3.UP*0.146)
		if point.distance_to(centre) < 97: return i
	return -1

func reveal(pick: int, actual: int):
	ball.position = _slot(actual)+Vector3.UP*0.067
	ball.show()
	animation = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.tween_property(cups[pick],"position:y",0.35,0.4)
	if actual != pick:
		animation.tween_interval(0.36)
		animation.tween_property(cups[actual],"position:y",0.35,0.4)
	animation.tween_callback(sound.emit.bind("glass"))
	animation.tween_callback(settled.emit)

func scales(test: ScaleTest):
	_prepare("scales")
	_peg(board,Vector3(0,0.038,0),0.224,0.076,patina,0.184)
	_loop(board,Vector3(0,0.03,0),0.207,0.011,trim)
	_peg(board,Vector3(0,0.375,0),0.053,0.6,brass,0.031)
	for y in [0.088,0.16,0.59,0.67]:
		_peg(board,Vector3(0,y,0),0.071,0.034,patina)
		_loop(board,Vector3(0,y+0.016,0),0.07,0.006,trim)
	beam = Node3D.new()
	board.add_child(beam)
	beam.position = Vector3(0,0.684,0.058)
	_rod(beam,Vector3(-0.5,0,0),Vector3(0.5,0,0),0.023,brass)
	_rod(beam,Vector3(-0.5,0,0),Vector3(0,0.07,0),0.01,trim)
	_rod(beam,Vector3(0,0.07,0),Vector3(0.5,0,0),0.01,trim)
	_loop(board,Vector3(0,0.684,0.1),0.174,0.016,patina).rotation.x = PI/2
	for i in range(-6,7):
		var ray := Vector3.UP.rotated(Vector3.FORWARD,i*0.16)
		_rod(board,Vector3(0,0.684,0.115)+ray*0.146,Vector3(0,0.684,0.115)+ray*0.186,0.004,trim)
	_bead(beam,Vector3(0,0,0.085),0.05,patina)
	_peg(beam,Vector3(0,0.091,0.115),0.016,0.193,trim,0.001)
	for side in [-1,1]:
		var tray := Node3D.new()
		beam.add_child(tray)
		trays.append(tray)
		tray.position = Vector3(0.49*side,0,0)
		_bead(tray,Vector3.ZERO,0.036,trim)
		_loop(tray,Vector3(0,-0.04,0),0.027,0.006,brass).rotation.x = PI/2
		for j in 3:
			_rod(tray,Vector3(0,-0.066,0),Vector3(0,-0.425,-0.211).rotated(Vector3.UP,TAU*j/3),0.0045,trim)
		_peg(tray,Vector3(0,-0.449,0),0.14,0.05,brass,0.214)
		_loop(tray,Vector3(0,-0.424,0),0.212,0.007,trim)
	collar = _peg(trays[1],Vector3(0,-0.099,0),0.057,0.048,iron)
	_loop(collar,Vector3.ZERO,0.058,0.008,trim)
	bag = Node3D.new()
	board.add_child(bag)
	_bead(bag,Vector3(0,0.089,0),0.115,red).scale.y = 0.93
	_peg(bag,Vector3(0,0.196,0),0.019,0.07,red,0.064)
	_loop(bag,Vector3(0,0.186,0),0.044,0.009,brass)
	_bead(bag,Vector3(0,0.126,0.105),0.032,brass).scale.z = 0.4
	standard = _peg(board,Vector3.ZERO,0.088,0.145,patina,0.07)
	_loop(standard,Vector3(0,-0.05,0),0.089,0.006,trim)
	_loop(standard,Vector3(0,0.044,0),0.076,0.005,trim)
	_bead(standard,Vector3(0,0.095,0),0.04,brass)
	set_scale_reading(test,false)

func set_scale_reading(test: ScaleTest, animate := true):
	if animation and animation.is_valid(): animation.kill()
	var empty := test.loadout == ScaleTest.Load.EMPTY
	var bag_left := test.loadout == ScaleTest.Load.BAG_LEFT
	var target := -0.158 * test.offset()/ScaleTest.BIAS
	bag.reparent(board if empty else trays[0 if bag_left else 1],false)
	standard.reparent(board if empty else trays[1 if bag_left else 0],false)
	bag.position = Vector3(-0.36,0,0.45) if empty else Vector3(0,-0.424,0)
	standard.position = Vector3(0.36,0.074,0.45) if empty else Vector3(0,-0.351,0)
	collar.reparent(trays[1] if test.collar else board,false)
	collar.position = Vector3(0,-0.099,0) if test.collar else Vector3(0.6,0.027,0.36)
	if not animate:
		_tilt(target)
		return
	sound.emit("clink")
	animation = create_tween()
	animation.tween_method(_oscillate.bind(beam.rotation.z,target),0.0,1.0,0.78)

func _tilt(angle: float):
	beam.rotation.z = angle
	for tray in trays:
		tray.rotation.z = -angle

func _oscillate(t: float, start: float, finish: float):
	_tilt(finish + (1-t)*(1-t)*((start-finish)*cos(12*t)+0.076*sin(12*t)))

func take_memory():
	_prepare("hand")
	_peg(board,Vector3(0,0.12,0),0.31,0.24,patina,0.23)
	for h in [0.07,0.09,0.22]:
		_loop(board,Vector3(0,h,0),0.31-h/3,0.01,brass)
	_loop(board,Vector3(0,0.247,0),0.16,0.016,trim)
	ball = _bead(board,Vector3(0,0.326,0),0.08,Finish.memory())
	_lamp(ball,Vector3(0,0.056,0),"ffa025",0.09,0.54)
	hand.show()
	hand.play_extraction(ball)

func deposit():
	hand.play_deposit(board.to_global(ball.position))

func confront(encounter):
	clear()
	mode = "fight"
	fight = encounter
	lens.fov = 55
	board.position = Vector3(0.45,0,0)
	sentinel = preload("res://shift/construct.gd").new()
	board.add_child(sentinel)
	sentinel.build(self)
	_process(0.0)

func unmake():
	hand.show()
	hand.play_extraction(sentinel.core)
