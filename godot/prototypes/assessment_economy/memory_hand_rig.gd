extends Node3D
## Articulated first-person hand rig for memory extraction and deposit gestures.
## Segment joints are independent pivots so the hand can be retargeted to an
## approved Imara skeleton later; this is not presented as mocap data.

signal gesture_phase_changed(phase: StringName)
signal gesture_completed(action: StringName)

const SKIN := Color(0.68, 0.50, 0.41)
const SKIN_LIGHT := Color(0.78, 0.63, 0.53)
const SLEEVE := Color(0.13, 0.15, 0.17)
const CUFF := Color(0.34, 0.25, 0.13)
const GOLD := Color(1.0, 0.61, 0.17)

var _shoulder: Node3D
var _elbow: Node3D
var _wrist: Node3D
var _palm: Node3D
var _finger_roots: Array[Node3D] = []
var _finger_joints: Array[Node3D] = []
var _thumb_root: Node3D
var _memory_orb: MeshInstance3D
var _gesture: Tween
var _is_busy := false


func _ready() -> void:
	_build_rig()
	visible = true


func _build_rig() -> void:
	var skin := _material(SKIN, 0.76, 0.0)
	var skin_light := _material(SKIN_LIGHT, 0.72, 0.0)
	var sleeve := _material(SLEEVE, 0.91, 0.0)
	var cuff := _material(CUFF, 0.44, 0.58)

	_shoulder = Node3D.new()
	_shoulder.name = "ShoulderPivot"
	_shoulder.position = Vector3(0.38, 0.16, -0.34)
	_shoulder.scale = Vector3(0.68, 0.68, 0.68)
	add_child(_shoulder)

	var upper := _capsule("UpperArm", 0.092, 0.62, sleeve)
	upper.position = Vector3(0.0, -0.15, -0.09)
	upper.rotation.x = deg_to_rad(42.0)
	# The upper-arm sleeve sits too close to the first-person camera and becomes
	# an oversized foreground slab; keep its pivot in the rig, but do not render it.
	upper.visible = false
	_shoulder.add_child(upper)

	_elbow = Node3D.new()
	_elbow.name = "ElbowPivot"
	_elbow.position = Vector3(0.0, -0.29, -0.24)
	_shoulder.add_child(_elbow)
	var elbow_joint := _sphere("ElbowJoint", Vector3(0.012, 0.012, 0.012), skin)
	elbow_joint.visible = false
	_elbow.add_child(elbow_joint)

	var forearm := _capsule("Forearm", 0.078, 0.54, skin)
	forearm.position = Vector3(0.0, -0.12, -0.12)
	forearm.rotation.x = deg_to_rad(45.0)
	forearm.scale = Vector3(0.52, 0.52, 0.52)
	_elbow.add_child(forearm)

	_wrist = Node3D.new()
	_wrist.name = "WristPivot"
	_wrist.position = Vector3(0.0, -0.24, -0.24)
	_elbow.add_child(_wrist)

	var wrist_cuff := _torus("WristSeal", 0.064, 0.079, cuff)
	wrist_cuff.rotation.x = PI * 0.5
	wrist_cuff.position = Vector3(0.0, 0.0, -0.025)
	_wrist.add_child(wrist_cuff)

	_palm = Node3D.new()
	_palm.name = "Palm"
	_palm.position = Vector3(0.0, -0.035, -0.10)
	_wrist.add_child(_palm)
	var palm_mesh := _sphere("PalmMesh", Vector3(0.135, 0.072, 0.205), skin)
	palm_mesh.position.z = -0.075
	_palm.add_child(palm_mesh)

	# Four tapered finger chains; each link has its own pivot and rounded mesh.
	var finger_x := [-0.091, -0.031, 0.031, 0.091]
	var lengths := [0.19, 0.225, 0.21, 0.17]
	for i in range(4):
		var finger := Node3D.new()
		finger.name = "Finger%d" % i
		finger.position = Vector3(finger_x[i], 0.0, -0.19)
		_palm.add_child(finger)
		_finger_roots.append(finger)
		_build_finger_chain(finger, lengths[i], skin, skin_light)

	_thumb_root = Node3D.new()
	_thumb_root.name = "ThumbRoot"
	_thumb_root.position = Vector3(-0.128, 0.0, -0.045)
	_thumb_root.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(-33.0), deg_to_rad(-24.0))
	_palm.add_child(_thumb_root)
	_build_thumb_chain(_thumb_root, skin, skin_light)


func _build_finger_chain(root: Node3D, total_length: float, skin: Material, skin_light: Material) -> void:
	var lengths := [total_length * 0.42, total_length * 0.34, total_length * 0.24]
	var cursor := root
	for i in range(lengths.size()):
		var segment := _capsule("Phalanx%d" % i, 0.027 - float(i) * 0.0035, lengths[i], skin)
		segment.rotation.x = PI * 0.5
		segment.position.z = -lengths[i] * 0.5
		cursor.add_child(segment)
		var joint := Node3D.new()
		joint.name = "Joint%d" % i
		joint.position.z = -lengths[i]
		cursor.add_child(joint)
		if i < lengths.size() - 1:
			_finger_joints.append(joint)
			cursor = joint
		else:
			var nail := _sphere("Nail", Vector3(0.018, 0.007, 0.026), skin_light)
			nail.position = Vector3(0.0, 0.018, -0.006)
			joint.add_child(nail)


func _build_thumb_chain(root: Node3D, skin: Material, skin_light: Material) -> void:
	var first := _capsule("ThumbProximal", 0.035, 0.16, skin)
	first.rotation.x = PI * 0.5
	first.rotation.z = deg_to_rad(-16.0)
	first.position.z = -0.08
	root.add_child(first)
	var mid := Node3D.new()
	mid.name = "ThumbJoint"
	mid.position.z = -0.15
	root.add_child(mid)
	var second := _capsule("ThumbDistal", 0.027, 0.13, skin)
	second.rotation.x = PI * 0.5
	second.position.z = -0.065
	mid.add_child(second)
	var nail := _sphere("ThumbNail", Vector3(0.021, 0.007, 0.027), skin_light)
	nail.position = Vector3(0.0, 0.018, -0.012)
	mid.add_child(nail)


func _capsule(node_name: String, radius: float, length: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length, radius * 2.0)
	mesh.radial_segments = 16
	mesh.rings = 8
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return instance


func _sphere(node_name: String, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.scale = dimensions
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return instance


func _torus(node_name: String, inner: float, outer: float, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 24
	mesh.ring_segments = 8
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func play_extraction() -> void:
	if _is_busy:
		return
	_start_gesture()
	gesture_phase_changed.emit(&"reach")
	_gesture.tween_property(_shoulder, "position:z", -0.72, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_shoulder, "rotation:z", deg_to_rad(-8.0), 0.42)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(-13.0), 0.42)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"touch"))
	_gesture.tween_property(_wrist, "rotation:x", deg_to_rad(-12.0), 0.24)
	_gesture.parallel().tween_property(_wrist, "rotation:z", deg_to_rad(6.0), 0.24)
	_curl_fingers(0.05, 0.24)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"grasp"))
	_gesture.tween_property(_thumb_root, "rotation", Vector3(deg_to_rad(-28.0), deg_to_rad(-14.0), deg_to_rad(-8.0)), 0.28)
	_curl_fingers(0.68, 0.28)
	_gesture.chain().tween_callback(_create_memory_orb)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"pull"))
	_gesture.tween_property(_shoulder, "position:z", -0.18, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(12.0), 0.48)
	_gesture.parallel().tween_property(_wrist, "rotation:x", deg_to_rad(10.0), 0.48)
	_gesture.chain().tween_interval(0.18)
	_gesture.tween_property(_shoulder, "rotation:z", 0.0, 0.34)
	_gesture.parallel().tween_property(_wrist, "rotation:z", 0.0, 0.34)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"memory_held"))
	_finish_gesture(&"extraction")


func play_deposit() -> void:
	if _is_busy:
		return
	_start_gesture()
	gesture_phase_changed.emit(&"position")
	_gesture.tween_property(_shoulder, "position:z", -0.48, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_wrist, "rotation:x", deg_to_rad(-18.0), 0.34)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(-7.0), 0.34)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"release"))
	_curl_fingers(0.0, 0.3)
	_gesture.tween_property(_thumb_root, "rotation", Vector3(deg_to_rad(-12.0), deg_to_rad(-33.0), deg_to_rad(-24.0)), 0.3)
	_gesture.tween_callback(_remove_memory_orb)
	_gesture.tween_property(_wrist, "rotation:x", 0.0, 0.26)
	_gesture.parallel().tween_property(_shoulder, "position:z", -0.18, 0.34)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"empty_hand"))
	_finish_gesture(&"deposit")


func set_memory_visible(enabled: bool) -> void:
	if is_instance_valid(_memory_orb):
		_memory_orb.visible = enabled


func _start_gesture() -> void:
	if is_instance_valid(_gesture) and _gesture.is_running():
		_gesture.kill()
	_is_busy = true
	_gesture = create_tween()
	_gesture.set_trans(Tween.TRANS_SINE)
	_gesture.set_ease(Tween.EASE_IN_OUT)


func _finish_gesture(action: StringName) -> void:
	_gesture.finished.connect(func():
		_is_busy = false
		gesture_completed.emit(action)
	)


func _curl_fingers(amount: float, duration: float) -> void:
	var curl := deg_to_rad(52.0 * clampf(amount, 0.0, 1.0))
	for finger in _finger_roots:
		_gesture.parallel().tween_property(finger, "rotation:x", curl, duration)
	for joint in _finger_joints:
		_gesture.parallel().tween_property(joint, "rotation:x", curl * 0.72, duration)
	_gesture.parallel().tween_property(
		_thumb_root, "rotation:x",
		lerpf(deg_to_rad(-12.0), deg_to_rad(-38.0), amount),
		duration
	)


func _create_memory_orb() -> void:
	if is_instance_valid(_memory_orb):
		_memory_orb.queue_free()
	var orb_material := _material(GOLD, 0.18, 0.35)
	orb_material.emission_enabled = true
	orb_material.emission = GOLD
	orb_material.emission_energy_multiplier = 2.8
	_memory_orb = _sphere("HeldMemory", Vector3(0.075, 0.075, 0.075), orb_material)
	_memory_orb.position = Vector3(0.0, 0.035, -0.30)
	_palm.add_child(_memory_orb)


func _remove_memory_orb() -> void:
	if is_instance_valid(_memory_orb):
		_memory_orb.queue_free()
	_memory_orb = null


func reset_pose() -> void:
	if is_instance_valid(_gesture) and _gesture.is_running():
		_gesture.kill()
	_is_busy = false
	if is_instance_valid(_shoulder):
		_shoulder.position = Vector3(0.38, 0.16, -0.34)
		_shoulder.scale = Vector3(0.68, 0.68, 0.68)
		_shoulder.rotation = Vector3.ZERO
	if is_instance_valid(_elbow):
		_elbow.rotation = Vector3.ZERO
	if is_instance_valid(_wrist):
		_wrist.rotation = Vector3.ZERO
	for finger in _finger_roots:
		finger.rotation = Vector3.ZERO
	for joint in _finger_joints:
		joint.rotation = Vector3.ZERO
	if is_instance_valid(_thumb_root):
		_thumb_root.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(-33.0), deg_to_rad(-24.0))
	_remove_memory_orb()
