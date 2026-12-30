extends Node3D
## Viewmodel driver for the Appeal. The extraction rig keeps its own gestures.
const Rig := preload("res://shift/memory_hand_rig.gd")
const Finishes := preload("res://shift/finishes.gd")

var _hand: Rig
var _cuff: Node3D
var _needle: Node3D
var _glass: StandardMaterial3D
var _equipped := false
var _clock := 0.0
var _stride := 0.0
var _sway := 0.0
var _cast_age := 1.0
var _guard_age := 1.0
var _hit_age := 1.0


func equip(hand: Rig) -> void:
	if _hand != hand:
		if is_instance_valid(_hand):
			stow()
			_cuff.queue_free()
		_hand = hand
		_build_focus()
	_hand.reset_pose()
	# Compress in camera space so the fingertips stay inside player clearance.
	_hand.scale = Vector3.ONE * 0.25
	_equipped = true
	_hand.show()
	_cuff.show()
	update_hand(0.0, 0.0)


func stow() -> void:
	if not _equipped:
		return
	_equipped = false
	_cast_age = 1.0
	_guard_age = 1.0
	_hit_age = 1.0
	_sway = 0.0
	_hand.reset_pose()
	_hand.scale = Vector3.ONE
	_hand.hide()
	_cuff.hide()


func fire() -> void:
	_cast_age = 0.0


func guard() -> void:
	_guard_age = 0.0


func recoil() -> void:
	_hit_age = 0.0


func muzzle() -> Vector3:
	# Follow the actual distal phalanx, including mid-gesture shots.
	var bones := _hand._skeleton
	return bones.to_global(bones.get_bone_global_pose(6) * Vector3(0, 0, -0.049))


func _pulse(age: float, peak: float, release: float, end: float) -> float:
	return smoothstep(0.0, peak, age) * (1.0 - smoothstep(release, end, age))


func update_hand(dt: float, moving: float) -> void:
	if not _equipped:
		return
	_clock += dt
	_sway = lerpf(_sway, moving, 1.0 - exp(-dt * 10.0))
	_stride += dt * 8.5 * _sway
	_cast_age += dt
	_guard_age += dt
	_hit_age += dt
	var block := _pulse(_guard_age, 0.065, 0.245, 0.32)
	var thrust := _pulse(_cast_age, 0.05, 0.078, 0.245) * (1.0 - block)
	var kick := _pulse(_hit_age, 0.042, 0.055, 0.27)
	var breath := sin(_clock * 1.96)
	var bob := Vector3(0.021 * sin(_stride), 0.012 * cos(2.0 * _stride), 0.0) * _sway
	bob.y += 0.007 * breath
	var reach := Vector3(0.415, -0.46, -0.14) + bob
	reach += thrust * Vector3(-0.068, 0.048, -0.142)
	reach += block * Vector3(-0.055, 0.1, -0.10)
	reach += kick * Vector3(0.058, -0.063, 0.046)
	_hand._shoulder.position = reach
	var angle := Vector3(0.18 + 0.035 * breath, 0.62, 0.28 + 0.045 * sin(_clock * 1.33))
	angle += thrust * Vector3(0.125, -0.055, 0.80)
	angle += block * Vector3(0.79, -0.34, 0.27)
	angle += kick * Vector3(0.27, -0.29, -0.35)
	_hand._wrist.rotation = angle
	var curl := 0.37 + 0.048 * sin(_clock * 2.3) + 0.14 * thrust + 0.19 * kick
	_hand._set_grasp(clampf(curl * (1.0 - block), 0.0, 0.68))
	# Straighten the casting fingers independently of the ring and little fingers.
	var bones := _hand._skeleton
	for i in range(4, 10):
		var extension := thrust * (1.0 if i < 7 else 0.83) + block * 0.46
		bones.set_bone_pose_rotation(i, bones.get_bone_pose_rotation(i).slerp(Quaternion.IDENTITY, extension))
	_needle.rotation.z = -0.94 + 1.81 * smoothstep(0.0, 0.26, _cast_age) - 1.54 * block
	_glass.emission = Color("ffac41").lerp(Color("23c5ff"), block)
	_glass.emission_energy_multiplier = 1.1 + 0.9 * maxf(block, thrust)


func _drum(radius: float, height: float, taper := 0.0) -> CylinderMesh:
	var drum := CylinderMesh.new()
	drum.top_radius = radius - taper
	drum.bottom_radius = radius
	drum.height = height
	drum.radial_segments = 36
	drum.rings = 1
	return drum


func _mount(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _build_focus() -> void:
	_cuff = Node3D.new()
	_cuff.name = "Escapement"
	_hand._elbow.add_child(_cuff)
	_cuff.position = _hand._wrist.position
	_cuff.quaternion = Quaternion(Vector3.UP, _cuff.position.normalized())
	var face := Node3D.new()
	_cuff.add_child(face)
	face.rotation.y = -0.32
	face.position = face.basis * Vector3(0, -0.106, 0.112)
	var gold := Finishes.metal("dfac5b", 0.30, 0.72)
	var enamel := Finishes.metal("153436", 0.34, 0.29)
	gold.set_shader_parameter("rigid_wear", true)
	enamel.set_shader_parameter("rigid_wear", true)
	# Bake the bezel, chapter ring, band and pins into two rigid surfaces.
	var trim := SurfaceTool.new()
	var body := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strap := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.112))
	body.append_from(_drum(0.111, 0.092, 0.004), 0, strap)
	for y in [-0.044, 0.044]:
		strap.origin.y = y
		trim.append_from(_drum(0.113, 0.007), 0, strap)
	var outward := Basis(Vector3.RIGHT, PI * 0.5)
	trim.append_from(_drum(0.073, 0.041, 0.008), 0, Transform3D(outward, Vector3.ZERO))
	body.append_from(_drum(0.059, 0.006), 0, Transform3D(outward, Vector3(0, 0, 0.021)))
	trim.append_from(_drum(0.012, 0.011), 0, Transform3D(outward, Vector3(0, 0, 0.029)))
	var tick := BoxMesh.new()
	tick.size = Vector3(0.0035, 0.009, 0.003)
	for i in 32:
		var axis := Basis(Vector3.BACK, i * TAU / 32.0)
		var major := i % 4 == 0
		var center := axis * Vector3(0, 0.046 if major else 0.05, 0.025)
		if major:
			axis = axis.scaled_local(Vector3(1.7, 1.9, 1))
		trim.append_from(tick, 0, Transform3D(axis, center))
	_mount(face, trim.commit(), gold)
	_mount(face, body.commit(), enamel)
	_glass = StandardMaterial3D.new()
	_glass.emission_enabled = true
	_glass.albedo_color = Color("382c22")
	_glass.roughness = 0.19
	_needle = Node3D.new()
	face.add_child(_needle)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.055
	ring.outer_radius = 0.058
	ring.rings = 44
	ring.ring_segments = 6
	_mount(face, ring, _glass).transform = Transform3D(outward, Vector3(0, 0, 0.024))
	var pin := BoxMesh.new()
	pin.size = Vector3(0.004, 0.063, 0.003)
	_mount(_needle, pin, _glass).position = Vector3(0, 0.013, 0.029)
	var pivot := _mount(face, _drum(0.008, 0.005, 0.002), _glass)
	pivot.transform = Transform3D(outward, Vector3(0, 0, 0.035))
