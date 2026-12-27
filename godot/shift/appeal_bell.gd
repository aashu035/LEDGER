extends Node3D
## The appeal station. Only the yoke and clapper move, leaving the socket fixed.
const SOCKET := Vector3(-1.65,1.39,-6.35)
const PIVOT := Vector3(-1.65,2.63,-6.13)
var yoke := Node3D.new()
var clapper := Node3D.new()
var swing: Tween

# Revolve a closed section in millimetres. Duplicate the hard edge at each
# change of slope. Smooth around the circumference, including the seam.
func _casting(points: Array) -> ArrayMesh:
	const SIDES := 48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in points.size():
		var a: Vector2 = points[j]*0.001
		var b: Vector2 = points[(j+1)%points.size()]*0.001
		var slope := (b-a).normalized()
		for i in SIDES:
			for corner in [0,1,2,0,2,3]:
				var angle := TAU*((i+int(corner >= 2))%SIDES)/SIDES
				var radial := Vector3(sin(angle),0,cos(angle))
				var pt := b if corner == 1 or corner == 2 else a
				st.set_normal(radial*slope.y-Vector3.UP*slope.x)
				st.add_vertex(radial*pt.x+Vector3.UP*pt.y)
	st.index()
	return st.commit()

# The repeated relief echoes the stationary socket. All bosses share one draw.
func _frieze() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 12:
		var frame := Basis(Vector3.UP,i*TAU/12)
		var base := [
			Vector3(0,-0.262,0.188),Vector3(0.044,-0.341,0.192),
			Vector3(0,-0.428,0.209),Vector3(-0.044,-0.341,0.192)]
		for j in 4:
			st.add_vertex(frame*Vector3(0,-0.346,0.217))
			st.add_vertex(frame*base[j])
			st.add_vertex(frame*base[(j+1)%4])
	st.generate_normals()
	return st.commit()

func build(s):
	var bronze: ShaderMaterial = s.Finish.metal("92684c",0.39,0.68)
	bronze.set_shader_parameter("rigid_wear",true)
	var oxide: ShaderMaterial = s.Finish.metal("335553",0.45,0.52)
	oxide.set_shader_parameter("rigid_wear",true)
	var ivory: Material = s._lit("ffdfa9")
	var foot := Vector3(SOCKET.x,0,SOCKET.z)
	s._solid(s.get_node("Masonry"),SOCKET-Vector3.UP*0.80,Vector3(0.5,1.22,0.5))
	s._peg(self,foot+Vector3.UP*0.12,0.332,0.24,s.iron,0.267)
	s._peg(self,foot+Vector3.UP*0.66,0.258,0.88,oxide,0.158)
	for band in [Vector2(0.07,0.324),Vector2(0.21,0.285),Vector2(0.93,0.185)]:
		s._peg(self,foot+Vector3.UP*band.x,band.y,0.042,bronze)
	s._peg(self,foot+Vector3.UP*1.056,0.175,0.18,bronze,0.241)
	var corners := [Vector3.UP,Vector3.RIGHT,Vector3.DOWN,Vector3.LEFT]
	for i in 4:
		var a: Vector3 = SOCKET+corners[i]*0.281
		var b: Vector3 = SOCKET+corners[(i+1)%4]*0.281
		s._rod(self,a-Vector3.BACK*0.048,b-Vector3.BACK*0.048,0.043,bronze)
		s._rod(self,a,b,0.019,ivory)
	# Cast wall bracket with a pin through the raised crown of the bell.
	s._box(self,PIVOT+Vector3(0,0.088,-0.215),Vector3(0.14,0.097,0.51),s.iron)
	s._rod(self,PIVOT+Vector3(0,0.083,0),PIVOT+Vector3(0,0.352,-0.45),0.034,bronze)
	s._rod(self,PIVOT+Vector3.FORWARD*0.14,PIVOT+Vector3.BACK*0.126,0.032,bronze)
	add_child(yoke)
	yoke.position = PIVOT
	s._box(yoke,Vector3.DOWN*0.047,Vector3(0.104,0.143,0.107),oxide)
	s._peg(yoke,Vector3.DOWN*0.109,0.111,0.038,bronze)
	var profile := [Vector2(304,-592),Vector2(319,-581),Vector2(317,-562),
		Vector2(286,-542),Vector2(251,-503),Vector2(221,-448),Vector2(202,-378),
		Vector2(186,-218),Vector2(173,-171),Vector2(144,-147),Vector2(66,-114),
		Vector2(20,-110),Vector2(20,-149),Vector2(128,-182),Vector2(152,-212),
		Vector2(177,-388),Vector2(190,-450),Vector2(229,-536),Vector2(248,-582)]
	s._part(yoke,Vector3.ZERO,_casting(profile),bronze)
	s._part(yoke,Vector3.ZERO,_frieze(),oxide)
	for band in [Vector2(-0.215,0.186),Vector2(-0.244,0.184),Vector2(-0.48,0.241),Vector2(-0.53,0.277)]:
		var moulding: MeshInstance3D = s._loop(yoke,Vector3.UP*band.x,band.y,0.009,oxide)
		moulding.mesh.rings = 48
		moulding.mesh.ring_segments = 6
	# The free clapper lags the bell. Its ball meets the inside of the skirt.
	yoke.add_child(clapper)
	clapper.position.y = -0.16
	s._peg(clapper,Vector3.DOWN*0.216,0.021,0.46,s.iron)
	var ball: MeshInstance3D = s._bead(clapper,Vector3.DOWN*0.43,0.079,oxide)
	ball.mesh.radial_segments = 24
	ball.mesh.rings = 12
	s._peg(clapper,Vector3.DOWN*0.523,0.026,0.046,bronze)
	s._lamp(self,SOCKET+Vector3(0,0.35,0.46),"ffb679",0.96,1.98)

func toll():
	if swing and swing.is_valid(): swing.kill()
	swing = create_tween()
	swing.tween_method(_sway,0.0,4.2,4.2)
	swing.tween_callback(func():
		yoke.rotation.z = 0.0
		clapper.rotation.z = 0.0)

func _sway(t: float):
	var decay := exp(-t*1.02)
	yoke.rotation.z = sin(t*7.5)*0.35*decay
	clapper.rotation.z = -sin(t*11.5)*0.41*decay
