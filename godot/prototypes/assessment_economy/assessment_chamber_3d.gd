extends Node3D
## Standalone Assessment Chamber slice. No autoloads, files or persistent save.
## E = interact; WASD = move; mouse = look; Esc = release cursor.

const EconomyScript := preload("res://assessment_economy.gd")
const HandScript := preload("res://memory_hand_rig.gd")

const SUBJECT_POSITION := Vector3(-2.15, 0.0, -1.75)
const COUNTER_POSITION := Vector3(2.35, 0.0, -1.55)
const START_POSITION := Vector3(0.0, 0.0, 5.15)
const INTERACT_RADIUS := 2.9
const WALK_SPEED := 1.65
const SPRINT_SPEED := 4.55
const GROUND_ACCELERATION := 3.5
const GROUND_BRAKING := 3.0

var _economy: Variant
var _phase := "await_extraction"
var _player: CharacterBody3D
var _camera: Camera3D
var _hand_rig: Node3D
var _subject: Node3D
var _subject_head_pivot: Node3D
var _subject_memory: Node3D
var _counter: Node3D
var _hud: CanvasLayer
var _wallet_label: Label
var _account_label: Label
var _capacity_label: Label
var _objective_label: Label
var _status_label: Label
var _prompt_label: Label
var _choice_panel: Panel
var _capacity_button: Button
var _reserve_button: Button
var _mouse_captured := true
var _walk_clock := 0.0


func _ready() -> void:
	_economy = EconomyScript.new()
	_configure_input()
	_build_room()
	_build_characters_and_props()
	_build_player()
	_build_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_hud()


func _configure_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("interact", KEY_E)
	_add_key_action("reset_demo", KEY_R)


func _add_key_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _build_room() -> void:
	var world := WorldEnvironment.new()
	world.name = "ChamberAtmosphere"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.026, 0.034, 0.043)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.40, 0.43, 0.48)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.08
	world.environment = environment
	add_child(world)

	var key_light := DirectionalLight3D.new()
	key_light.name = "VaultSkylight"
	key_light.rotation_degrees = Vector3(-54.0, -28.0, 0.0)
	key_light.light_color = Color(0.65, 0.72, 0.79)
	key_light.light_energy = 0.48
	key_light.shadow_enabled = true
	add_child(key_light)

	var floor_material := _material(Color(0.13, 0.15, 0.17), 0.44, 0.12)
	floor_material.uv1_triplanar = true
	floor_material.uv1_world_triplanar = true
	floor_material.uv1_scale = Vector3(0.48, 0.48, 0.48)
	_add_cylinder("CircularStoneFloor", Vector3(0.0, -0.18, 0.0), 7.4, 0.36, floor_material, true, 80)

	var wall_material := _material(Color(0.105, 0.12, 0.14), 0.88, 0.04)
	wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall_material.uv1_triplanar = true
	wall_material.uv1_world_triplanar = true
	wall_material.uv1_scale = Vector3(0.30, 0.30, 0.30)
	_add_cylinder("CurvedArchiveWall", Vector3(0.0, 2.62, 0.0), 7.25, 5.25, wall_material, false, 96, false, false)

	var ceiling_material := _material(Color(0.045, 0.055, 0.064), 0.94, 0.0)
	_add_cylinder("VaultCeiling", Vector3(0.0, 5.28, 0.0), 7.22, 0.18, ceiling_material, false, 96)

	var brass := _material(Color(0.37, 0.25, 0.095), 0.38, 0.72)
	var dark_iron := _material(Color(0.075, 0.09, 0.105), 0.62, 0.48)
	var warm_stone := _material(Color(0.20, 0.19, 0.17), 0.82, 0.08)

	_add_torus("PerimeterBrassInlay", 6.35, 6.43, brass, Vector3(0.0, 0.012, 0.0), true)
	_add_torus("DaisLowerInlay", 1.96, 2.03, brass, Vector3(0.0, 0.025, -2.0), true)
	_add_cylinder("AssessmentDais", Vector3(0.0, 0.16, -2.0), 2.0, 0.32, warm_stone, true, 64)
	_add_cylinder("DaisUpperStep", Vector3(0.0, 0.37, -2.0), 1.68, 0.14, dark_iron, false, 64)
	_add_torus("DaisGoldSeam", 1.48, 1.53, brass, Vector3(0.0, 0.45, -2.0), true)

	# Rounded pillars and capitals; no cube-based room proxy.
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var x := cos(angle) * 5.65
		var z := sin(angle) * 5.65
		_add_cylinder("PillarShaft_%02d" % i, Vector3(x, 2.35, z), 0.24, 4.7, dark_iron, true, 24)
		_add_cylinder("PillarFoot_%02d" % i, Vector3(x, 0.22, z), 0.39, 0.24, brass, false, 32)
		_add_cylinder("PillarCapital_%02d" % i, Vector3(x, 4.62, z), 0.36, 0.22, brass, false, 32)
		_add_sphere("PillarLamp_%02d" % i, Vector3(x, 4.18, z), Vector3(0.075, 0.11, 0.075), _emissive(Color(0.66, 0.43, 0.20), 0.8))
		if i % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 4.0, z)
			lamp.light_color = Color(0.55, 0.40, 0.22)
			lamp.light_energy = 0.48
			lamp.omni_range = 4.2
			lamp.shadow_enabled = false
			add_child(lamp)

	var arch_material := _emissive(Color(0.36, 0.25, 0.11), 0.42)
	_add_torus("AssessorArch", 2.05, 2.18, arch_material, Vector3(0.0, 2.45, -6.45))
	_add_torus("ArchInnerRule", 1.78, 1.82, brass, Vector3(0.0, 2.45, -6.40))
	_add_sphere("ArchKeystone", Vector3(0.0, 4.56, -6.42), Vector3(0.16, 0.19, 0.16), arch_material)

	var arch_light := OmniLight3D.new()
	arch_light.position = Vector3(0.0, 3.25, -5.85)
	arch_light.light_color = Color(0.66, 0.42, 0.18)
	arch_light.light_energy = 0.65
	arch_light.omni_range = 5.0
	add_child(arch_light)


func _build_characters_and_props() -> void:
	_subject = Node3D.new()
	_subject.name = "AssessmentSubject"
	_subject.position = SUBJECT_POSITION
	_subject.rotation.y = PI
	add_child(_subject)
	_build_assessment_subject(_subject)

	_subject_memory = _build_memory_core()
	_subject_memory.name = "AssessmentSubjectMemory"
	_subject_memory.position = Vector3(0.46, 1.52, -0.19)
	_subject.add_child(_subject_memory)

	var subject_light := OmniLight3D.new()
	subject_light.position = SUBJECT_POSITION + Vector3(0.45, 1.75, 0.2)
	subject_light.light_color = Color(0.89, 0.59, 0.22)
	subject_light.light_energy = 0.5
	subject_light.omni_range = 2.8
	add_child(subject_light)

	_counter = Node3D.new()
	_counter.name = "DepositCounter"
	_counter.position = COUNTER_POSITION
	add_child(_counter)
	var dark_wood := _material(Color(0.16, 0.12, 0.09), 0.78, 0.0)
	var bronze := _material(Color(0.34, 0.24, 0.095), 0.42, 0.7)
	_add_cylinder_to(_counter, "CounterPedestal", Vector3(0.0, 0.48, 0.0), 0.54, 0.96, dark_wood, true, 48)
	_add_cylinder_to(_counter, "CounterTop", Vector3(0.0, 1.0, 0.0), 0.86, 0.13, bronze, true, 64)
	_add_torus_to(_counter, "CounterRim", 0.78, 0.82, bronze, Vector3(0.0, 1.08, 0.0), true)
	_add_cylinder_to(_counter, "LedgerWell", Vector3(0.0, 1.12, 0.0), 0.27, 0.035, _emissive(Color(0.66, 0.43, 0.18), 0.9), false, 48)
	_add_torus_to(_counter, "LedgerSlotRing", 0.36, 0.39, bronze, Vector3(0.0, 1.15, 0.0), true)

	var terminal_light := OmniLight3D.new()
	terminal_light.position = COUNTER_POSITION + Vector3(0.0, 1.35, 0.0)
	terminal_light.light_color = Color(0.78, 0.52, 0.23)
	terminal_light.light_energy = 0.56
	terminal_light.omni_range = 2.6
	add_child(terminal_light)


func _build_assessment_subject(parent: Node3D) -> void:
	var coat := _material(Color(0.12, 0.15, 0.16), 0.92, 0.0)
	var coat_light := _material(Color(0.20, 0.20, 0.18), 0.9, 0.0)
	var skin := _material(Color(0.48, 0.33, 0.25), 0.8, 0.0)
	var hair := _material(Color(0.07, 0.065, 0.06), 0.93, 0.0)
	var brass := _material(Color(0.36, 0.25, 0.10), 0.44, 0.62)

	_add_capsule_to(parent, "AssessmentSubjectBody", Vector3(0.0, 0.94, 0.0), 0.34, 1.18, coat)
	var subject_collision := StaticBody3D.new()
	subject_collision.name = "AssessmentSubjectCollision"
	subject_collision.collision_layer = 1
	subject_collision.collision_mask = 0
	var subject_collision_shape := CollisionShape3D.new()
	subject_collision_shape.name = "CollisionShape3D"
	var subject_capsule := CapsuleShape3D.new()
	subject_capsule.radius = 0.31
	subject_capsule.height = 1.18
	subject_collision_shape.shape = subject_capsule
	subject_collision_shape.position = Vector3(0.0, 0.94, 0.0)
	subject_collision.add_child(subject_collision_shape)
	parent.add_child(subject_collision)
	_add_sphere_to(parent, "AssessmentSubjectChest", Vector3(0.0, 1.18, 0.04), Vector3(0.37, 0.38, 0.23), coat_light)
	_add_capsule_to(parent, "AssessmentSubjectNeck", Vector3(0.0, 1.49, 0.02), 0.075, 0.18, skin)

	# Head group has its own pivot so the extraction leaves a readable physical reaction.
	_subject_head_pivot = Node3D.new()
	_subject_head_pivot.name = "AssessmentSubjectHeadPivot"
	_subject_head_pivot.position = Vector3(0.0, 1.74, 0.025)
	parent.add_child(_subject_head_pivot)
	_add_sphere_to(_subject_head_pivot, "AssessmentSubjectHead", Vector3.ZERO, Vector3(0.205, 0.25, 0.20), skin)
	_add_sphere_to(_subject_head_pivot, "AssessmentSubjectHair", Vector3(0.0, 0.16, 0.02), Vector3(0.215, 0.12, 0.21), hair)
	_add_sphere_to(_subject_head_pivot, "AssessmentSubjectFringe", Vector3(0.0, 0.075, -0.145), Vector3(0.19, 0.075, 0.09), hair)

	var eye_white := _material(Color(0.74, 0.70, 0.61), 0.48, 0.0)
	var eye_dark := _material(Color(0.045, 0.043, 0.04), 0.38, 0.0)
	var brow_material := _material(Color(0.09, 0.075, 0.063), 0.88, 0.0)
	var mouth_material := _material(Color(0.16, 0.09, 0.075), 0.78, 0.0)
	for side in [-1.0, 1.0]:
		_add_sphere_to(_subject_head_pivot, "AssessmentSubjectEyeWhite_%s" % side, Vector3(side * 0.073, 0.025, -0.173), Vector3(0.029, 0.022, 0.013), eye_white)
		_add_sphere_to(_subject_head_pivot, "AssessmentSubjectPupil_%s" % side, Vector3(side * 0.073, 0.024, -0.187), Vector3(0.011, 0.014, 0.008), eye_dark)
		_add_sphere_to(_subject_head_pivot, "AssessmentSubjectBrow_%s" % side, Vector3(side * 0.073, 0.065, -0.178), Vector3(0.045, 0.009, 0.012), brow_material)
	_add_sphere_to(_subject_head_pivot, "AssessmentSubjectNose", Vector3(0.0, -0.015, -0.205), Vector3(0.028, 0.038, 0.03), skin)
	_add_sphere_to(_subject_head_pivot, "AssessmentSubjectMouth", Vector3(0.0, -0.075, -0.199), Vector3(0.046, 0.008, 0.009), mouth_material)

	for side in [-1.0, 1.0]:
		_add_capsule_to(parent, "AssessmentSubjectUpperArm_%s" % side, Vector3(side * 0.38, 1.16, 0.0), 0.095, 0.62, coat)
		_add_sphere_to(parent, "AssessmentSubjectHand_%s" % side, Vector3(side * 0.39, 0.79, 0.02), Vector3(0.075, 0.09, 0.06), skin)
		_add_capsule_to(parent, "AssessmentSubjectLeg_%s" % side, Vector3(side * 0.16, 0.36, 0.0), 0.13, 0.68, coat)
	_add_torus_to(parent, "AssessmentSubjectSealPin", 0.045, 0.06, brass, Vector3(0.12, 1.31, -0.21))


func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Imara"
	_player.position = START_POSITION
	_player.collision_layer = 2
	_player.collision_mask = 1
	_player.floor_max_angle = deg_to_rad(46.0)
	_player.floor_snap_length = 0.25

	var collision := CollisionShape3D.new()
	collision.name = "BodyCollision"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.62
	collision.shape = capsule
	collision.position.y = 0.82
	_player.add_child(collision)

	var head := Node3D.new()
	head.name = "Head"
	head.position.y = 1.52
	_player.add_child(head)
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 76.0
	_camera.near = 0.035
	_camera.far = 48.0
	_camera.current = true
	head.add_child(_camera)

	_hand_rig = HandScript.new() as Node3D
	_hand_rig.name = "ImaraMemoryHandRig"
	_camera.add_child(_hand_rig)
	_hand_rig.connect("gesture_phase_changed", Callable(self, "_on_hand_phase_changed"))
	_hand_rig.connect("gesture_completed", Callable(self, "_on_hand_gesture_completed"))
	add_child(_player)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "AssessmentHUD"
	_hud.layer = 10
	add_child(_hud)

	var root := Control.new()
	root.name = "Overlay"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root)

	var title := _make_label(root, "THE ASSESSOR'S QUARTER   /   MEMORY EXCHANGE", Vector2(34, 22), Vector2(570, 22), 12, Color(0.77, 0.69, 0.54))
	title.name = "Title"
	var objective_back := _make_panel(root, Vector2(28, 54), Vector2(390, 90), Color(0.025, 0.032, 0.039, 0.68))
	_objective_label = _make_label(objective_back, "OBJECTIVE", Vector2(16, 12), Vector2(360, 24), 17, Color(0.89, 0.86, 0.78))
	var objective_detail := _make_label(objective_back, "Find the consenting assessment subject and extract the surrendered core memory.", Vector2(16, 43), Vector2(356, 34), 11, Color(0.64, 0.66, 0.66))
	objective_detail.name = "ObjectiveDetail"

	var account_back := _make_panel(root, Vector2(740, 22), Vector2(510, 96), Color(0.025, 0.032, 0.039, 0.68))
	_wallet_label = _make_label(account_back, "MARKS   0", Vector2(16, 12), Vector2(145, 24), 15, Color(0.88, 0.77, 0.54))
	_account_label = _make_label(account_back, "ACCOUNT   6", Vector2(174, 12), Vector2(145, 24), 15, Color(0.80, 0.81, 0.79))
	_capacity_label = _make_label(account_back, "CAPACITY   1", Vector2(340, 12), Vector2(150, 24), 15, Color(0.76, 0.79, 0.82))
	var account_note := _make_label(account_back, "PROTOTYPE ACCOUNT   /   NO PERSISTENT SAVE", Vector2(16, 53), Vector2(465, 18), 9, Color(0.48, 0.54, 0.56))
	account_note.name = "AccountDisclaimer"

	_status_label = _make_label(root, "The assessment subject is waiting.", Vector2(180, 570), Vector2(920, 36), 16, Color(0.89, 0.85, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_label = _make_label(root, "", Vector2(300, 620), Vector2(680, 28), 13, Color(0.95, 0.78, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	var controls := _make_label(root, "WASD  MOVE     MOUSE  LOOK     E  INTERACT     ESC  CURSOR", Vector2(34, 680), Vector2(600, 18), 9, Color(0.48, 0.54, 0.57))
	controls.name = "Controls"

	_choice_panel = _make_panel(root, Vector2(340, 215), Vector2(600, 230), Color(0.025, 0.033, 0.041, 0.94))
	_choice_panel.name = "EconomicChoicePanel"
	_choice_panel.visible = false
	var choice_title := _make_label(_choice_panel, "THE ACCOUNT IS SETTLED", Vector2(24, 18), Vector2(550, 36), 23, Color(0.91, 0.86, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	choice_title.name = "ChoiceTitle"
	var choice_detail := _make_label(_choice_panel, "Six marks remain. Spend now, or hold them in reserve.", Vector2(35, 61), Vector2(530, 36), 12, Color(0.67, 0.69, 0.68), HORIZONTAL_ALIGNMENT_CENTER)
	choice_detail.name = "ChoiceDetail"
	_capacity_button = _make_button(_choice_panel, "BUY CAPACITY   /   4 MARKS", Vector2(34, 112), Vector2(252, 52))
	_capacity_button.name = "CapacityChoice"
	_capacity_button.pressed.connect(_choose_capacity)
	_reserve_button = _make_button(_choice_panel, "HOLD MARKS IN RESERVE", Vector2(312, 112), Vector2(252, 52))
	_reserve_button.name = "ReserveChoice"
	_reserve_button.pressed.connect(_choose_reserve)


func _make_label(parent: Control, text_value: String, at: Vector2, dimensions: Vector2, size: int, color: Color, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label


func _make_panel(parent: Control, at: Vector2, dimensions: Vector2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = at
	panel.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.36, 0.30, 0.22, 0.74)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(0.0)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _make_button(parent: Control, caption: String, at: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.16, 0.12)
	style.border_color = Color(0.49, 0.37, 0.20)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8.0)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_color_override("font_color", Color(0.92, 0.87, 0.76))
	button.add_theme_font_size_override("font_size", 11)
	parent.add_child(button)
	return button


func _process(delta: float) -> void:
	_walk_clock += delta
	if is_instance_valid(_subject):
		_subject.position.y = sin(_walk_clock * 1.1) * 0.012
	if is_instance_valid(_subject_memory):
		_subject_memory.rotation.y += delta * 0.62
		_subject_memory.position.y = 1.52 + sin(_walk_clock * 1.5) * 0.065
	_update_prompt()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var direction_input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var local := Vector3(direction_input.x, 0.0, direction_input.y)
	var desired := (_player.global_basis * local)
	desired.y = 0.0
	if not desired.is_zero_approx():
		desired = desired.normalized()
	var max_speed := WALK_SPEED if not Input.is_action_pressed("sprint") else SPRINT_SPEED
	var target := desired * max_speed
	var horizontal := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	var rate := GROUND_ACCELERATION if not desired.is_zero_approx() else GROUND_BRAKING
	horizontal = horizontal.move_toward(target, rate * delta)
	_player.velocity.x = horizontal.x
	_player.velocity.z = horizontal.z
	if not _player.is_on_floor():
		_player.velocity.y -= 9.8 * delta
	else:
		_player.velocity.y = -0.5
	_player.move_and_slide()
	var radial := Vector2(_player.global_position.x, _player.global_position.z)
	if radial.length() > 6.7:
		radial = radial.normalized() * 6.7
		_player.global_position.x = radial.x
		_player.global_position.z = radial.y


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_mouse_captured = not _mouse_captured
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mouse_captured else Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and not _mouse_captured:
		_mouse_captured = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and _mouse_captured and is_instance_valid(_player):
		_player.rotate_y(-event.relative.x * 0.0023)
		_camera.rotate_x(-event.relative.y * 0.0020)
		_camera.rotation.x = clampf(_camera.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		_interact()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_reset_sandbox()
		get_viewport().set_input_as_handled()


func _interact() -> void:
	if _phase == "await_extraction" and _distance_to(_subject) <= INTERACT_RADIUS:
		_phase = "extracting"
		_status_label.text = "The consenting subject waits for the assessment."
		_hand_rig.call("play_extraction")
		_refresh_hud()
		return
	if _phase == "carrying_memory" and _distance_to(_counter) <= INTERACT_RADIUS:
		_phase = "depositing"
		_status_label.text = "The memory is lowered into the brass ledger well."
		_hand_rig.call("play_deposit")
		_refresh_hud()
		return
	if _phase == "account_due" and _distance_to(_counter) <= INTERACT_RADIUS:
		var problem: String = _economy.settle_account()
		if problem.is_empty():
			_phase = "choice"
			_status_label.text = "The account is settled. Six marks remain. Your next decision changes what Imara can carry."
			_choice_panel.visible = true
		else:
			_status_label.text = problem
		_refresh_hud()
		return
	_status_label.text = "Move closer to the person or counter before interacting."


func _distance_to(target: Node3D) -> float:
	if not is_instance_valid(target) or not is_instance_valid(_player):
		return INF
	return _player.global_position.distance_to(target.global_position)


func _on_hand_phase_changed(phase_name: StringName) -> void:
	match phase_name:
		&"reach":
			_status_label.text = "Her hand steadies. The memory is not a loose object yet."
		&"grasp":
			_status_label.text = "The memory tightens between the fingers."
		&"pull":
			_status_label.text = "The memory comes free."
		&"release":
			_status_label.text = "The seal accepts the memory."
		_:
			pass


func _on_hand_gesture_completed(action: StringName) -> void:
	if action == &"extraction" and _phase == "extracting":
		_phase = "carrying_memory"
		_subject_memory.visible = false
		# The clean tutorial extraction leaves its consenting subject composed.
		# Dahl's grief consequence is a separate Ledger Row / Memory Exchange beat.
		_status_label.text = "The consenting assessment subject remains composed. Carry the memory to the counter."
	elif action == &"deposit" and _phase == "depositing":
		var problem: String = _economy.deposit_assessment_memory("evt-demo-000001")
		if problem.is_empty():
			_phase = "account_due"
			_status_label.text = "12 marks credited. A 6-mark account is now due at the counter."
		else:
			_phase = "carrying_memory"
			_status_label.text = problem
			_hand_rig.call("set_memory_visible", true)
	_refresh_hud()


func _choose_capacity() -> void:
	if _phase != "choice":
		return
	var problem: String = _economy.buy_capacity_service()
	if not problem.is_empty():
		_status_label.text = problem
		return
	_phase = "capacity_bought"
	_choice_panel.visible = false
	_status_label.text = "Capacity expanded. Two marks remain. The reserve path is closed for this run."
	_refresh_hud()


func _choose_reserve() -> void:
	if _phase != "choice":
		return
	var problem: String = _economy.reserve_marks()
	if not problem.is_empty():
		_status_label.text = problem
		return
	_phase = "marks_reserved"
	_choice_panel.visible = false
	_status_label.text = "Six marks are held in reserve. This does not unlock a buy-back; access remains story-gated."
	_refresh_hud()


func _refresh_hud() -> void:
	if not is_instance_valid(_wallet_label):
		return
	var state: Dictionary = _economy.snapshot()
	_wallet_label.text = "MARKS   %d" % int(state["wallet_marks"])
	_account_label.text = "ACCOUNT   %d" % int(state["account_due"])
	_capacity_label.text = "CAPACITY   %d" % int(state["capacity_slots"])
	var objective := "Find the consenting assessment subject and extract the core memory."
	match _phase:
		"extracting":
			objective = "EXTRACTION IN PROGRESS"
		"carrying_memory":
			objective = "Carry the memory to the brass counter."
		"depositing":
			objective = "Deposit the memory"
		"account_due":
			objective = "Settle the 6-mark account."
		"choice":
			objective = "Choose: capacity now, or hold marks in reserve."
		"capacity_bought":
			objective = "Capacity increased by one slot."
		"marks_reserved":
			objective = "Marks held in reserve."
	_objective_label.text = objective
	_update_prompt()


func _update_prompt() -> void:
	if not is_instance_valid(_prompt_label):
		return
	var prompt := ""
	if _phase == "await_extraction" and _distance_to(_subject) <= INTERACT_RADIUS:
		prompt = "E   /   EXTRACT CORE MEMORY FROM SUBJECT"
	elif _phase == "carrying_memory" and _distance_to(_counter) <= INTERACT_RADIUS:
		prompt = "E   /   DEPOSIT MEMORY"
	elif _phase == "account_due" and _distance_to(_counter) <= INTERACT_RADIUS:
		prompt = "E   /   SETTLE THE 6-MARK ACCOUNT"
	elif _phase == "choice":
		prompt = "CHOOSE ONE PATH ABOVE"
	elif _phase == "capacity_bought" or _phase == "marks_reserved":
		prompt = "R   /   RESET SANDBOX"
	_prompt_label.text = prompt


func _reset_sandbox() -> void:
	if is_instance_valid(_hand_rig):
		_hand_rig.call("reset_pose")
	_economy = EconomyScript.new()
	_phase = "await_extraction"
	_subject_memory.visible = true
	if is_instance_valid(_subject_head_pivot):
		_subject_head_pivot.rotation = Vector3.ZERO
	_player.global_position = START_POSITION
	_player.velocity = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	_camera.rotation = Vector3.ZERO
	_choice_panel.visible = false
	_status_label.text = "Sandbox reset. No persistent save was changed."
	_refresh_hud()


func _add_cylinder(node_name: String, at: Vector3, radius: float, height: float, material: Material, collide: bool, segments: int, cap_top: bool = true, cap_bottom: bool = true) -> void:
	_add_cylinder_to(self, node_name, at, radius, height, material, collide, segments, cap_top, cap_bottom)


func _add_cylinder_to(parent: Node3D, node_name: String, at: Vector3, radius: float, height: float, material: Material, collide: bool, segments: int, cap_top: bool = true, cap_bottom: bool = true) -> void:
	var root: Node3D
	if collide:
		var body := StaticBody3D.new()
		body.name = node_name
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
		root.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.cap_top = cap_top
	mesh.cap_bottom = cap_bottom
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	root.add_child(instance)
	root.position = at
	parent.add_child(root)


func _add_capsule_to(parent: Node3D, node_name: String, at: Vector3, radius: float, height: float, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 8
	instance.mesh = mesh
	instance.material_override = material
	instance.name = node_name
	instance.position = at
	parent.add_child(instance)


func _add_sphere(node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	_add_sphere_to(self, node_name, at, dimensions, material)


func _add_sphere_to(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.scale = dimensions
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)


func _add_torus(node_name: String, inner: float, outer: float, material: Material, at: Vector3, horizontal: bool = false) -> void:
	_add_torus_to(self, node_name, inner, outer, material, at, horizontal)


func _add_torus_to(parent: Node3D, node_name: String, inner: float, outer: float, material: Material, at: Vector3, horizontal: bool = false) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 48
	mesh.ring_segments = 12
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	if horizontal:
		instance.rotation.x = PI * 0.5
	parent.add_child(instance)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.24, 0.35)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _build_memory_core() -> Node3D:
	var core := Node3D.new()
	var glow := _emissive(Color(1.0, 0.56, 0.16), 2.6)
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 32
	sphere.rings = 16
	var orb := MeshInstance3D.new()
	orb.name = "MemoryLight"
	orb.mesh = sphere
	orb.material_override = glow
	core.add_child(orb)
	var ring_mat := _emissive(Color(0.92, 0.65, 0.30), 1.1)
	var ring := _torus_instance("MemoryOrbit", 0.17, 0.184, ring_mat)
	ring.rotation = Vector3(deg_to_rad(64.0), 0.0, deg_to_rad(12.0))
	core.add_child(ring)
	var light := OmniLight3D.new()
	light.name = "MemoryGlow"
	light.light_color = Color(0.98, 0.56, 0.20)
	light.light_energy = 0.72
	light.omni_range = 2.2
	core.add_child(light)
	return core


func _torus_instance(node_name: String, inner: float, outer: float, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 32
	mesh.ring_segments = 10
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	return instance
