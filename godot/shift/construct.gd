extends Node3D
## A torsion-driven bailiff. The chain winds on the side that will be struck.
const Fight := preload("res://shift/ambush.gd")
var body := Node3D.new()
var shoulder := Node3D.new()
var rear := Node3D.new()
var chain := Node3D.new()
var mask := Node3D.new()
var eye := Node3D.new()
var gear := Node3D.new()
var core: MeshInstance3D
var light := OmniLight3D.new()
var lean := 0.0

# One surface per finish and moving joint. Profiles run from bottom to top.
# Each section gives X radius, height and Z radius in millimetres.
class Casting:
	var stock := {}

	func quad(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3):
		if not stock.has(m):
			stock[m] = SurfaceTool.new()
			stock[m].begin(Mesh.PRIMITIVE_TRIANGLES)
			stock[m].set_smooth_group(-1)
			stock[m].set_material(m)
		var st: SurfaceTool = stock[m]
		for v in [a,b,c,a,c,d]: st.add_vertex(v*0.001)

	func plate(m: Material, at: Vector3, sections: Array, sides := 16, tilt := 0.0):
		var last := PackedVector3Array()
		for p in sections:
			var ring := PackedVector3Array()
			for i in sides:
				var angle := TAU*i/sides
				ring.append(at + Vector3(p[0]*sin(angle),p[1]+tilt*cos(angle),p[2]*cos(angle)))
			if not last.is_empty():
				for i in sides:
					var j := (i+1)%sides
					quad(m,last[i],ring[i],ring[j],last[j])
			last = ring

	func finish(joint: Node3D):
		var mesh := ArrayMesh.new()
		for st: SurfaceTool in stock.values():
			st.generate_normals()
			st.index()
			st.commit(mesh)
		var part := MeshInstance3D.new()
		part.mesh = mesh
		joint.add_child(part)
		stock.clear()

func build(s):
	var dark: Material = s.patina
	var seam: Material = s.iron
	var rim: Material = s.brass
	var steel: Material = s.Finish.metal("697978",0.36,0.62)
	var enamel: Material = s.Finish.metal("d3c5a9",0.35,0.12)
	for cast_metal in [steel,enamel]:
		cast_metal.set_shader_parameter("rigid_wear",true)
	add_child(body)
	body.add_child(shoulder)
	body.add_child(rear)
	body.add_child(mask)
	shoulder.add_child(chain)
	# A fluted pedestal under overlapping skirts. The waist slides inside it.
	var cast := Casting.new()
	var origin := Vector3.ZERO
	cast.plate(seam,origin,[[1,0,1],[299,0,299],[313,24,313],[313,58,313],[280,78,280],[160,510,160],[1,515,1]],32)
	cast.plate(rim,origin,[[316,37,316],[316,50,316],[312,55,312]],32)
	for i in 4:
		var r := 306-31*i
		var at := Vector3.UP*(81+i*92)
		cast.plate(dark,at,[[r-30,-2,r-30],[r,0,r],[r,12,r],[r-28,74,r-28],[r-48,102,r-48]],12,-27)
		cast.plate(steel,at,[[r+1,4,r+1],[r+1,14,r+1],[r-2,19,r-2]],12,-27)
	cast.finish(self)
	cast.plate(seam,origin,[[120,-40,113],[222,170,147],[304,316,194],[262,431,166],[137,455,119],[110,520,107],[1,521,1]])
	for i in 4:
		var r := 185+23*i
		var at := Vector3.UP*(i*51)
		cast.plate(steel,at,[[r-25,-13,r-65],[r,0,r-38],[r+11,39,r-32],[r-5,59,r-48]],16,-32)
		cast.plate(seam,at,[[r+3,2,r-35],[r+5,12,r-33]],16,-32)
	# A high gorget, split pauldrons and offset brass piping.
	cast.plate(dark,origin,[[223,132,181],[336,323,226],[325,395,184],[207,465,150],[117,490,115]],20,-44)
	cast.plate(rim,origin,[[334,317,226],[340,328,231],[335,335,224]],20,-44)
	cast.plate(seam,origin,[[119,438,126],[246,546,161],[222,549,137],[105,453,100]],20,-110)
	cast.plate(steel,origin,[[239,536,157],[250,550,164],[223,553,135]],20,-110)
	for side in [-1,1]:
		var pivot := Vector3(side*352,395,0)
		cast.plate(seam,pivot,[[12,-117,12],[118,-55,130],[114,54,122],[30,114,30]],12)
		for i in 3:
			var at := pivot+Vector3(side*(40-18*i),-34+i*60,0)
			var r := 178-13*i
			cast.plate(dark,at,[[r-20,-11,r-22],[r,0,r],[r-8,43,r-9],[r-54,84,r-48],[5,104,5]],12,-24)
			cast.plate(rim if i == 2 else steel,at,[[r+1,-1,r+1],[r+2,13,r+2],[r-2,19,r-2]],12,-24)
		# A stepped service stripe on the officer's left shoulder.
		if side == -1:
			cast.plate(rim,pivot+Vector3(-4,86,0),[[143,47,142],[134,57,134],[112,72,119]],12,-24)
	cast.finish(body)
	_visage(s,cast,seam,dark,rim,enamel)
	body.add_child(gear)
	gear.position = Vector3(0,0.257,0.243)
	gear.rotation.x = PI/2
	cast.plate(seam,origin,[[164,-72,164],[160,0,160],[103,4,103],[103,-62,103]],32)
	cast.plate(rim,origin,[[167,-7,167],[162,13,162],[122,18,122],[110,9,110],[107,-7,107]],32)
	cast.plate(steel,origin,[[125,15,125],[119,25,119],[111,24,111],[106,9,106]],32)
	for i in 16:
		var at := Vector3(142,0,0).rotated(Vector3.UP,i*TAU/16)
		cast.plate(steel,at,[[11,10,11],[11,22,11],[7,26,7],[0.5,27,0.5]],6)
	cast.finish(gear)
	core = s._bead(body,Vector3(0,0.257,0.252),0.103,s.Finish.memory())
	_arms(s,cast,seam,dark,rim,steel)

func _visage(s,cast: Casting,seam,dark,rim,enamel):
	mask.position = Vector3(0,0.623,0.108)
	var zero := Vector3.ZERO
	# Recessed eye sockets between two projecting ceramic shells.
	cast.plate(seam,zero,[[56,-127,90],[123,-72,132],[144,51,142],[102,153,105],[1,171,1]])
	cast.plate(dark,zero,[[157,26,153],[159,114,148],[111,188,92],[20,219,32],[1,220,1]],12,-8)
	cast.plate(rim,zero,[[168,39,157],[168,55,157],[158,60,147]],12,-8)
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color("ff5423")
	mask.add_child(eye)
	for side in [-1,1]:
		# Crown, cheeks, nose ridge. Reverse the winding of the left half.
		var shell := [
			[[0,9,209],[0,126,169],[67,108,143],[66,28,170]],
			[[66,28,170],[67,108,143],[143,74,81],[143,35,112]],
			[[0,-97,198],[0,9,209],[17,14,181],[14,-91,181]],
			[[14,-91,181],[17,-12,168],[92,-7,142],[65,-77,146]],
			[[65,-77,146],[92,-7,142],[146,19,98],[107,-64,81]],
			[[0,-161,146],[0,-97,198],[65,-77,146],[51,-136,121]],
			[[51,-136,121],[65,-77,146],[107,-64,81],[66,-109,62]]
		]
		for q in shell:
			var p := PackedVector3Array()
			for v in q: p.append(Vector3(side*v[0],v[1],v[2]))
			if side < 0: p.reverse()
			cast.quad(enamel,p[0],p[1],p[2],p[3])
		var glow = s._bead(eye,Vector3(side*0.058,0.006,0.152),0.039,hot)
		glow.scale = Vector3(1,0.19,0.23)
		glow.rotation = Vector3(0,side*0.34,side*0.25)
		cast.plate(rim,Vector3(side*143,0,9),[[25,-110,25],[42,-46,42],[42,51,42],[14,93,14]],8)
	cast.finish(mask)
	mask.add_child(light)
	light.position = Vector3(0,0.005,0.223)
	light.light_color = Color("ff330c")
	light.omni_range = 0.36

func _arms(s,cast: Casting,seam,dark,rim,steel):
	var zero := Vector3.ZERO
	rear.position = Vector3(-0.352,0.395,0)
	cast.plate(seam,zero,[[77,-330,77],[85,0,85]])
	cast.plate(dark,zero,[[90,-511,100],[120,-355,127],[107,-264,101],[65,-235,72]])
	for y in [-500,-461,-301]:
		cast.plate(steel,Vector3.UP*y,[[122,0,126],[120,23,127],[91,32,95]],12)
	for i in range(-1,2):
		cast.plate(seam,Vector3(i*57,-506,0),[[4,-130,6],[24,-87,52],[27,5,70]],8)
	cast.finish(rear)
	shoulder.position = Vector3(0.352,0.395,0)
	chain.position = Vector3(0,-0.25,0.265)
	var shaft := Node3D.new()
	shoulder.add_child(shaft)
	shaft.quaternion = Quaternion(Vector3.DOWN,chain.position.normalized())
	cast.plate(seam,zero,[[75,-370,75],[73,0,73]])
	cast.plate(dark,zero,[[32,-429,32],[122,-355,122],[114,-202,114],[75,-180,75]],12)
	for y in [-350,-295,-240]:
		cast.plate(rim,Vector3.UP*y,[[118,0,118],[126,10,126],[119,21,119]],12)
	# A steel swivel around the first link seats it in the cuff at every angle.
	cast.plate(steel,zero,[[16,-438,16],[51,-418,51],[62,-397,62],[62,-371,62],[41,-360,41]],12)
	cast.finish(shaft)
	s._bead(shoulder,chain.position,0.052,rim)
	for i in 7:
		var link = s._loop(chain,Vector3(0,-0.06*i,0),0.035,0.009,steel)
		link.mesh.rings = 20
		link.mesh.ring_segments = 6
		link.rotation.x = PI/2
		link.rotation.y = i*PI/2
		link.scale.z = 1.25
	var head := Vector3(0,-510,0)
	cast.plate(seam,head,[[1,-156,1],[110,-97,110],[145,-35,145],[145,35,145],[110,97,110],[24,138,24],[1,140,1]],10)
	for y in [-55,55]:
		cast.plate(rim,head+Vector3.UP*y,[[136,-16,136],[155,0,155],[136,16,136]],10)
	cast.finish(chain)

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
	mask.rotation.y = -body.rotation.y * 0.88
	mask.rotation.x = -0.09+fall*0.82
	# Spin around the aperture normal, not the body's vertical axis.
	gear.basis = Basis(Vector3.RIGHT,PI/2)*Basis(Vector3.UP,draw*1.8+strike*1.16)
	rear.position.x = -f.side*0.352
	rear.rotation.z = -f.side*(0.22+0.21*draw)
	rear.rotation.x = -0.14 + 0.35*draw - 0.16*strike
	shoulder.position.x = f.side*0.352
	shoulder.rotation.x = -draw*1.01 + strike*0.72
	shoulder.rotation.z = f.side*(draw*1.44-1.17*strike)
	chain.rotation = Vector3(-draw*0.17-strike*1.05+fall*0.83,0,
			f.side*(0.16*sin(t*9)+draw*0.27+strike*0.25))
	_constrain_flail(f.side)
	light.light_energy = (0.008+0.016*draw)*(1.0-fall)
	eye.visible = fall < 0.35

# The contact plane is in pedestal space. Rotate the free swivel at fixed
# reach rather than shortening the chain or moving the combat target.
func _constrain_flail(side: int):
	const REACH := 0.51
	const MIN_HEIGHT := 0.19  # head's bounding radius plus dais clearance
	var arm := body.transform*shoulder.transform
	var pivot := arm*chain.position
	var direction := arm.basis*chain.basis*Vector3.DOWN
	var limit := clampf((MIN_HEIGHT-pivot.y)/REACH,-1.0,1.0)
	if direction.y >= limit: return
	var outward := Vector3(direction.x,0,direction.z)
	# At the vertical, azimuth is undefined. Bias the swivel away from the
	# pedestal and fade the bias out smoothly at the edge of the constraint.
	outward += Vector3(side,0,1)*minf(0.55,3.0*(limit-direction.y))
	var corrected := outward.normalized()*sqrt(1.0-limit*limit)+Vector3.UP*limit
	var adjust := Basis(Quaternion(direction.normalized(),corrected))
	chain.basis = arm.basis.transposed()*adjust*arm.basis*chain.basis
