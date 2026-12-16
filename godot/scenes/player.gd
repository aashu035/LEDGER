extends CharacterBody3D

const SPEED := 5.0
const SPRINT_SPEED := 8.5
const JUMP_VELOCITY := 4.5
const DASH_SPEED := 15.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.25
const ECHO_REWARD_GOAL := 3
const VALID_ECHO_IDS := PackedStringArray(["echo_south_gate", "echo_memory_exchange", "echo_assessor_hall"])
const MOUSE_SENSITIVITY := 0.0022
const LOOK_LIMIT := deg_to_rad(85.0)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var memory_sight_enabled: bool = false
var recovered_echoes: Dictionary = {}
var echo_step_unlocked: bool = false
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
@onready var _camera: Camera3D = $Camera3D
var _default_camera_fov: float = 75.0


func _ready() -> void:
	$Camera3D.make_current()
	_default_camera_fov = $Camera3D.fov
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")


func _physics_process(delta: float) -> void:
	_dash_time_left = maxf(0.0, _dash_time_left - delta)
	_dash_cooldown_left = maxf(0.0, _dash_cooldown_left - delta)
	if is_instance_valid(_camera):
		var target_fov := 85.0 if _dash_time_left > 0.0 else _default_camera_fov
		_camera.fov = lerpf(_camera.fov, target_fov, clampf(delta * 12.0, 0.0, 1.0))

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if echo_step_unlocked and Input.is_action_just_pressed("echo_step") and _dash_cooldown_left <= 0.0:
		_start_echo_step()

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if _dash_time_left > 0.0:
		velocity.x = _dash_direction.x * DASH_SPEED
		velocity.z = _dash_direction.z * DASH_SPEED
	else:
		var move_speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
		if direction:
			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0, move_speed)
			velocity.z = move_toward(velocity.z, 0, move_speed)

	move_and_slide()


func _start_echo_step() -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.is_zero_approx():
		direction = -transform.basis.z
	_dash_direction = direction.normalized()
	_dash_time_left = DASH_DURATION
	_dash_cooldown_left = DASH_COOLDOWN
	var hud := get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("ECHO STEP")


func on_memory_echo_completed(echo_id: String) -> void:
	if not VALID_ECHO_IDS.has(echo_id):
		return
	if recovered_echoes.has(echo_id):
		return
	recovered_echoes[echo_id] = true
	var hud: Control
	if is_inside_tree():
		hud = get_tree().root.find_child("HUD", true, false) as Control
	if recovered_echoes.size() == ECHO_REWARD_GOAL:
		echo_step_unlocked = true
		if is_inside_tree():
			get_tree().call_group("memory_echoes", "reveal_secret")
		if is_instance_valid(hud):
			hud.show_prompt("ARCHIVE SYNCHRONIZED — ECHO STEP UNLOCKED (F). A fourth trace has surfaced.")
	elif recovered_echoes.size() > ECHO_REWARD_GOAL:
		if is_instance_valid(hud):
			hud.show_prompt("UNWRITTEN IMPRINT RECOVERED")
	else:
		if is_instance_valid(hud):
			hud.show_prompt("MEMORY IMPRINT %d/%d RECOVERED" % [recovered_echoes.size(), ECHO_REWARD_GOAL])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		_camera.rotation.x = clampf(_camera.rotation.x, -LOOK_LIMIT, LOOK_LIMIT)
		return

	if event.is_action_pressed("memory_sight") and not (event is InputEventKey and (event as InputEventKey).echo):
		memory_sight_enabled = not memory_sight_enabled
		for echo in get_tree().get_nodes_in_group("memory_echoes"):
			echo.call("set_echo_sight", memory_sight_enabled)
		var hud := get_tree().root.find_child("HUD", true, false) as Control
		if is_instance_valid(hud):
			if memory_sight_enabled:
				hud.show_prompt("MEMORY SIGHT ACTIVE — follow the gold traces")
			else:
				hud.hide_prompt()
		get_viewport().set_input_as_handled()
