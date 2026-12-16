extends Node3D

const PLAYER_SCRIPT := preload("res://player.gd")
const BONE := Color(0.80, 0.77, 0.69, 1.0)
const GOLD := Color(0.87, 0.61, 0.25, 1.0)
const RUST := Color(0.43, 0.19, 0.12, 1.0)

var player: CharacterBody3D
var auditor: CharacterBody3D
var dahl: Node3D
var memory_case: Node3D
var seal: Node3D
var exit_marker: Node3D
var fear_brain: Node
var soundscape: Node
var fear_ledger: RefCounted
var _environment_refs: Dictionary = {}

var _phase := "approach"
var _intro_time := 0.0
var _intrusion_time := -1.0
var _afterimage: Sprite3D
var _hold_action := ""
var _hold_target := ""
var _hold_seconds := 0.0
var _active_prompt := ""
var _subtitle_seconds := 0.0
var _threat_started := false
var _has_memory := false
var _pulse_spent := false
var _door_open := false
var _caught_count := 0
var _run_finished := false
var _hurt_timer := 0.0
var _light_flicker_clock := 0.0
var _ambient_lights: Array[Light3D] = []
var _ambient_light_energy: Array[float] = []

var _hud: CanvasLayer
var _objective_label: Label
var _objective_detail: Label
var _status_label: Label
var _prompt_label: Label
var _hold_fill: ColorRect
var _stamina_fill: ColorRect
var _pressure_fill: ColorRect
var _subtitle_label: Label
var _health_label: Label
var _memory_label: Label
var _result_panel: PanelContainer
var _result_title: Label
var _result_body: Label
var _film_shader: ShaderMaterial


func _ready() -> void:
	_install_input_map()
	_build_room()
	if not _environment_refs.has("world_environment"):
		_build_world_environment()
	_build_player()
	_build_intrusion()
	_attach_game_systems()
	_build_hud()
	_cache_lights()
	_set_objective("TAKE THE WITNESS", "INTAKE CHAMBER 04  /  CASE 17-B")
	_set_subtitle("Your intake record is already open.", 3.2)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _run_finished:
		return
	_intro_time += delta
	_update_opening_beats(delta)
	_update_interaction(delta)
	_update_threat()
	_update_hurt(delta)
	_update_ui(delta)
	_update_exit_state()
	_update_lights(delta)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not _run_finished:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if _run_finished and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
	if _run_finished or _phase != "hunt" or not event.is_action_pressed("pulse"):
		return
	_use_grief_pulse()


func _install_input_map() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("sprint", KEY_SHIFT)
	_bind_key("crouch", KEY_C)
	_bind_key("interact", KEY_E)
	_bind_key("force_lock", KEY_F)
	_bind_key("pulse", KEY_Q)
	_bind_key("restart", KEY_R)


func _bind_key(action: StringName, key_code: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var key := InputEventKey.new()
	key.physical_keycode = key_code
	InputMap.action_add_event(action, key)


func _build_world_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.014, 0.019)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.24, 0.27, 0.31)
	environment.ambient_light_energy = 0.18
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.16
	environment.adjustment_saturation = 0.66
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.055, 0.061, 0.072)
	environment.fog_density = 0.019
	world_environment.environment = environment
	add_child(world_environment)


func _build_room() -> void:
	var environment_script := load("res://environment.gd") as Script
	if environment_script != null and environment_script.can_instantiate():
		var builder: Object = environment_script.new()
		if builder.has_method("build"):
			var result: Variant = builder.call("build", self)
			if result is Dictionary:
				_environment_refs = result
	if not _has_required_environment_refs(_environment_refs):
		push_warning("FearEnvironment is missing or invalid; using the built-in fallback chamber.")
		_environment_refs = _build_fallback_room()

	dahl = _environment_refs.get("dahl") as Node3D
	auditor = _environment_refs.get("auditor") as CharacterBody3D
	memory_case = _environment_refs.get("memory") as Node3D
	seal = _environment_refs.get("seal") as Node3D
	exit_marker = _environment_refs.get("exit") as Node3D


func _has_required_environment_refs(refs: Dictionary) -> bool:
	for key in ["spawn", "dahl", "auditor", "memory", "seal", "exit"]:
		if not refs.has(key):
			return false
	return refs["spawn"] is Vector3 and refs["dahl"] is Node3D and refs["auditor"] is CharacterBody3D and refs["memory"] is Node3D and refs["seal"] is Node3D and refs["exit"] is Node3D


func _build_fallback_room() -> Dictionary:
	var room := Node3D.new()
	room.name = "FallbackIntakeChamber"
	add_child(room)
	_add_box(room, "Floor", Vector3(0.0, -0.2, 0.0), Vector3(24.0, 0.4, 38.0), Color(0.12, 0.13, 0.15), true)
	_add_box(room, "Ceiling", Vector3(0.0, 7.0, 0.0), Vector3(24.0, 0.35, 38.0), Color(0.055, 0.059, 0.067), false)
	_add_box(room, "WestWall", Vector3(-12.2, 3.4, 0.0), Vector3(0.4, 7.0, 38.0), Color(0.105, 0.11, 0.12), true)
	_add_box(room, "EastWall", Vector3(12.2, 3.4, 0.0), Vector3(0.4, 7.0, 38.0), Color(0.105, 0.11, 0.12), true)
	_add_box(room, "NorthWall", Vector3(0.0, 3.4, -18.8), Vector3(24.0, 7.0, 0.4), Color(0.09, 0.095, 0.105), true)
	_add_box(room, "SouthWall", Vector3(0.0, 3.4, 18.8), Vector3(24.0, 7.0, 0.4), Color(0.09, 0.095, 0.105), true)

	for z in [-13.0, -7.0, 0.0, 7.0, 13.0]:
		_add_box(room, "RibL_%s" % z, Vector3(-8.8, 3.3, z), Vector3(0.44, 6.6, 0.62), Color(0.16, 0.16, 0.16), true)
		_add_box(room, "RibR_%s" % z, Vector3(8.8, 3.3, z), Vector3(0.44, 6.6, 0.62), Color(0.16, 0.16, 0.16), true)
		_add_box(room, "ShelfL_%s" % z, Vector3(-5.7, 1.25, z + 1.8), Vector3(2.2, 2.5, 0.62), Color(0.105, 0.102, 0.099), true)
		_add_box(room, "ShelfR_%s" % z, Vector3(5.7, 1.25, z - 1.8), Vector3(2.2, 2.5, 0.62), Color(0.105, 0.102, 0.099), true)

	var dahl_node := Node3D.new()
	dahl_node.name = "Dahl"
	dahl_node.position = Vector3(-1.8, 0.0, 3.0)
	room.add_child(dahl_node)
	_add_billboard(dahl_node, "DahlPortrait", "res://assets/dahl_cutout.png", 0.0018, Vector3(0.0, 1.05, 0.0), Color(0.76, 0.75, 0.70, 1.0))
	_add_box(room, "DahlCounter", Vector3(-1.8, 0.66, 2.4), Vector3(3.1, 1.1, 1.0), Color(0.19, 0.145, 0.115), true)
	_add_box(room, "DahlCounterTop", Vector3(-1.8, 1.22, 2.4), Vector3(3.3, 0.08, 1.1), Color(0.34, 0.25, 0.17), false)
	var memory_node := _make_marker("MemoryCase", Vector3(-1.8, 1.38, 1.72), GOLD)
	room.add_child(memory_node)
	_add_box(room, "CasePlinth", Vector3(-1.8, 0.19, 1.72), Vector3(1.12, 0.38, 0.9), Color(0.22, 0.18, 0.13), true)

	var enemy := CharacterBody3D.new()
	enemy.name = "Auditor"
	enemy.position = Vector3(0.0, 0.0, 14.8)
	enemy.collision_layer = 4
	enemy.collision_mask = 1
	var enemy_shape := CollisionShape3D.new()
	var enemy_capsule := CapsuleShape3D.new()
	enemy_capsule.radius = 0.38
	enemy_capsule.height = 1.8
	enemy_shape.shape = enemy_capsule
	enemy_shape.position.y = 0.9
	enemy.add_child(enemy_shape)
	_add_billboard(enemy, "AuditorPortrait", "res://assets/auditor_cutout.png", 0.0018, Vector3(0.0, 1.0, 0.0), Color(0.77, 0.79, 0.83, 1.0))
	room.add_child(enemy)

	var gate := StaticBody3D.new()
	gate.name = "SealGate"
	gate.position = Vector3(0.0, 2.4, -16.2)
	gate.collision_layer = 1
	gate.collision_mask = 0
	var gate_shape := CollisionShape3D.new()
	var gate_box := BoxShape3D.new()
	gate_box.size = Vector3(5.0, 4.8, 0.35)
	gate_shape.shape = gate_box
	gate.add_child(gate_shape)
	var gate_mesh := MeshInstance3D.new()
	var gate_box_mesh := BoxMesh.new()
	gate_box_mesh.size = gate_box.size
	gate_mesh.mesh = gate_box_mesh
	gate_mesh.material_override = _material(Color(0.12, 0.13, 0.14), 0.78, 0.48)
	gate.add_child(gate_mesh)
	room.add_child(gate)

	var exit_node := Node3D.new()
	exit_node.name = "ExitThreshold"
	exit_node.position = Vector3(0.0, 0.0, -17.0)
	room.add_child(exit_node)
	var seal_node := _make_marker("SealPanel", Vector3(2.65, 1.15, -13.0), RUST)
	room.add_child(seal_node)

	for index in range(7):
		var x := -6.0 if index % 2 == 0 else 6.0
		var z := 13.0 - float(index) * 4.1
		var light := OmniLight3D.new()
		light.name = "SodiumLamp_%d" % index
		light.position = Vector3(x, 5.8, z)
		light.light_color = Color(0.47, 0.42, 0.34)
		light.light_energy = 0.38 if index < 4 else 0.25
		light.omni_range = 10.0
		light.shadow_enabled = index == 1 or index == 5
		light.add_to_group("fear_flicker")
		room.add_child(light)
	var case_light := OmniLight3D.new()
	case_light.name = "MemoryGlow"
	case_light.position = Vector3(-1.8, 2.0, 1.72)
	case_light.light_color = GOLD
	case_light.light_energy = 0.18
	case_light.omni_range = 3.2
	room.add_child(case_light)

	return {
		"spawn": Vector3(0.0, 0.05, 9.0),
		"dahl": dahl_node,
		"auditor": enemy,
		"memory": memory_node,
		"seal": seal_node,
		"gate": gate,
		"exit": exit_node,
	}


func _add_box(parent: Node3D, node_name: String, at: Vector3, size: Vector3, color: Color, collide: bool) -> Node3D:
	var root: Node3D
	if collide:
		var body := StaticBody3D.new()
		body.name = node_name
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collision.shape = box_shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
		root.name = node_name
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _material(color, 0.92, 0.0)
	root.add_child(mesh_instance)
	root.position = at
	parent.add_child(root)
	return root


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _make_marker(node_name: String, at: Vector3, color: Color) -> Node3D:
	var marker := Node3D.new()
	marker.name = node_name
	marker.position = at
	var crystal := MeshInstance3D.new()
	crystal.name = "GoldFilament"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.095
	capsule.height = 0.32
	crystal.mesh = capsule
	crystal.rotation_degrees.z = 90.0
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 1.7
	glow.metallic = 0.35
	glow.roughness = 0.22
	crystal.material_override = glow
	marker.add_child(crystal)
	return marker


func _add_billboard(parent: Node3D, node_name: String, path: String, scale_value: float, offset: Vector3, tint: Color) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = node_name
	sprite.texture = load(path) as Texture2D
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.pixel_size = scale_value
	sprite.position = offset
	sprite.modulate = tint
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	parent.add_child(sprite)
	return sprite


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Imara"
	player.collision_layer = 2
	player.collision_mask = 1
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.52
	body_shape.shape = capsule
	body_shape.position.y = 0.76
	player.add_child(body_shape)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = 1.62
	player.add_child(head)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 76.0
	camera.near = 0.035
	camera.far = 64.0
	head.add_child(camera)
	var lamp := SpotLight3D.new()
	lamp.name = "MemoryLamp"
	lamp.visible = false
	lamp.light_color = Color(0.86, 0.60, 0.25)
	lamp.light_energy = 1.45
	lamp.spot_range = 7.2
	lamp.spot_angle = 44.0
	lamp.shadow_enabled = false
	head.add_child(lamp)
	player.set_script(PLAYER_SCRIPT)
	player.position = _environment_refs.get("spawn", Vector3(0.0, 0.05, 9.0))
	add_child(player)
	player.connect("footstep_noise", Callable(self, "_on_footstep_noise"))


func _build_intrusion() -> void:
	_afterimage = Sprite3D.new()
	_afterimage.name = "FirstTenSecondIntrusion"
	_afterimage.texture = load("res://assets/auditor_cutout.png") as Texture2D
	_afterimage.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_afterimage.pixel_size = 0.0018
	_afterimage.modulate = Color(0.75, 0.79, 0.84, 0.0)
	_afterimage.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_afterimage.visible = false
	add_child(_afterimage)


func _attach_game_systems() -> void:
	var ledger_script := load("res://fear_ledger.gd") as Script
	if ledger_script != null and ledger_script.can_instantiate():
		fear_ledger = ledger_script.new() as RefCounted

	var audio_script := load("res://soundscape.gd") as Script
	if audio_script != null and audio_script.can_instantiate():
		soundscape = audio_script.new() as Node
		add_child(soundscape)
		if soundscape.has_method("setup"):
			soundscape.call("setup")

	if is_instance_valid(auditor):
		var brain_script := load("res://auditor_ai.gd") as Script
		if brain_script != null and brain_script.can_instantiate():
			fear_brain = brain_script.new() as Node
			auditor.add_child(fear_brain)
			fear_brain.call("setup", auditor, player)
			fear_brain.call("set_active", false)
			if fear_brain.has_signal("player_caught"):
				fear_brain.connect("player_caught", Callable(self, "_on_player_caught"))
			if fear_brain.has_signal("attack_telegraphed"):
				fear_brain.connect("attack_telegraphed", Callable(self, "_on_attack_telegraphed"))
			if fear_brain.has_signal("state_changed"):
				fear_brain.connect("state_changed", Callable(self, "_on_auditor_state_changed"))
			_set_actor_visuals(auditor, false)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)
	var screen := Control.new()
	screen.name = "HUD"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(screen)

	var film := ColorRect.new()
	film.name = "FilmGrain"
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float tension = 0.0;
void fragment() {
	float radius = distance(UV, vec2(0.5));
	float vignette = smoothstep(0.16, 0.76, radius) * (0.28 + tension * 0.42);
	float noise = fract(sin(dot(UV * vec2(1251.7, 831.3) + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	float scan = 0.5 + 0.5 * sin(UV.y * 540.0 + TIME * 1.7);
	float alpha = clamp(vignette + (noise - 0.5) * (0.025 + tension * 0.07) + scan * 0.008, 0.0, 0.66);
	COLOR = vec4(vec3(0.008, 0.010, 0.014), alpha);
}
"""
	_film_shader = ShaderMaterial.new()
	_film_shader.shader = shader
	film.material = _film_shader
	screen.add_child(film)

	var top_line := ColorRect.new()
	top_line.position = Vector2(38.0, 39.0)
	top_line.size = Vector2(292.0, 1.0)
	top_line.color = Color(0.80, 0.76, 0.67, 0.44)
	screen.add_child(top_line)
	_objective_label = _make_label(screen, "TAKE THE WITNESS", Vector2(39.0, 16.0), Vector2(420.0, 22.0), 12, Color(0.72, 0.69, 0.61, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	_objective_detail = _make_label(screen, "INTAKE CHAMBER 04  /  CASE 17-B", Vector2(40.0, 46.0), Vector2(430.0, 18.0), 10, Color(0.47, 0.49, 0.50, 0.72), HORIZONTAL_ALIGNMENT_LEFT)
	_status_label = _make_label(screen, "NO ACTIVE CLAIM", Vector2(675.0, 32.0), Vector2(248.0, 22.0), 11, Color(0.64, 0.68, 0.68, 0.82), HORIZONTAL_ALIGNMENT_RIGHT)

	var reticle_h := ColorRect.new()
	reticle_h.position = Vector2(475.0, 269.0)
	reticle_h.size = Vector2(10.0, 2.0)
	reticle_h.color = Color(0.82, 0.79, 0.70, 0.60)
	screen.add_child(reticle_h)
	var reticle_v := ColorRect.new()
	reticle_v.position = Vector2(479.0, 265.0)
	reticle_v.size = Vector2(2.0, 10.0)
	reticle_v.color = Color(0.82, 0.79, 0.70, 0.60)
	screen.add_child(reticle_v)

	_subtitle_label = _make_label(screen, "", Vector2(192.0, 401.0), Vector2(576.0, 38.0), 17, Color(0.91, 0.85, 0.70), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_label = _make_label(screen, "", Vector2(160.0, 448.0), Vector2(640.0, 26.0), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var hold_back := ColorRect.new()
	hold_back.position = Vector2(401.0, 481.0)
	hold_back.size = Vector2(158.0, 3.0)
	hold_back.color = Color(0.38, 0.34, 0.28, 0.50)
	screen.add_child(hold_back)
	_hold_fill = ColorRect.new()
	_hold_fill.position = hold_back.position
	_hold_fill.size = Vector2.ZERO
	_hold_fill.color = GOLD
	screen.add_child(_hold_fill)

	var bottom_line := ColorRect.new()
	bottom_line.position = Vector2(39.0, 501.0)
	bottom_line.size = Vector2(228.0, 1.0)
	bottom_line.color = Color(0.80, 0.76, 0.67, 0.32)
	screen.add_child(bottom_line)
	_make_label(screen, "BREATH", Vector2(40.0, 512.0), Vector2(60.0, 16.0), 9, Color(0.59, 0.61, 0.61, 0.78), HORIZONTAL_ALIGNMENT_LEFT)
	var stamina_back := ColorRect.new()
	stamina_back.position = Vector2(102.0, 518.0)
	stamina_back.size = Vector2(164.0, 4.0)
	stamina_back.color = Color(0.26, 0.28, 0.28, 0.78)
	screen.add_child(stamina_back)
	_stamina_fill = ColorRect.new()
	_stamina_fill.position = stamina_back.position
	_stamina_fill.size = stamina_back.size
	_stamina_fill.color = Color(0.71, 0.67, 0.57, 0.88)
	screen.add_child(_stamina_fill)
	_health_label = _make_label(screen, "I   I", Vector2(40.0, 469.0), Vector2(100.0, 24.0), 18, BONE, HORIZONTAL_ALIGNMENT_LEFT)
	_memory_label = _make_label(screen, "EMPTY HAND", Vector2(39.0, 480.0), Vector2(180.0, 17.0), 9, Color(0.65, 0.64, 0.59, 0.70), HORIZONTAL_ALIGNMENT_LEFT)
	_make_label(screen, "PROXIMITY", Vector2(844.0, 487.0), Vector2(80.0, 14.0), 9, Color(0.62, 0.57, 0.52, 0.72), HORIZONTAL_ALIGNMENT_RIGHT)
	var pressure_back := ColorRect.new()
	pressure_back.position = Vector2(790.0, 511.0)
	pressure_back.size = Vector2(134.0, 3.0)
	pressure_back.color = Color(0.31, 0.20, 0.18, 0.46)
	screen.add_child(pressure_back)
	_pressure_fill = ColorRect.new()
	_pressure_fill.position = pressure_back.position
	_pressure_fill.size = Vector2.ZERO
	_pressure_fill.color = Color(0.65, 0.22, 0.16, 0.9)
	screen.add_child(_pressure_fill)

	_result_panel = PanelContainer.new()
	_result_panel.visible = false
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result_panel.position = Vector2(-240.0, -110.0)
	_result_panel.size = Vector2(480.0, 220.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.029, 0.035, 0.94)
	style.border_color = Color(0.55, 0.43, 0.29, 0.7)
	style.set_border_width_all(1)
	style.set_content_margin_all(24.0)
	_result_panel.add_theme_stylebox_override("panel", style)
	var result_box := VBoxContainer.new()
	result_box.add_theme_constant_override("separation", 14)
	_result_panel.add_child(result_box)
	_result_title = _make_label(result_box, "", Vector2.ZERO, Vector2(420.0, 42.0), 28, BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_result_body = _make_label(result_box, "", Vector2.ZERO, Vector2(420.0, 72.0), 13, Color(0.68, 0.67, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
	_make_label(result_box, "R  /  RUN THE ACCOUNT AGAIN", Vector2.ZERO, Vector2(420.0, 22.0), 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	screen.add_child(_result_panel)


func _make_label(parent: Control, text_value: String, at: Vector2, dimensions: Vector2, font_size: int, color: Color, alignment: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label


func _update_opening_beats(delta: float) -> void:
	if _phase != "approach":
		return
	if _intro_time >= 2.7 and _intrusion_time < 0.0:
		_intrusion_time = 0.0
		_afterimage.visible = true
		var forward := -player.global_transform.basis.z
		_afterimage.global_position = player.global_position + forward * 3.4 + Vector3.UP * 1.0
		_afterimage.modulate = Color(0.76, 0.79, 0.83, 0.76)
		_set_subtitle("SOMEONE IS WAITING ON THE OTHER SIDE OF THE GLASS.", 1.6)
		_play_cue("attack", _afterimage.global_position)
		if soundscape != null and soundscape.has_method("duck_for"):
			soundscape.call("duck_for", 0.42)
	if _intrusion_time >= 0.0:
		_intrusion_time += delta
		if _intrusion_time > 1.1:
			_afterimage.visible = false
			_intrusion_time = -100.0


func _update_interaction(delta: float) -> void:
	var target := _find_interaction()
	if target.is_empty():
		_hold_action = ""
		_hold_target = ""
		_hold_seconds = 0.0
		_active_prompt = ""
		return

	var action := String(target["action"])
	var target_id := String(target["id"])
	_active_prompt = String(target["prompt"])
	if Input.is_action_pressed(action):
		if _hold_target != target_id or _hold_action != action:
			_hold_target = target_id
			_hold_action = action
			_hold_seconds = 0.0
		_hold_seconds += delta
		if _hold_seconds >= float(target["duration"]):
			_complete_interaction(target_id)
			_hold_target = ""
			_hold_action = ""
			_hold_seconds = 0.0
	else:
		_hold_target = ""
		_hold_action = ""
		_hold_seconds = 0.0

	if _hold_target == target_id:
		var fraction := clampf(_hold_seconds / float(target["duration"]), 0.0, 1.0)
		_hold_fill.size.x = 158.0 * fraction
		_hold_fill.visible = true
	else:
		_hold_fill.visible = false


func _find_interaction() -> Dictionary:
	if _phase != "hunt" and _phase != "approach":
		return {}
	if _phase == "approach" and is_instance_valid(memory_case) and _distance_to(memory_case) <= 2.6:
		return {"id": "extract", "action": "interact", "duration": 1.25, "prompt": "E  /  HOLD TO TAKE THE WITNESS"}
	if _phase == "hunt" and not _door_open and is_instance_valid(seal) and _distance_to(seal) <= 2.4:
		if _has_memory:
			return {"id": "pay", "action": "interact", "duration": 0.72, "prompt": "E  /  PAY THE MEMORY — OPEN THE EXIT NOW"}
		return {"id": "force", "action": "force_lock", "duration": 2.4, "prompt": "F  /  FORCE THE LOCK — HOLD YOUR GROUND"}
	if _phase == "hunt" and _door_open and is_instance_valid(exit_marker) and _distance_to(exit_marker) <= 2.5:
		return {"id": "escape", "action": "interact", "duration": 0.65, "prompt": "E  /  CROSS THE THRESHOLD"}
	return {}


func _distance_to(node: Node3D) -> float:
	return player.global_position.distance_to(node.global_position)


func _complete_interaction(target_id: String) -> void:
	match target_id:
		"extract":
			_extract_memory()
		"pay":
			_pay_memory()
		"force":
			_force_lock()
		"escape":
			_finish_run(true)


func _extract_memory() -> void:
	if _has_memory or _threat_started:
		return
	_has_memory = true
	_phase = "hunt"
	_threat_started = true
	if fear_ledger != null:
		fear_ledger.call("record", "extracted", {
			"npc_id": "npc.dahl_merchant",
			"memory_tag": "grief.wife_death",
			"weight_tier": "core",
			"event_id": "fear_proto_001",
		})
	if is_instance_valid(memory_case):
		_set_actor_visuals(memory_case, false)
	if player.has_method("set_memory_light"):
		player.call("set_memory_light", true)
	if is_instance_valid(auditor):
		_set_actor_visuals(auditor, true)
	if fear_brain != null:
		fear_brain.call("set_active", true)
		fear_brain.call("hear_noise", player.global_position, 22.0)
	_play_cue("extraction", player.global_position)
	if soundscape != null and soundscape.has_method("duck_for"):
		soundscape.call("duck_for", 0.40)
	_set_objective("GET TO THE SEAL", "THE MEMORY IS LIGHT. IT IS ALSO A BEACON.")
	_set_subtitle("The room heard the extraction.", 2.5)
	_status_label.text = "CLAIM RECORDED   /   AUDITOR ACTIVE"


func _pay_memory() -> void:
	if not _has_memory or _door_open:
		return
	_has_memory = false
	if player.has_method("set_memory_light"):
		player.call("set_memory_light", false)
	if fear_ledger != null:
		fear_ledger.call("record", "memory_spent", {"source_event_id": "fear_proto_001", "purpose": "exit_seal"})
	_open_exit()
	_set_subtitle("The seal drinks the gold. The aisle stays dark.", 2.2)
	_play_cue("pulse", player.global_position)


func _force_lock() -> void:
	if _door_open:
		return
	_open_exit()
	if fear_brain != null and is_instance_valid(seal):
		fear_brain.call("hear_noise", seal.global_position, 15.0)
	_play_cue("extraction", seal.global_position if is_instance_valid(seal) else player.global_position)
	_set_subtitle("The lock gives. Something answers from the stacks.", 2.2)


func _open_exit() -> void:
	_door_open = true
	var door_collider := _environment_refs.get("exit_collider") as CollisionShape3D
	if is_instance_valid(door_collider):
		door_collider.set_deferred("disabled", true)
	var gate := _environment_refs.get("exit") as Node3D
	if is_instance_valid(gate):
		var left_leaf := gate.get_node_or_null("LeftLeaf") as Node3D
		var right_leaf := gate.get_node_or_null("RightLeaf") as Node3D
		if is_instance_valid(left_leaf):
			var left_tween := create_tween()
			left_tween.set_trans(Tween.TRANS_CUBIC)
			left_tween.set_ease(Tween.EASE_IN_OUT)
			left_tween.tween_property(left_leaf, "rotation:y", -1.12, 1.1)
		if is_instance_valid(right_leaf):
			var right_tween := create_tween()
			right_tween.set_trans(Tween.TRANS_CUBIC)
			right_tween.set_ease(Tween.EASE_IN_OUT)
			right_tween.tween_property(right_leaf, "rotation:y", 1.12, 1.1)
	_set_objective("CROSS THE OPEN THRESHOLD", "KEEP MOVING. DO NOT LOOK FOR THE FILE.")
	_status_label.text = "EXIT SEAL   /   OPEN"


func _use_grief_pulse() -> void:
	if not _has_memory or _pulse_spent:
		_set_subtitle("No grief left in your hand.", 1.2)
		return
	if not is_instance_valid(auditor) or player.global_position.distance_to(auditor.global_position) > 6.0:
		_set_subtitle("The pulse cannot reach it yet.", 1.3)
		return
	_pulse_spent = true
	_has_memory = false
	if player.has_method("set_memory_light"):
		player.call("set_memory_light", false)
	if fear_ledger != null:
		fear_ledger.call("record", "memory_spent", {"source_event_id": "fear_proto_001", "purpose": "grief_pulse"})
	if fear_brain != null:
		fear_brain.call("stun_for", 1.25)
		fear_brain.call("hear_noise", player.global_position, 19.0)
	_play_cue("pulse", player.global_position)
	_set_subtitle("For one breath, the Auditor remembers being human.", 1.8)
	_status_label.text = "GRIEF PULSE   /   SPENT"


func _set_actor_visuals(root: Node, shown: bool) -> void:
	if root is VisualInstance3D:
		(root as VisualInstance3D).visible = shown
	for child in root.get_children():
		_set_actor_visuals(child, shown)


func _on_footstep_noise(at: Vector3, radius: float) -> void:
	if not _threat_started or fear_brain == null:
		return
	fear_brain.call("hear_noise", at, radius)


func _on_attack_telegraphed() -> void:
	_play_cue("attack", auditor.global_position)
	_set_subtitle("It draws back its hand.", 0.8)
	_hurt_timer = maxf(_hurt_timer, 0.42)


func _on_auditor_state_changed(state_name: StringName) -> void:
	match String(state_name):
		"chase":
			_status_label.text = "PURSUIT   /   KEEP YOUR EYES ON IT"
		"investigate":
			_status_label.text = "IT HEARD SOMETHING   /   BREAK SIGHT"
		"search":
			_status_label.text = "NO LINE OF SIGHT   /   MOVE QUIETLY"
		"patrol":
			_status_label.text = "AUDITOR   /   PATROLLING"


func _on_player_caught() -> void:
	_caught_count += 1
	_hurt_timer = 0.8
	_play_cue("attack", player.global_position)
	if _caught_count >= 2:
		_finish_run(false)
		return
	var knockback := player.global_position - auditor.global_position
	knockback.y = 0.0
	if knockback.length_squared() > 0.001:
		player.velocity += knockback.normalized() * 4.0
	_set_subtitle("Your lungs forget the next breath.", 1.6)
	_health_label.text = "I   ·"


func _update_threat() -> void:
	var pressure := 0.0
	if _threat_started and is_instance_valid(auditor):
		var distance := player.global_position.distance_to(auditor.global_position)
		pressure = clampf(1.0 - (distance - 2.0) / 17.0, 0.0, 1.0)
		if _has_memory:
			pressure = clampf(pressure + 0.13, 0.0, 1.0)
	if soundscape != null and soundscape.has_method("set_threat_pressure"):
		soundscape.call("set_threat_pressure", pressure)
	if _film_shader != null:
		_film_shader.set_shader_parameter("tension", pressure)
	if _pressure_fill != null:
		_pressure_fill.size.x = 134.0 * pressure
		_pressure_fill.color = Color(0.51 + pressure * 0.18, 0.24 - pressure * 0.08, 0.18 - pressure * 0.08, 0.9)


func _update_hurt(delta: float) -> void:
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _hurt_timer > 0.0 and _film_shader != null:
		_film_shader.set_shader_parameter("tension", 1.0)


func _update_lights(delta: float) -> void:
	if not _threat_started:
		return
	_light_flicker_clock -= delta
	if _light_flicker_clock > 0.0:
		return
	var danger := 0.0
	if is_instance_valid(auditor):
		danger = clampf(1.0 - player.global_position.distance_to(auditor.global_position) / 16.0, 0.0, 1.0)
	_light_flicker_clock = randf_range(0.15, 0.8) if randf() < danger * 0.56 else randf_range(2.2, 5.0)
	if randf() < danger * 0.62:
		for index in range(_ambient_lights.size()):
			var light := _ambient_lights[index]
			if is_instance_valid(light):
				light.light_energy = _ambient_light_energy[index] * randf_range(0.05, 0.28)
				get_tree().create_timer(randf_range(0.04, 0.12)).timeout.connect(_restore_flicker.bind(index))


func _restore_flicker(index: int) -> void:
	if index >= 0 and index < _ambient_lights.size() and is_instance_valid(_ambient_lights[index]):
		_ambient_lights[index].light_energy = _ambient_light_energy[index]


func _cache_lights() -> void:
	var light_nodes: Array = _environment_refs.get("lights", get_tree().get_nodes_in_group("fear_flicker"))
	for node in light_nodes:
		if node is Light3D:
			_ambient_lights.append(node as Light3D)
			_ambient_light_energy.append((node as Light3D).light_energy)


func _update_ui(delta: float) -> void:
	if _subtitle_seconds > 0.0:
		_subtitle_seconds = maxf(0.0, _subtitle_seconds - delta)
		_subtitle_label.modulate.a = minf(1.0, _subtitle_seconds * 2.2)
	else:
		_subtitle_label.text = ""
		_subtitle_label.modulate.a = 1.0
	_prompt_label.text = _active_prompt
	_prompt_label.modulate = Color(1.0, 0.91, 0.71, 1.0) if _hold_target != "" else Color(0.82, 0.78, 0.68, 0.84)
	if _hold_target == "":
		_hold_fill.visible = false
	var stamina := float(player.get("stamina"))
	_stamina_fill.size.x = 164.0 * clampf(stamina / 3.2, 0.0, 1.0)
	_memory_label.text = "GRIEF  /  HELD" if _has_memory else ("GRIEF  /  SPENT" if _pulse_spent or (fear_ledger != null and fear_ledger.call("has_event", "memory_spent")) else "EMPTY HAND")


func _update_exit_state() -> void:
	if _phase != "hunt" or not _door_open or not is_instance_valid(exit_marker):
		return
	if player.global_position.distance_to(exit_marker.global_position) <= 1.55:
		_finish_run(true)


func _finish_run(escaped: bool) -> void:
	if _run_finished:
		return
	_run_finished = true
	_phase = "finished"
	player.set("input_enabled", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_result_panel.visible = true
	if escaped:
		_result_title.text = "ACCOUNT CLOSED"
		_result_body.text = "You left with the memory still in your hand." if _has_memory else "The seal took its due. Dahl will remember the empty place."
		_result_title.add_theme_color_override("font_color", GOLD)
	else:
		_result_title.text = "FILE RECLAIMED"
		_result_body.text = "The Auditor adds your name to the open account."
		_result_title.add_theme_color_override("font_color", Color(0.70, 0.25, 0.19))
		if fear_ledger != null:
			_result_body.text += "\nDahl: " + String(fear_ledger.call("dahl_state"))


func _set_objective(title: String, detail: String) -> void:
	if _objective_label == null:
		return
	_objective_label.text = title
	_objective_detail.text = detail


func _set_subtitle(text_value: String, duration: float) -> void:
	_subtitle_seconds = duration
	if _subtitle_label != null:
		_subtitle_label.text = text_value
		_subtitle_label.modulate.a = 1.0


func _play_cue(cue: String, at: Vector3) -> void:
	if soundscape != null and soundscape.has_method("play_cue"):
		soundscape.call("play_cue", cue, at)
