extends "res://shift/table.gd"
## Independent training room, in metres. No district assets or persistent state.
const RADIUS := 3.65
const WELL := Vector3(1.65,1.39,-6.35)
const COVER := 2
var gate := StaticBody3D.new()
var stone := Finish.metal("49555a",0.73,0.09)
var slate := _paving("303337")
var glass := ShaderMaterial.new()
var tile := _paving("38393c")
var window := _lit("b1dfeb")
var fire := _lit("ffd9a1")
var alarm := _lit("e0532b")
var border: MeshInstance3D
var pulse_ring: MeshInstance3D
var socket: MeshInstance3D
var clock_hand := Node3D.new()

func _paving(tint: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shift/paving.gdshader")
	m.set_shader_parameter("fields",preload("res://shift/surface_fields.res"))
	m.set_shader_parameter("base",Color(tint))
	return m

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
	var face: MeshInstance3D = _box(board,at,size,stone)
	# Admit the west key through the glazing. Mullions and columns still cast.
	if at.x < -5.5:
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Keep the sill and lintel opaque to the sun below and above the glazing.
		for y in [0.46,5.54]:
			var stop: MeshInstance3D = _box(board,Vector3(at.x,y,at.z),Vector3(size.x,0.92,size.z),stone)
			stop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_solid($Masonry,at,size)

# Cast iron stock. Batch repeated profiles by material, then flush per wall
# so the camera can still cull everything behind the player as one bay.
var _stock := {}

func _beam(at: Vector3, size: Vector3, mat: Material, basis := Basis.IDENTITY):
	if not _stock.has(mat): _stock[mat] = []
	_stock[mat].append(Transform3D(basis * Basis.from_scale(size),at))

func _cast():
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	for surface in _stock:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = unit
		batch.instance_count = _stock[surface].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,_stock[surface][i])
		var part := MultiMeshInstance3D.new()
		part.multimesh = batch
		part.material_override = surface
		board.add_child(part)
	_stock.clear()

# Circular arch of short chord segments. Keep a small overlap at the joints.
func _arch(origin: Vector3, r: float, width: float, depth: float, surface: Material):
	const STEPS := 24
	for i in STEPS:
		var frame := Basis(Vector3.BACK,(i+0.5)*PI/STEPS)
		_beam(origin+frame.x*r, Vector3(width,2.0*(r+width/2)*tan(PI/(2*STEPS)),depth),surface,frame)

func _roof():
	# Three spans of ribs across each pair of capitals.
	for z in [-1.87,1.87]:
		var spring := Vector3(0,3.97,z)
		_arch(spring,1.72,0.30,0.48,iron)
		_arch(spring,1.55,0.066,0.56,brass)
		_arch(spring,1.88,0.055,0.56,brass)
		for side in [-1,1]:
			_arch(spring+Vector3(side*3.56,0,0),1.81,0.22,0.35,iron)
			_arch(spring+Vector3(side*3.56,0,0),1.68,0.06,0.39,brass)
			_beam(Vector3(side*1.72,4,z),Vector3(1.25,0.20,1.24),iron)
			_beam(Vector3(side*1.72,4.17,z),Vector3(1.37,0.105,1.29),brass)
	for x in range(-5,6):
		_beam(Vector3(x,5.86,0),Vector3(0.18,0.32,15.94),iron)
	for z in range(-6,8,2):
		_beam(Vector3(0,5.75,z),Vector3(11,0.15,0.18),patina)
	_cast()

func _rear():
	# Blind double doors carry the clock motif back to the room entrance.
	for side in [-1,1]:
		for i in 5:
			var x: float = side*(1.49+i*0.95)
			_beam(Vector3(x,2.91,7.69),Vector3(0.29,5.83,0.39),patina)
			_beam(Vector3(x,2.91,7.48),Vector3(0.063,5.83,0.06),brass)
		_beam(Vector3(0.72*side,1.66,7.72),Vector3(1.39,3.32,0.24),iron)
		for i in 5:
			_beam(Vector3(side*(0.20+0.235*i),1.69,7.57),Vector3(0.05,3.2,0.08),brass)
		for i in 3:
			_beam(Vector3(0.72*side,0.28+1.38*i,7.53),Vector3(1.35,0.13,0.10),patina)
		_beam(Vector3(0.16*side,1.45,7.45),Vector3(0.052,0.68,0.16),brass)
	var crown := Vector3(0,3.25,7.65)
	_arch(crown,1.49,0.34,0.44,iron)
	_arch(crown,1.32,0.065,0.53,brass)
	for i in 15:
		var frame := Basis(Vector3.BACK,i*PI/14)
		_beam(crown+frame.x*0.71,Vector3(1.43,0.067,0.18),brass,frame)
	for y in [0.24,3.24,5.56]:
		_beam(Vector3(0,y,7.55),Vector3(10.95,0.23,0.37),iron)
	_cast()

func _passage():
	# Playable clearance through z=-8.35. The stairs beyond are set dressing.
	for i in 8:
		var z := -8.91-i*0.32
		var y := 0.165*(i+1)
		_beam(Vector3(0,y*0.5-0.01,z),Vector3(2.25,y,0.32),stone)
		_beam(Vector3(0,y-0.027,z+0.141),Vector3(2.24,0.039,0.062),brass)
	_beam(Vector3(0,1.17,-12.26),Vector3(2.29,0.30,1.97),stone)
	# Crop the same city panorama to the distant spires.
	var skyline := _lit("d7e7ff")
	skyline.albedo_texture = preload("res://shift/city.png")
	skyline.uv1_scale = Vector3(0.26,1,1)
	skyline.uv1_offset = Vector3(0.72,0,0)
	_beam(Vector3(0,3.51,-13.23),Vector3(2.28,4.38,0.10),skyline)
	_beam(Vector3(0,5.76,-10.56),Vector3(2.28,0.16,5.35),iron)
	for i in range(-3,4):
		_beam(Vector3(i*0.34,3.51,-13.08),Vector3(0.052,4.38,0.12),iron)
	for y in [1.55,2.48,3.92,5.4]:
		_beam(Vector3(0,y,-13.02),Vector3(2.28,0.094,0.09),brass)
	for i in 3:
		var z := -7.69-2.13*i
		var y := 2.01+0.49*i
		var centre := Vector3(0,y,z)
		_arch(centre,1.08,0.18,0.24,patina)
		_arch(centre,0.98,0.04,0.26,brass)
		for side in [-1,1]:
			_beam(Vector3(1.08*side,y/2,z),Vector3(0.18,y,0.24),patina)
			_beam(Vector3(0.97*side,y/2,z),Vector3(0.04,y,0.26),brass)
			_beam(Vector3(1.02*side,y,z),Vector3(0.32,0.12,0.34),brass)
			if i == 0: continue
			_beam(Vector3(0.92*side,y-0.44,z+0.21),Vector3(0.12,0.42,0.12),fire)
			for h in [-0.24,0.24]:
				_beam(Vector3(0.92*side,y-0.44+h,z+0.21),Vector3(0.2,0.08,0.23),iron)
	_cast()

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
		var frame := Basis(Vector3.UP,i*TAU/12)
		_beam(centre+Vector3.UP*3+v*0.50,Vector3(0.09,5.4,0.045),brass,frame)
		for y in [0.69,3.70]:
			_beam(centre+Vector3.UP*y+v*0.53,Vector3(0.104,0.104,0.045),brass,frame * Basis(Vector3.BACK,PI/4))
	for y in [0.69,3.70]:
		_peg(board,centre+Vector3.UP*y,0.537,0.18,iron)
		_peg(board,centre+Vector3.UP*(y-0.107),0.552,0.034,brass)
		_peg(board,centre+Vector3.UP*(y+0.107),0.552,0.034,brass)
	for y in [0.23,0.36,1.01,1.05,4.95,5.69]:
		_loop(board,centre+Vector3.UP*y,0.515,0.03,trim)

func _gallery(side: int):
	_wall(Vector3(side*5.62,3,0),Vector3(0.3,6,16))
	# Shallow collision strips keep the eye inside the panelling at a wall slide.
	_solid($Masonry,Vector3(side*5.25,3.0,0),Vector3(0.42,6,16))
	for i in range(-2,3):
		var at := Vector3(side*5.43,3,i*3.0)
		_box(board,at,Vector3(0.07,4.1,2.33),glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in range(-2,3):
			_beam(at+Vector3(-side*0.08,0,j*0.55),Vector3(0.11,4.16,0.074),iron)
		for h in [-2.1,-1.3,0.2,1.75,2.1]:
			_beam(at+Vector3(-side*0.13,h,0),Vector3(0.16,0.1,2.48),brass)
		_loop(board,at+Vector3(-side*0.14,0.91,0),0.69,0.06,iron).rotation.z = PI/2
		if i%2 == 0:
			_lamp(board,at+Vector3(-side,0,0),"84c8ff" if side > 0 else "ffb17d",1.85,6.2)
		# A riveted ventilation grille and deep sill below each window.
		_beam(at+Vector3(-side*0.08,-2.55,0),Vector3(0.19,0.76,2.48),patina)
		for j in 6:
			_beam(at+Vector3(-side*0.19,-2.73+j*0.075,0),Vector3(0.08,0.032,2.23),iron)
		for j in [-1,0,1]:
			_beam(at+Vector3(-side*0.23,-2.55,j*1.10),Vector3(0.05,0.6,0.036),brass)
	for z in [-6.0,-3.0,0.0,3.0,6.0]:
		for h in [0.11,0.86,5.14]:
			_beam(Vector3(side*5.28,h,z),Vector3(0.42,0.12,2.99),iron)
			_beam(Vector3(side*5.07,h,z),Vector3(0.052,0.026,2.99),brass)
	for i in range(-2,3):
		var z := 1.5+3*i
		_beam(Vector3(side*5.31,3,z),Vector3(0.41,6,0.53),patina)
		for j in [-1,1]:
			_beam(Vector3(side*5.09,3,z+j*0.19),Vector3(0.08,6,0.054),brass)
		for y in [0.4,5.3]:
			_beam(Vector3(side*5.20,y,z),Vector3(0.57,0.76,0.68),iron)
	_cast()
	for z in [-5.2,0,5.2]:
		var v := Vector3(side*4.32,2.55,z)
		_rod(board,v, v+Vector3.UP*3.5,0.024,iron)
		_peg(board,v,0.121,0.56,fire)
		for k in [-1,1]:
			_peg(board,v+Vector3.UP*0.29*k,0.178,0.10,brass)
		_lamp(board,v-Vector3.UP*0.35,"ff9140",2.0,4.7)
	for z in [-1.87,1.87]:
		_column(1.72*side,z)
	_wall(Vector3(side*3.38,3,-7.2),Vector3(4.5,6,0.43))
	_solid($Masonry,Vector3(side*3.38,3,-6.76),Vector3(4.5,6,0.46))
	for i in 9:
		var x := side*(1.34+0.47*i)
		_beam(Vector3(x,2.7,-6.93),Vector3(0.24,5.5,0.20),iron)
		_beam(Vector3(x,2.7,-6.8),Vector3(0.04,5.5,0.044),brass)

	for y in [0.19,0.68,2.83,5.34]:
		_beam(Vector3(side*3.32,y,-6.79),Vector3(4.21,0.16,0.21),patina)
		_beam(Vector3(side*3.32,y,-6.67),Vector3(4.21,0.034,0.05),brass)
	for i in 5:
		var h := 5.8-0.31*i
		_beam(Vector3(side*(1.29+0.24*i),h/2,-6.64),Vector3(0.17,h,0.24),iron)
	_cast()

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
	_wall(Vector3(0,3,-13.5),Vector3(4,6,0.3))
	for side in [-1,1]:
		_wall(Vector3(side*1.33,3,-10.20),Vector3(0.4,6,6.4))
	_passage()
	_roof()
	_rear()
	_lamp(board,Vector3(0,2,-8.5),"ffbb78",2.55,5)
	var clock := Vector3(0,4.3,-6.68)
	_peg(board,clock,1.15,0.085,window).rotation.x = PI/2
	for r in [0.87,1.13,1.21,1.29]:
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
	for y in [0.09,0.25,1.02,1.09]:
		_peg(board,WELL+Vector3.UP*(y-WELL.y),0.39-y*0.14,0.048,brass)
	for side in [-1,1]:
		_peg(board,WELL+Vector3(side*0.29,-0.068,0),0.035,0.13,iron)
		_bead(board,WELL+Vector3(side*0.29,0,0),0.054,brass)
	socket = _loop(board,WELL,0.254,0.027,window)
	socket.rotation.x = PI/2
	ball = _bead(board,WELL,0.137,Finish.memory())
	ball.hide()
	_lamp(board,WELL+Vector3(0,0.3,0.25),"61dfff",0.52,2.2)

func _build_vault():
	for metal in [patina,brass,trim,iron]:
		metal.set_shader_parameter("rigid_wear",true)
	glass.shader = preload("res://shift/rain.gdshader")
	glass.set_shader_parameter("fields",preload("res://shift/surface_fields.res"))
	glass.set_shader_parameter("skyline",preload("res://shift/city.png"))
	var masonry := StaticBody3D.new()
	masonry.name = "Masonry"
	masonry.collision_layer = COVER
	add_child(masonry)
	lens.fov = 68
	get_viewport().msaa_3d = Viewport.MSAA_2X
	lens.environment.background_color = Color("24323a")
	lens.environment.ambient_light_color = Color("a8cbe9")
	lens.environment.ambient_light_energy = 0.25
	lens.environment.fog_enabled = true
	lens.environment.fog_light_color = Color("39485c")
	lens.environment.fog_density = 0.013
	for child in get_children():
		if child is DirectionalLight3D:
			child.rotation_degrees = Vector3(-26,-113,0)
			child.directional_shadow_max_distance = 19
			child.light_energy = 1.76
			child.light_color = Color("ffc68d")
			child.light_specular = 0.66
			child.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_wall(Vector3(0,-0.2,-1.5),Vector3(11.5,0.36,19.5))
	_wall(Vector3(0,6.2,0),Vector3(11.5,0.4,16))
	_wall(Vector3(0,3,8),Vector3(11.5,6,0.3))
	_solid($Masonry,Vector3(0,3,7.63),Vector3(11.5,6,0.44))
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
	_lamp(board,Vector3(-0.65,2.4,0.79),"ffd3a6",1.22,4.5)
	_lamp(board,Vector3(0.51,2,-1.41),"8be4ff",2.4,4.4)
	_lamp(board,Vector3(-1.2,3.6,6.8),"ff9742",4.5,4.2)
	_lamp(board,Vector3(1.25,2.5,3.7),"acd7ff",1.6,4.0)
