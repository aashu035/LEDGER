extends Node3D
## The marker and the test for damage share the recorded endpoint and radius.
const Memory := preload("res://shift/cast_memory.gd")
const SEAL := preload("res://shift/echo_seal.gdshader")
var face := ShaderMaterial.new()
var veil := ShaderMaterial.new()
var warning := ShaderMaterial.new()
var band: MeshInstance3D
var light := OmniLight3D.new()
var steps := MultiMesh.new()
var ember := MeshInstance3D.new()

func _surface(shape: PrimitiveMesh, material: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = material
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	return item

func _ready():
	hide()
	face.shader = SEAL
	veil.shader = SEAL
	veil.set_shader_parameter("curtain",true)
	# A player tucked against the pillar cannot see the floor at their feet.
	warning.shader = SEAL
	warning.set_shader_parameter("band",true)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.54
	cylinder.bottom_radius = 0.54
	cylinder.height = 0.38
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	band = _surface(cylinder,warning,Vector3.ZERO)
	var dial := PlaneMesh.new()
	dial.size = Vector2.ONE*Memory.RADIUS*2.0
	_surface(dial,face,Vector3.UP*0.074)
	var wall := CylinderMesh.new()
	wall.top_radius = Memory.RADIUS
	wall.bottom_radius = Memory.RADIUS
	wall.height = 1.95
	wall.cap_top = false
	wall.cap_bottom = false
	_surface(wall,veil,Vector3.UP*0.975)

	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("ffcc70")
	var print_mesh := BoxMesh.new()
	print_mesh.size = Vector3(0.084,0.009,0.21)
	print_mesh.material = gold
	steps.transform_format = MultiMesh.TRANSFORM_3D
	steps.mesh = print_mesh
	steps.instance_count = Memory.LIMIT
	var trail := MultiMeshInstance3D.new()
	trail.multimesh = steps
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	ember.mesh = SphereMesh.new()
	ember.scale = Vector3.ONE*0.105
	ember.material_override = gold
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ember)
	light.light_color = Color("ff7433")
	light.omni_range = 3.9
	add_child(light)

func reveal(memory: Memory, pillar: Vector3):
	position = memory.target()
	band.global_position = Vector3(pillar.x,1.51,pillar.z)
	for i in range(1,memory.path.size()):
		var forward := memory.path[i] - memory.path[i-1]
		var basis := Basis(Vector3.UP,atan2(forward.x,forward.z))
		var point := memory.path[i]-position+Vector3.UP*0.081
		point += basis.x*(0.095 if i%2 else -0.095)
		steps.set_instance_transform(i-1,Transform3D(basis,point))
	steps.visible_instance_count = 0
	show()

func advance(memory: Memory, fraction: float):
	var cursor := smoothstep(0.0,0.8,fraction)
	steps.visible_instance_count = floori(cursor*(memory.path.size()-1))
	ember.position = memory.replay(cursor)-position+Vector3.UP*(0.16+0.32*cursor)
	light.position = ember.position+Vector3.UP*0.26
	light.light_energy = 1.4+4.5*fraction*fraction
	warning.set_shader_parameter("charge",fraction)
	face.set_shader_parameter("charge",fraction)
	veil.set_shader_parameter("charge",fraction)
