extends CharacterBody3D

signal footstep_noise(position: Vector3, radius: float)

const WALK_SPEED := 4.2
const CROUCH_SPEED := 2.35
const SPRINT_SPEED := 6.8
const SPRINT_SECONDS := 3.2
const STAMINA_RECOVERY_SECONDS := 4.0
const GRAVITY := 24.0
const MOUSE_SENSITIVITY := 0.0022

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var memory_lamp: SpotLight3D = $Head/MemoryLamp

var input_enabled := true
var stamina := SPRINT_SECONDS
var is_sprinting := false
var is_crouching := false
var _look_pitch := 0.0
var _head_height := 1.62
var _step_clock := 0.0
var _sway_clock := 0.0


func _ready() -> void:
	floor_snap_length = 0.22
	floor_max_angle = deg_to_rad(46.0)
	_head_height = head.position.y
	camera.fov = 76.0
	camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_look_pitch = clampf(_look_pitch - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-78.0), deg_to_rad(78.0))
		head.rotation.x = _look_pitch


func _physics_process(delta: float) -> void:
	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	is_crouching = Input.is_action_pressed("crouch")
	var wants_sprint := Input.is_action_pressed("sprint") and not is_crouching and input_dir.length() > 0.05
	is_sprinting = wants_sprint and stamina > 0.0
	if is_sprinting:
		stamina = maxf(0.0, stamina - delta)
	else:
		stamina = minf(SPRINT_SECONDS, stamina + delta * SPRINT_SECONDS / STAMINA_RECOVERY_SECONDS)

	var speed := CROUCH_SPEED if is_crouching else (SPRINT_SPEED if is_sprinting else WALK_SPEED)
	var move_dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var acceleration := 18.0 if is_on_floor() else 7.0
	velocity.x = move_toward(velocity.x, move_dir.x * speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * speed, acceleration * delta)

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.4
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	_update_body_motion(delta, input_dir)
	_emit_footsteps(delta, input_dir)


func set_memory_light(enabled: bool) -> void:
	memory_lamp.visible = enabled


func _update_body_motion(delta: float, input_dir: Vector2) -> void:
	var target_height := 1.08 if is_crouching else _head_height
	head.position.y = move_toward(head.position.y, target_height, 2.8 * delta)
	var moving := input_dir.length() > 0.05 and is_on_floor()
	if moving:
		_sway_clock += delta * (13.0 if is_sprinting else 8.0)
	else:
		_sway_clock = move_toward(_sway_clock, 0.0, delta * 4.0)
	var bob := sin(_sway_clock) * (0.022 if is_sprinting else 0.012) if moving else 0.0
	head.position.y += bob
	var target_fov := 79.0 if is_sprinting else 76.0
	camera.fov = move_toward(camera.fov, target_fov, 17.0 * delta)


func _emit_footsteps(delta: float, input_dir: Vector2) -> void:
	if input_dir.length() <= 0.05 or not is_on_floor():
		return
	_step_clock += delta
	var interval := 0.34 if is_sprinting else (0.78 if is_crouching else 0.54)
	if _step_clock >= interval:
		_step_clock = 0.0
		var radius := 13.0 if is_sprinting else (3.8 if is_crouching else 6.8)
		footstep_noise.emit(global_position, radius)
