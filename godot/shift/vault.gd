extends "res://shift/table.gd"
## Independent training room, in metres. No district assets or persistent state.
const RADIUS := 3.65
const WELL := Vector3(1.65,1.39,-6.35)
const COVER := 2
var gate := StaticBody3D.new()
var stone := Finish.metal("49555a",0.73,0.09)
var slate := Finish.metal("202d36",0.46,0.17)
var glass := ShaderMaterial.new()
var tile := Finish.metal("303c44",0.34,0.23)
var window := _lit("b1dfeb")
var fire := _lit("ffd9a1")
var alarm := _lit("e0532b")
var border: MeshInstance3D
var pulse_ring: MeshInstance3D
var socket: MeshInstance3D
var clock_hand := Node3D.new()

func _lit(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(hex)
	return m

func _box(parent: Node3D, at: Vector3, size: Vector3, mat):
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent,at,mesh,mat)

func _solid(parent: PhysicsBody3D, at: Vector3, size: Vector3):
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	c.shape = shape
	parent.add_child(c)
	c.position = at

func _wall(at: Vector3, size: Vector3):
	_box(board,at,size,stone)
	_solid($Masonry,at,size)

func _column(x: float, z: float):
	var centre := Vector3(x,0,z)
	var c := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.height = 6.0
	shape.radius = 0.5
	c.shape = shape
	$Masonry.add_child(c)
	c.position = centre + Vector3.UP*3.0
	_peg(board,centre+Vector3.UP*3,0.5,6,patina)
	for y in [0.0,5.8]:
		_peg(board,centre+Vector3.UP*(y+0.10),0.60,0.20,iron)
	for i in 12:
		var v := Vector3.BACK.rotated(Vector3.UP,i*TAU/12)
		_box(board,centre+Vector3.UP*3+v*0.50,Vector3(0.09,5.4,0.045),brass).rotation.y = i*TAU/12
	for y in [0.23,0.36,1.01,1.05,4.95,5.69]:
		_loop(board,centre+Vector3.UP*y,0.515,0.03,trim)

func _gallery(side: int):
	_wall(Vector3(side*5.62,3,0),Vector3(0.3,6,16))
	for i in range(-2,3):
		var at := Vector3(side*5.43,3,i*3.0)
		_box(board,at,Vector3(0.07,4.1,2.33),glass)
		for j in range(-2,3):
			_box(board,at+Vector3(-side*0.08,0,j*0.55),Vector3(0.11,4.16,0.074),iron)
		for h in [-2.1,-1.3,0.2,1.75,2.1]:
			_box(board,at+Vector3(-side*0.13,h,0),Vector3(0.16,0.1,2.48),brass)
		_loop(board,at+Vector3(-side*0.14,0.91,0),0.69,0.06,iron).rotation.z = PI/2
		if i%2 == 0:
			_lamp(board,at+Vector3(-side,0,0),"8ad5ff",2.8,6.2)
	for z in [-5.2,0,5.2]:
		var v := Vector3(side*4.32,2.55,z)
		_rod(board,v, v+Vector3.UP*3.5,0.024,iron)
		_peg(board,v,0.121,0.56,fire)
		for k in [-1,1]:
			_peg(board,v+Vector3.UP*0.29*k,0.178,0.10,brass)
		_lamp(board,v-Vector3.UP*0.35,"ff9245",2.8,3.8)
	for z in [-1.87,1.87]:
		_column(1.72*side,z)
	_wall(Vector3(side*3.38,3,-7.2),Vector3(4.5,6,0.43))
	for i in 9:
		var x := side*(1.34+0.47*i)
		_box(board,Vector3(x,2.7,-6.93),Vector3(0.24,5.5,0.20),iron)
		_box(board,Vector3(x,2.7,-6.8),Vector3(0.04,5.5,0.044),brass)

func _portcullis():
	add_child(gate)
	gate.position.z = -7.2
	_solid(gate,Vector3.UP*1.51,Vector3(2.3,3.02,0.2))
	for i in range(-5,6):
		_peg(gate,Vector3(i*0.21,1.55,0),0.044,3.08,iron)
		for h in [0.4,2.45]:
			_bead(gate,Vector3(i*0.21,h,0.054),0.078,brass)
	for h in [0.4,2.45]:
		_box(gate,Vector3(0,h,0),Vector3(2.29,0.13,0.14),brass)
	_wall(Vector3(0,4.53,-7.2),Vector3(2.27,2.96,0.43))
	_wall(Vector3(0,3,-11),Vector3(4,6,0.3))
	for side in [-1,1]:
		_wall(Vector3(side*1.33,2,-9.12),Vector3(0.4,4,4))
	_box(board,Vector3(0,2,-10.8),Vector3(2.3,4,0.04),fire)
	_lamp(board,Vector3(0,2,-8.5),"ffbb78",4,5)
	var clock := Vector3(0,4.3,-6.68)
	_peg(board,clock,1.15,0.085,window).rotation.x = PI/2
	for r in [0.87,1.13,1.21]:
		_loop(board,clock+Vector3.BACK*0.06,r,0.05,brass).rotation.x = PI/2
	for i in 36:
		var axis := Vector3.UP.rotated(Vector3.FORWARD,TAU*i/36)
		_rod(board,clock+axis*0.88+Vector3.BACK*0.08,clock+axis*1.12+Vector3.BACK*0.08,0.022 if i%3 else 0.059,iron)
	board.add_child(clock_hand)
	clock_hand.position = clock+Vector3.BACK*0.13
	_rod(clock_hand,Vector3.DOWN*0.21,Vector3.UP*1.02,0.038,patina)
	_rod(clock_hand,Vector3.ZERO,Vector3(0.43,0.31,0),0.055,iron)
	_bead(clock_hand,Vector3.ZERO,0.113,brass)
	_peg(board,WELL-Vector3.UP*0.80,0.35,1.22,patina,0.19)
	_solid($Masonry,WELL-Vector3.UP*0.80,Vector3(0.5,1.22,0.5))
	_peg(board,WELL-Vector3.UP*0.16,0.2,0.19,brass,0.34)
	socket = _loop(board,WELL,0.254,0.027,window)
	socket.rotation.x = PI/2
	ball = _bead(board,WELL,0.137,Finish.memory())
	ball.hide()
	_lamp(board,WELL+Vector3(0,0.3,0.25),"61dfff",0.52,2.2)

func _build_vault():
	glass.shader = preload("res://shift/rain.gdshader")
	glass.set_shader_parameter("fields",preload("res://shift/surface_fields.res"))
	glass.set_shader_parameter("skyline",preload("res://shift/city.png"))
	var masonry := StaticBody3D.new()
	masonry.name = "Masonry"
	masonry.collision_layer = COVER
	add_child(masonry)
	lens.fov = 68
	lens.environment.background_color = Color("24323a")
	lens.environment.ambient_light_color = Color("c4e2ff")
	lens.environment.ambient_light_energy = 0.38
	lens.environment.fog_enabled = true
	lens.environment.fog_light_color = Color("506476")
	lens.environment.fog_density = 0.022
	for child in get_children():
		if child is DirectionalLight3D:
			child.rotation_degrees = Vector3(-41,-65,0)
			child.directional_shadow_max_distance = 19
			child.light_energy = 1.23
	_wall(Vector3(0,-0.2,-1.5),Vector3(11.5,0.36,19.5))
	_wall(Vector3(0,6.2,0),Vector3(11.5,0.4,16))
	_wall(Vector3(0,3,8),Vector3(11.5,6,0.3))
	for i in range(-4,5):
		for j in range(-8,7):
			_box(board,Vector3(i*1.22,-0.012,j*1.22),Vector3(1.204,0.026,1.204),slate if (i+j)%2 else tile)
	for side in [-1,1]:
		_gallery(side)
		_box(board,Vector3(1.05*side,0.004,0),Vector3(0.038,0.006,15.89),trim)
	_portcullis()
	_peg(board,Vector3.UP*0.012,RADIUS,0.018,slate)
	for r in [0.88,0.97,1.34,3.12,3.51,3.73]:
		_loop(board,Vector3.UP*0.025,r,0.016,brass)
	for i in 72:
		var axis := Vector3.BACK.rotated(Vector3.UP,i*TAU/72)
		_rod(board,axis*(3.14 if i%3 == 0 else 3.32)+Vector3.UP*0.026,axis*3.5+Vector3.UP*0.026,0.021,trim)
	border = _loop(board,Vector3.UP*0.048,RADIUS,0.033,alarm)
	pulse_ring = _loop(board,Vector3.UP*0.24,1.0,0.035,alarm)
	pulse_ring.hide()
	_lamp(board,Vector3(-0.65,2.4,0.79),"ffb777",1.45,4.5)
	_lamp(board,Vector3(0.51,2,-1.41),"8be4ff",2.3,4.4)
