extends Node3D
## A flying vault lock. The red glass is the root, facing local +Z.
## Profiles use the bailiff's casting tool and millimetres. Each moving
## wing section shares a mesh with its mirrored partner.

const Casting := preload("res://shift/construct.gd").Casting
var _wings: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _head := Node3D.new()
var _tail := Node3D.new()
var _dial := Node3D.new()
var _glass := ShaderMaterial.new()
var _beacon := StandardMaterial3D.new()

# Closed diamond cross-sections taper to an edged tip. The raised spine
# and curved vane pick up different reflections as the wing rolls.
func _blade(cast: Casting, metal: Material, edge: Material, start: Vector3,
		end: Vector3, width: float, thickness: float, bow: float):
	var along := end-start
	var up := Vector3(-along.y,along.x,0).normalized()
	var normal := along.normalized().cross(up)
	var last := PackedVector3Array()
	for section: Vector2 in [Vector2(0,0.40),Vector2(0.26,1),Vector2(0.68,0.78),Vector2(0.9,0.39),Vector2(1,0.015)]:
		var p := start.lerp(end,section.x)+up*(bow*sin(PI*section.x))
		var span := up*width*section.y
		var ridge := normal*thickness*section.y
		var ring := PackedVector3Array([p+span,p+ridge,p-span,p-ridge])
		if last.is_empty():
			cast.quad(metal,ring[0],ring[1],ring[2],ring[3])
		else:
			for i in 4:
				var j := (i+1)%4
				cast.quad(edge if i == 0 else metal,last[i],ring[i],ring[j],last[j])
		last = ring
	cast.quad(edge,last[3],last[2],last[1],last[0])

func _wing(s, dark: Material):
	var cast := Casting.new()
	var arm := Node3D.new()
	var wrist := Node3D.new()
	# Underslung fan behind the bent leading spar.
	for i in 5:
		var start := Vector3(8+33*i,8+11*i,-10)
		var end := Vector3(73+47*i,-194+27*i,-116)
		_blade(cast,dark,s.iron,start,end,29,10,10)
	_blade(cast,s.brass,s.trim,Vector3.ZERO,Vector3(210,95,-5),31,25,18)
	_blade(cast,dark,s.iron,Vector3(0,-17,17),Vector3(203,86,15),32,17,12)
	for i in 4:
		var at := Vector3(i*48,14+i*20,28)
		_blade(cast,dark,s.trim,at,at+Vector3(85,-79,-35),22,8,9)
	cast.finish(arm)

	# Long primaries share a single wrist pivot, staggered in depth.
	for i in 7:
		var end := Vector3(369-39*i,37-49*i,-145-10*i)
		var start := Vector3(5,8-11*i,-5*i)
		_blade(cast,dark,s.iron,start,end,27,14,31)
		_blade(cast,s.iron,s.brass,start+Vector3.BACK*13,start.lerp(end,0.71)+Vector3.BACK*8,11,5,22)
	_blade(cast,s.brass,s.trim,Vector3(-12,5,3),Vector3(290,69,-95),23,12,36)
	_blade(cast,dark,s.iron,Vector3(-8,1,17),Vector3(232,48,-29),37,19,28)
	_blade(cast,s.brass,s.trim,Vector3(-20,14,21),Vector3(134,33,10),8,7,19)
	cast.finish(wrist)
	for side in [-1,1]:
		var socket := Node3D.new()
		add_child(socket)
		socket.position = Vector3(0.114*side,0.067,-0.091)
		socket.scale.x = side
		var a := arm if side == 1 else arm.duplicate()
		var w := wrist if side == 1 else wrist.duplicate()
		socket.add_child(a)
		a.add_child(w)
		w.position = Vector3(0.185,0.075,0)
		_wings.append(a)
		_wrists.append(w)

func build(s):
	var dark: ShaderMaterial = s.Finish.metal("222c3b",0.29,0.84)
	dark.set_shader_parameter("rigid_wear",true)
	# Thick garnet lens over the iris. A bright core reads even at range.
	_glass.shader = Shader.new()
	_glass.shader.code = """shader_type spatial;
uniform float heat;
void fragment(){
	vec3 n=normalize(NORMAL);
	float facing=clamp(dot(n,normalize(VIEW)),0.0,1.0);
	float core=smoothstep(0.69,1.0,facing);
	float ring=exp(-abs(facing-0.73)*38.0);
	float fresnel=pow(1.0-facing,3.0);
	ALBEDO=vec3(0.24,0.013,0.008);
	METALLIC=0.28;
	ROUGHNESS=0.13;
	EMISSION=vec3(0.26,0.01,0.0)+vec3(1.0,0.23,0.03)*(0.9*core+ring*0.6+fresnel);
	EMISSION+=heat*vec3(1.0,0.43,0.07)*(0.36+core);
}"""
	_beacon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon.albedo_color = Color("ff9b4c")
	var cast := Casting.new()
	var rear := Vector3(0,0,-115)
	cast.plate(dark,rear,[[8,-165,11],[91,-116,94],[149,25,147],[123,98,123],[44,131,55]],16)
	for i in 3:
		var r := 117+11*i
		cast.plate(s.brass,rear+Vector3.UP*(i*33-86),[[r-31,-16,r-33],[r,0,r],[r,8,r]],16)
	# Rounded shoulder shells and hooked talons.
	for side in [-1,1]:
		var pivot := Vector3(126*side,56,-72)
		cast.plate(dark,pivot,[[15,-44,13],[63,8,68],[47,40,51],[2,57,2]],12)
		cast.plate(s.brass,pivot,[[61,10,66],[63,15,68],[58,22,63]],12)
		for i in 2:
			var at := Vector3((65+23*i)*side,-93,-59)
			_blade(cast,s.brass,s.trim,at,at+Vector3(side*4,-73,66),10,9,side*8)
	cast.finish(self)
	add_child(_tail)
	_tail.position = Vector3(0,-0.098,-0.149)
	for i in range(-2,3):
		_blade(cast,dark,s.iron,Vector3(i*12,0,0),Vector3(i*59,-167+abs(i)*32,-249),31,14,i*8)
	cast.finish(_tail)

	# Hooked beak, dark crown, swept brows and two narrow incandescent eyes.
	add_child(_head)
	_head.position = Vector3(0,0.143,-0.032)
	cast.plate(dark,Vector3.ZERO,[[42,-43,51],[89,-8,95],[84,45,77],[44,74,47],[3,79,4]],12,-7)
	for side in [-1,1]:
		var root := Vector3(10*side,5,89)
		_blade(cast,_beacon,_beacon,root,Vector3(86*side,18,41),8,9,0)
		_blade(cast,s.brass,s.trim,root+Vector3.UP*12,Vector3(111*side,63,-31),13,17,0)
		_blade(cast,dark,s.iron,root+Vector3.UP*23,Vector3(96*side,86,-142),22,20,side*13)
	_blade(cast,s.brass,s.trim,Vector3(0,6,58),Vector3(0,-51,182),21,29,0)
	cast.finish(_head)

	# The aperture faces +Z. Cast all twelve teeth and the rim together.
	add_child(_dial)
	cast.plate(s.brass,Vector3.ZERO,[[121,-55,121],[126,0,126],[117,26,117],[99,32,99],[93,13,93]],24)
	cast.plate(dark,Vector3.ZERO,[[100,32,100],[88,34,88],[75,21,75]],24)
	for i in 12:
		var at := Vector3(110,22,0).rotated(Vector3.UP,i*TAU/12)
		cast.plate(s.trim,at,[[12,0,12],[10,14,10],[5,16,5]],6)
	cast.finish(_dial)
	var lens := SphereMesh.new()
	lens.radius = 0.092
	lens.height = lens.radius*2
	lens.radial_segments = 24
	lens.rings = 10
	s._part(self,Vector3.ZERO,lens,_glass)
	s._part(self,Vector3(0,0,0.084),lens,_beacon).scale = Vector3(0.27,0.27,0.16)
	_wing(s,dark)
	animate(0,0,0)

func animate(time: float, warning: float, kick: float):
	# Shoulder and wrist lag produce a travelling upstroke. Brace the
	# leading edge before discharge without moving the gameplay target.
	var cycle := time*13.0
	var beat := 1.0-0.82*warning
	for i in 2:
		_wings[i].rotation.z = -0.13+0.44*sin(cycle)*beat+0.35*warning-0.51*kick
		_wrists[i].rotation.z = 0.3*sin(cycle-1.2)*beat+0.22*warning
		_wrists[i].rotation.x = 0.23*cos(cycle)*beat-0.61*kick
	_head.rotation.x = 0.07*cos(cycle)-0.32*kick+0.12*warning
	_tail.rotation.x = 0.12*sin(cycle-0.7)+0.52*kick
	_dial.basis = Basis(Vector3.BACK,time*0.87+warning*1.7)*Basis(Vector3.RIGHT,PI/2)
	_glass.set_shader_parameter("heat",1.25*warning+1.85*kick)
	_beacon.albedo_color = Color("ff8a32").lerp(Color("fffacd"),maxf(warning,kick))
