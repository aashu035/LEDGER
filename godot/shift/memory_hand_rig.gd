extends Node3D
## Articulated first-person hand rig for memory extraction and deposit gestures.
## A skinned hand uses 15 phalangeal bones under a wrist root. The shoulder
## and elbow are viewmodel pivots, with the gesture driven by a tween.

signal gesture_phase_changed(phase: StringName)
signal gesture_completed(action: StringName)

const GRIP := Vector3(-0.026, 0.249, -0.135)
const REST := Vector3(0.47, -0.55, -0.205)
const WRIST_ANGLE := Vector3(0.25, 0.49, 0.17)
const REST_JOINTS := preload("res://shift/hand_pivots.gd").JOINTS
const Finishes := preload("res://shift/finishes.gd")
const GOLD := Color(1.0, 0.61, 0.17)

var _shoulder: Node3D
var _elbow: Node3D
var _wrist: Node3D
var _palm: Node3D
var _skeleton: Skeleton3D
var _memory_orb: MeshInstance3D
var _glow: OmniLight3D
var _origin: Vector3
var _gesture: Tween
var _is_busy := false


func _ready() -> void:
	_build_rig()
	visible = true


func _build_rig() -> void:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shift/skin.gdshader")
	skin.set_shader_parameter("hand", true)
	var sleeve := Finishes.wool("302828")
	var linen := Finishes.wool("e5d5bd")
	var cuff := Finishes.metal("755235",0.42,0.62)

	_shoulder = Node3D.new()
	_shoulder.name = "ShoulderPivot"
	_shoulder.position = REST
	_shoulder.scale = Vector3.ONE * 0.71
	add_child(_shoulder)

	_elbow = Node3D.new()
	_elbow.name = "ElbowPivot"
	_elbow.position = Vector3(0, 0.14, -0.32)
	_shoulder.add_child(_elbow)
	_wrist = Node3D.new()
	_wrist.name = "WristPivot"
	_wrist.position = Vector3(-0.075, 0.14, -0.29)
	_wrist.rotation = WRIST_ANGLE
	_elbow.add_child(_wrist)

	# Extend the tapered sleeve past the viewport throughout the reach.
	var axis := Node3D.new()
	axis.name = "SleeveAxis"
	axis.position = _wrist.position
	axis.quaternion = Quaternion(Vector3.UP, _wrist.position.normalized())
	_elbow.add_child(axis)

	_band(axis, "Wool", -0.78, 1.31, 0.094, 0.16, sleeve)
	_band(axis, "TurnedCuff", -0.103, 0.19, 0.099, 0.11, sleeve)
	_band(axis, "Linen", 0.009, 0.049, 0.088, 0.098, linen)
	_band(axis, "Fold", 0.026, 0.011, 0.093, 0.093, linen)
	_band(axis, "Overlock", 0.016, 0.003, 0.092, 0.093, linen)
	_band(axis, "WristSeal", -0.033, 0.018, 0.103, 0.103, cuff)
	_band(axis, "Welt", -0.179, 0.023, 0.115, 0.116, sleeve)
	_band(axis, "Piping", -0.056, 0.004, 0.105, 0.105, cuff)
	for i in 26:
		var stitch := _sphere("Stitch", Vector3(0.006,0.002,0.002), cuff)
		stitch.position = Vector3(0,-0.159,0.109).rotated(Vector3.UP, i * TAU / 26)
		stitch.rotation.y = i * TAU / 26
		axis.add_child(stitch)

	_palm = Node3D.new()
	_palm.name = "Palm"
	_palm.position = Vector3(0, 0, -0.055)
	_wrist.add_child(_palm)
	_skeleton = Skeleton3D.new()
	_skeleton.name = "HandSkeleton"
	_wrist.add_child(_skeleton)
	_skeleton.add_bone("Wrist")
	for i in REST_JOINTS.size():
		var parent := 0 if i % 3 == 0 else i
		var start: Vector3 = Vector3.ZERO if parent == 0 else REST_JOINTS[parent - 1]
		var bone := _skeleton.add_bone("Digit%d_%d" % [i / 3, i % 3])
		_skeleton.set_bone_parent(bone, parent)
		_skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, REST_JOINTS[i] - start))
	_skeleton.reset_bone_poses()
	var hand := MeshInstance3D.new()
	hand.name = "ExtractionHand"
	hand.mesh = preload("res://shift/hand.res")
	hand.material_override = skin
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.skin = _skeleton.create_skin_from_rest_transforms()
	_skeleton.add_child(hand)
	hand.skeleton = ^".."
	_set_grasp(0.0)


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


func _band(parent: Node3D, part: String, y: float, height: float, top: float, bottom: float, finish: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.name = part
	instance.mesh = mesh
	instance.position.y = y
	instance.material_override = finish
	parent.add_child(instance)


func play_extraction(source: Node3D) -> void:
	if _is_busy:
		return
	_start_gesture()
	gesture_phase_changed.emit(&"reach")
	_gesture.tween_property(_shoulder, "position", Vector3(0.24, -0.34, -0.39), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_shoulder, "rotation:z", deg_to_rad(-8.0), 0.42)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(-13.0), 0.42)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"touch"))
	# Hide the orbit and bring its light into the moving palm on the same
	# tween as the fingers. Killing the gesture also cancels the transfer.
	_gesture.tween_callback(func():
		_create_memory_orb()
		_origin = source.global_position
		_memory_orb.global_position = _origin
		source.visible = false
	)
	_gesture.tween_method(_draw_to_palm, 0.0, 1.0, 0.24)
	_gesture.parallel().tween_property(_wrist, "rotation:x", deg_to_rad(-12.0), 0.24)
	_gesture.parallel().tween_property(_wrist, "rotation:z", deg_to_rad(6.0), 0.24)
	_gesture.parallel().tween_method(_set_grasp, 0.0, 0.05, 0.24)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"grasp"))
	_gesture.tween_method(_set_grasp, 0.05, 0.68, 0.28)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"pull"))
	_gesture.tween_property(_shoulder, "position", Vector3(0.33, -0.38, -0.125), 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(4.0), 0.48)
	_gesture.parallel().tween_property(_wrist, "rotation:x", deg_to_rad(10.0), 0.48)
	_gesture.chain().tween_interval(0.18)
	_gesture.tween_property(_shoulder, "rotation:z", 0.0, 0.34)
	_gesture.parallel().tween_property(_wrist, "rotation:z", WRIST_ANGLE.z, 0.34)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"memory_held"))
	_finish_gesture(&"extraction")


func play_deposit(well: Vector3) -> void:
	if _is_busy:
		return
	_start_gesture()
	gesture_phase_changed.emit(&"position")
	_gesture.tween_property(_shoulder, "position", Vector3(0.23, -0.47, -0.34), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gesture.parallel().tween_property(_wrist, "rotation:x", deg_to_rad(-18.0), 0.34)
	_gesture.parallel().tween_property(_elbow, "rotation:x", deg_to_rad(-7.0), 0.34)
	_gesture.chain().tween_callback(func(): gesture_phase_changed.emit(&"release"))
	_gesture.tween_callback(func():
		_origin = _memory_orb.global_position
	)
	_gesture.tween_method(func(t: float):
		_memory_orb.global_position = _origin.lerp(well, t) + Vector3.UP * sin(PI * t) * 0.16
	, 0.0, 1.0, 0.3)
	_gesture.parallel().tween_method(_set_grasp, 0.68, 0.0, 0.3)
	_gesture.tween_callback(_remove_memory_orb)
	_gesture.tween_property(_wrist, "rotation", WRIST_ANGLE, 0.26)
	_gesture.parallel().tween_property(_elbow, "rotation", Vector3.ZERO, 0.34)
	_gesture.parallel().tween_property(_shoulder, "position", REST, 0.34)
	_gesture.tween_callback(func(): gesture_phase_changed.emit(&"empty_hand"))
	_finish_gesture(&"deposit")


func _draw_to_palm(progress: float) -> void:
	_memory_orb.global_position = _origin.lerp(_palm.to_global(GRIP), progress)


func restore_memory() -> void:
	_create_memory_orb()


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


func _set_grasp(amount: float) -> void:
	# MCP, PIP and DIP joints curl together with a slight ulnar bias.
	for digit in range(1, 5):
		var base := 1 + 3 * digit
		var curl := lerpf(0.12, 0.38, amount / 0.68) * (0.82 + digit * 0.055)
		_skeleton.set_bone_pose_rotation(base, Quaternion(Vector3.RIGHT, curl * 0.65 + digit * 0.058))
		_skeleton.set_bone_pose_rotation(base + 1, Quaternion(Vector3.RIGHT, curl * 0.84 + 0.105))
		_skeleton.set_bone_pose_rotation(base + 2, Quaternion(Vector3.RIGHT, curl * 0.56))
	_skeleton.set_bone_pose_rotation(1, Quaternion(Vector3.UP, amount * 0.19 + 0.016))
	_skeleton.set_bone_pose_rotation(2, Quaternion(Vector3.RIGHT, amount * 0.39))
	_skeleton.set_bone_pose_rotation(3, Quaternion(Vector3.UP, amount * 0.25))


func _create_memory_orb() -> void:
	if is_instance_valid(_memory_orb):
		_memory_orb.queue_free()
	var orb_material := Finishes.memory()
	_memory_orb = _sphere("HeldMemory", Vector3(0.06, 0.06, 0.06), orb_material)
	_memory_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_memory_orb.position = GRIP
	_palm.add_child(_memory_orb)
	_glow = OmniLight3D.new()
	_glow.light_color = GOLD
	_memory_orb.add_child(_glow)
	_process(0.0)


func _process(_delta: float) -> void:
	if is_instance_valid(_glow):
		_glow.light_energy = 0.028 * scale.x * scale.x
		_glow.omni_range = 0.55 * scale.x


func _remove_memory_orb() -> void:
	if is_instance_valid(_memory_orb):
		_memory_orb.queue_free()
	_memory_orb = null


func reset_pose() -> void:
	if is_instance_valid(_gesture) and _gesture.is_running():
		_gesture.kill()
	_is_busy = false
	if is_instance_valid(_shoulder):
		_shoulder.position = REST
		_shoulder.scale = Vector3.ONE * 0.71
		_shoulder.rotation = Vector3.ZERO
	if is_instance_valid(_elbow):
		_elbow.rotation = Vector3.ZERO
	if is_instance_valid(_wrist):
		_wrist.rotation = WRIST_ANGLE
	_set_grasp(0.0)
	_remove_memory_orb()
