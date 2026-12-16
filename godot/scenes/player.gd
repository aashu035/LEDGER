extends CharacterBody3D
## First-person physical controller.
##
## CharacterBody3D is intentional: it provides grounded collision, floor,
## wall and slope handling while this script supplies acceleration, gravity,
## jump arcs, air control, crouch/slide, body push and camera response.

## Calibrated against CMU root-motion samples (metres / seconds).
const WALK_SPEED := 1.65
const SPRINT_SPEED := 4.55
const CROUCH_SPEED := 1.05
const GROUND_ACCELERATION := 3.5
const GROUND_BRAKING := 3.0
const AIR_ACCELERATION := 1.5
const AIR_DRAG := 0.25

## Reference jump rises about 0.74 m. Gravity remains constant at the project value.
const JUMP_HEIGHT_METERS := 0.74
const JUMP_CUT_MULTIPLIER := 0.45
const TERMINAL_FALL_SPEED := 48.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.14

const STAND_CAPSULE_HEIGHT := 2.0
const CROUCH_CAPSULE_HEIGHT := 1.22
const STAND_CAMERA_HEIGHT := 1.5
const CROUCH_CAMERA_HEIGHT := 1.02

const SLIDE_TRIGGER_SPEED := 3.8
const SLIDE_FRICTION := 3.0
const SLIDE_MIN_SPEED := 2.1
const SLIDE_DURATION := 0.82

const DASH_SPEED := 15.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.25
const WEATHER_DASH_COOLDOWN := 0.35
const WEATHER_DASH_SPEED := 20.0

const ECHO_REWARD_GOAL := 3
const VALID_ECHO_IDS := [
	"echo_south_gate",
	"echo_memory_exchange",
	"echo_assessor_hall"
]

const MOUSE_SENSITIVITY := 0.0022
const LOOK_LIMIT := deg_to_rad(85.0)
const BODY_SPRINT_LEAN := deg_to_rad(-3.0)
const BODY_SLIDE_LEAN := deg_to_rad(-11.0)
const BODY_STRAFE_LEAN := deg_to_rad(-2.5)

## Uses the live physics-space gravity when registered in a World3D. A
## detached/headless character has no physics space yet, so it falls back to
## the project's configured world gravity instead of silently becoming zero-G.
func _effective_gravity_vector() -> Vector3:
	if get_world_3d() == null:
		var fallback_direction: Vector3 = ProjectSettings.get_setting(
			"physics/3d/default_gravity_vector", Vector3.DOWN
		)
		var fallback_strength := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
		return fallback_direction.normalized() * fallback_strength
	return get_gravity()


func _gravity_strength_along_up() -> float:
	return gravity_magnitude_along_up(_effective_gravity_vector(), up_direction)
var memory_sight_enabled: bool = false
var recovered_echoes: Dictionary = {}
var recovered_echo_order: Array[String] = []
var echo_step_unlocked: bool = false
var weather_dash_charges: int = 0
var weather_echo_rewards: Dictionary = {}

var _jump_buffer_left: float = 0.0
var _coyote_time_left: float = 0.0
var _jump_cut_applied: bool = false
var _is_crouched: bool = false
var _is_sliding: bool = false
var _slide_time_left: float = 0.0
var _slide_direction: Vector3 = Vector3.ZERO
var _slide_speed: float = 0.0
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
var _dash_speed: float = DASH_SPEED

var _head_bob_phase: float = 0.0
var _landing_offset: float = 0.0
var _landing_spring_velocity: float = 0.0
var _camera_base_position: Vector3 = Vector3.ZERO
var _default_camera_fov: float = 75.0

@onready var _camera: Camera3D = get_node_or_null("Camera3D") as Camera3D
@onready var _collision_shape: CollisionShape3D = get_node_or_null("Collision") as CollisionShape3D
@onready var _body_mesh: MeshInstance3D = get_node_or_null("Mesh") as MeshInstance3D


func _ready() -> void:
	if is_instance_valid(_camera):
		_camera.make_current()
		_camera_base_position = _camera.position
		_default_camera_fov = _camera.fov
		_camera_base_position.y = STAND_CAMERA_HEIGHT

	# Grounded CharacterBody3D gives us predictable human locomotion with
	# collision recovery; the custom velocity model supplies the physical feel.
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	up_direction = Vector3.UP
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.28
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.025

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("player")


func _physics_process(delta: float) -> void:
	var grounded_at_frame_start := is_on_floor()
	if grounded_at_frame_start:
		_coyote_time_left = COYOTE_TIME
	else:
		_coyote_time_left = maxf(0.0, _coyote_time_left - delta)

	_update_input_timers(delta)
	_update_crouch_and_slide(delta)

	if _jump_buffer_left > 0.0 and _coyote_time_left > 0.0 and not _is_sliding:
		_perform_jump()

	if Input.is_action_just_pressed("echo_step") and _dash_time_left <= 0.0:
		var dash_ready := weather_dash_charges > 0 or (echo_step_unlocked and _dash_cooldown_left <= 0.0)
		if dash_ready:
			_start_echo_step()

	_apply_vertical_physics(delta)
	_apply_horizontal_physics(delta)
	var impact_velocity := velocity.y
	move_and_slide()
	_handle_collision_response(impact_velocity)
	_update_camera_motion(delta)

	if is_on_floor():
		_coyote_time_left = COYOTE_TIME


func _update_input_timers(delta: float) -> void:
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_jump_buffer_left = JUMP_BUFFER_TIME
	else:
		_jump_buffer_left = maxf(0.0, _jump_buffer_left - delta)

	_dash_time_left = maxf(0.0, _dash_time_left - delta)
	_dash_cooldown_left = maxf(0.0, _dash_cooldown_left - delta)


func _perform_jump() -> void:
	var up := up_direction.normalized()
	var launch_speed := jump_velocity_for_height(JUMP_HEIGHT_METERS, _gravity_strength_along_up())
	velocity += up * launch_speed
	_jump_buffer_left = 0.0
	_coyote_time_left = 0.0
	_jump_cut_applied = false
	_is_sliding = false
	_slide_time_left = 0.0
	if _is_crouched:
		_try_stand()


func _apply_vertical_physics(delta: float) -> void:
	var up := up_direction.normalized()
	var vertical_speed := velocity.dot(up)
	if is_on_floor() and vertical_speed < 0.0:
		velocity += up * (-0.5 - vertical_speed)

	var jump_is_held := Input.is_action_pressed("jump") or Input.is_action_pressed("ui_accept")
	vertical_speed = velocity.dot(up)
	var cut_speed := jump_release_velocity(
		vertical_speed,
		jump_is_held,
		_jump_cut_applied,
		JUMP_CUT_MULTIPLIER
	)
	if vertical_speed > 0.0 and not jump_is_held and not _jump_cut_applied:
		_jump_cut_applied = true
	velocity += up * (cut_speed - vertical_speed)

	# Integrate the actual gravity vector each physics tick. This respects
	# Area3D gravity overrides instead of caching the project default at _ready.
	velocity = velocity_after_gravity(
		velocity,
		_effective_gravity_vector(),
		delta,
		up,
		TERMINAL_FALL_SPEED
	)

func _apply_horizontal_physics(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	if _dash_time_left > 0.0:
		velocity.x = _dash_direction.x * _dash_speed
		velocity.z = _dash_direction.z * _dash_speed
		return

	if _is_sliding:
		_slide_time_left = maxf(0.0, _slide_time_left - delta)
		_slide_speed = slide_speed_after_friction(_slide_speed, SLIDE_FRICTION, delta)
		velocity.x = _slide_direction.x * _slide_speed
		velocity.z = _slide_direction.z * _slide_speed
		if _slide_time_left <= 0.0 or _slide_speed <= SLIDE_MIN_SPEED:
			_is_sliding = false
			if not Input.is_action_pressed("crouch"):
				_try_stand()
		return

	var target_speed := WALK_SPEED
	if _is_crouched:
		target_speed = CROUCH_SPEED
	elif Input.is_action_pressed("sprint") and not input_vector.is_zero_approx():
		target_speed = SPRINT_SPEED

	var desired_horizontal := desired_move_velocity(input_vector, global_basis, target_speed)
	var horizontal_rate := GROUND_ACCELERATION
	if is_on_floor():
		if input_vector.is_zero_approx():
			horizontal_rate = GROUND_BRAKING
	else:
		horizontal_rate = AIR_ACCELERATION if not input_vector.is_zero_approx() else AIR_DRAG

	var next_horizontal := horizontal_velocity_step(velocity, desired_horizontal, horizontal_rate, delta)
	velocity.x = next_horizontal.x
	velocity.z = next_horizontal.z


func _update_crouch_and_slide(_delta: float) -> void:
	var crouch_pressed := Input.is_action_pressed("crouch")
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()

	if Input.is_action_just_pressed("crouch") and is_on_floor():
		var sprinting := Input.is_action_pressed("sprint")
		if sprinting and horizontal_speed >= SLIDE_TRIGGER_SPEED:
			_begin_slide()
		else:
			_set_crouched(true)

	if not crouch_pressed and _is_crouched and not _is_sliding:
		_try_stand()


func _begin_slide() -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	_slide_speed = slide_entry_speed(horizontal.length(), SLIDE_TRIGGER_SPEED)
	if _slide_speed <= 0.0:
		_set_crouched(true)
		return
	_slide_direction = horizontal.normalized()
	_slide_time_left = SLIDE_DURATION
	_is_sliding = true
	_set_crouched(true)


func _set_crouched(enabled: bool) -> void:
	_is_crouched = enabled
	if is_instance_valid(_collision_shape):
		var capsule := _collision_shape.shape as CapsuleShape3D
		if capsule != null:
			capsule.height = CROUCH_CAPSULE_HEIGHT if enabled else STAND_CAPSULE_HEIGHT
			_collision_shape.position.y = capsule.height * 0.5
	if is_instance_valid(_camera):
		_camera_base_position.y = CROUCH_CAMERA_HEIGHT if enabled else STAND_CAMERA_HEIGHT
	if is_instance_valid(_body_mesh):
		var capsule_mesh := _body_mesh.mesh as CapsuleMesh
		if capsule_mesh != null:
			capsule_mesh.height = CROUCH_CAPSULE_HEIGHT if enabled else STAND_CAPSULE_HEIGHT
		_body_mesh.position.y = CROUCH_CAPSULE_HEIGHT * 0.5 if enabled else STAND_CAPSULE_HEIGHT * 0.5


func _try_stand() -> bool:
	if not _is_crouched:
		return true
	if is_instance_valid(_collision_shape):
		var clearance := STAND_CAPSULE_HEIGHT - CROUCH_CAPSULE_HEIGHT
		if test_move(global_transform, Vector3.UP * clearance):
			return false
	_set_crouched(false)
	_is_sliding = false
	return true


func _start_echo_step() -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	if direction.is_zero_approx():
		direction = -global_basis.z
	direction.y = 0.0
	_dash_direction = direction.normalized()
	_dash_time_left = DASH_DURATION

	if weather_dash_charges > 0:
		weather_dash_charges -= 1
		_dash_speed = WEATHER_DASH_SPEED
		_dash_cooldown_left = WEATHER_DASH_COOLDOWN
	else:
		_dash_speed = DASH_SPEED
		_dash_cooldown_left = DASH_COOLDOWN

	velocity.x = _dash_direction.x * _dash_speed
	velocity.z = _dash_direction.z * _dash_speed
	var hud := get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("ECHO STEP")


func on_weather_echo_completed(echo_id: String) -> void:
	if echo_id.is_empty() or weather_echo_rewards.has(echo_id):
		return
	weather_echo_rewards[echo_id] = true
	weather_dash_charges = mini(weather_dash_charges + 1, 2)
	var hud: Control
	if is_inside_tree():
		hud = get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("TEMPORAL CHARGE %d/2 — F TO ECHO STEP" % weather_dash_charges)


func on_memory_echo_completed(echo_id: String) -> void:
	if not VALID_ECHO_IDS.has(echo_id):
		return
	if recovered_echoes.has(echo_id):
		return
	recovered_echoes[echo_id] = true
	recovered_echo_order.append(echo_id)
	var hud: Control
	if is_inside_tree():
		hud = get_tree().root.find_child("HUD", true, false) as Control
	if recovered_echoes.size() == ECHO_REWARD_GOAL:
		echo_step_unlocked = true
		if is_inside_tree():
			var secret := get_tree().root.find_child("echo_unwritten", true, false)
			if secret != null:
				secret.call("set_fragments", unwritten_fragments_for_order(recovered_echo_order))
			get_tree().call_group("memory_echoes", "reveal_secret")
		if is_instance_valid(hud):
			hud.show_prompt("ARCHIVE SYNCHRONIZED — ECHO STEP UNLOCKED (F). A fourth trace has surfaced.")
	else:
		if is_instance_valid(hud):
			hud.show_prompt("MEMORY IMPRINT %d/%d RECOVERED" % [recovered_echoes.size(), ECHO_REWARD_GOAL])


func _handle_collision_response(impact_velocity: float) -> void:
	if _dash_time_left > 0.0 and is_on_wall():
		_dash_time_left = 0.0
		velocity.x *= 0.2
		velocity.z *= 0.2

	if impact_velocity < -1.5 and is_on_floor():
		_landing_offset = -minf(absf(impact_velocity) * 0.016, 0.18)
		_landing_spring_velocity = 0.0

	# CharacterBody3D remains controllable, while rigid props still receive
	# actual impulses when the player bumps or slides into them.
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var rigid_body := collision.get_collider() as RigidBody3D
		if rigid_body == null or rigid_body.freeze:
			continue
		var push_direction := -collision.get_normal()
		push_direction.y = 0.0
		if push_direction.is_zero_approx():
			continue
		var push_strength := clampf(Vector2(velocity.x, velocity.z).length() * 0.12, 0.25, 1.8)
		rigid_body.apply_central_impulse(push_direction.normalized() * push_strength)


func _update_camera_motion(delta: float) -> void:
	if not is_instance_valid(_camera):
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var grounded := is_on_floor() and not _is_sliding
	var bob_amplitude := 0.0
	var gait_ratio := clampf(horizontal_speed / SPRINT_SPEED, 0.0, 1.0)
	if grounded and horizontal_speed > 0.6:
		bob_amplitude = lerpf(0.010, 0.022, gait_ratio)
		if _is_crouched:
			bob_amplitude *= 0.45
		_head_bob_phase += delta * lerpf(8.0, 14.0, gait_ratio)
	var bob := sin(_head_bob_phase) * bob_amplitude if grounded else 0.0

	# Damped spring produces a short landing compression and recovery.
	_landing_spring_velocity += (-_landing_offset * 58.0 - _landing_spring_velocity * 15.0) * delta
	_landing_offset += _landing_spring_velocity * delta
	var target_y := _camera_base_position.y + bob + _landing_offset
	_camera.position.y = lerpf(_camera.position.y, target_y, 1.0 - exp(-14.0 * delta))

	var strafe := Input.get_axis("move_left", "move_right")
	var target_roll := -strafe * deg_to_rad(2.2)
	_camera.rotation.z = lerpf(_camera.rotation.z, target_roll, 1.0 - exp(-8.0 * delta))

	var target_fov := _default_camera_fov
	if Input.is_action_pressed("sprint") and horizontal_speed > WALK_SPEED:
		target_fov = 79.0
	if _dash_time_left > 0.0:
		target_fov = 85.0
	_camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-10.0 * delta))

	_update_visual_body(delta, horizontal_speed)


func _update_visual_body(delta: float, horizontal_speed: float) -> void:
	if not is_instance_valid(_body_mesh):
		return
	var is_sprinting := Input.is_action_pressed("sprint") and horizontal_speed > WALK_SPEED
	var target_pitch := body_pitch_for_state(_is_sliding, is_sprinting)
	var strafe_input := Input.get_axis("move_left", "move_right")
	var target_roll := body_roll_for_strafe(strafe_input)
	var blend := 1.0 - exp(-8.0 * delta)
	_body_mesh.rotation.x = lerpf(_body_mesh.rotation.x, target_pitch, blend)
	_body_mesh.rotation.z = lerpf(_body_mesh.rotation.z, target_roll, blend)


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
		if is_instance_valid(_camera):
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


## Deterministic helpers are shared by the live controller and its unit tests.
static func jump_velocity_for_height(height_meters: float, gravity_meters_per_second_squared: float) -> float:
	if height_meters <= 0.0 or gravity_meters_per_second_squared <= 0.0:
		return 0.0
	return sqrt(2.0 * height_meters * gravity_meters_per_second_squared)


static func jump_release_velocity(vertical_speed: float, jump_button_held: bool, cut_already_applied: bool, cut_multiplier: float) -> float:
	if vertical_speed > 0.0 and not jump_button_held and not cut_already_applied:
		return vertical_speed * clampf(cut_multiplier, 0.0, 1.0)
	return vertical_speed


static func gravity_magnitude_along_up(gravity_vector: Vector3, up_direction: Vector3) -> float:
	if up_direction.is_zero_approx():
		return 0.0
	return maxf(0.0, -gravity_vector.dot(up_direction.normalized()))


static func velocity_after_gravity(current_velocity: Vector3, gravity_vector: Vector3, delta: float, up_direction: Vector3, terminal_speed: float) -> Vector3:
	var safe_delta := maxf(0.0, delta)
	var safe_terminal := maxf(0.0, terminal_speed)
	var up := up_direction.normalized() if not up_direction.is_zero_approx() else Vector3.UP
	var next_velocity := current_velocity + gravity_vector * safe_delta
	var vertical_speed := next_velocity.dot(up)
	if vertical_speed < -safe_terminal:
		next_velocity += up * (-safe_terminal - vertical_speed)
	return next_velocity


static func vertical_velocity_after_gravity(vertical_speed: float, gravity_meters_per_second_squared: float, delta: float, terminal_speed: float) -> float:
	var safe_gravity := maxf(0.0, gravity_meters_per_second_squared)
	var safe_delta := maxf(0.0, delta)
	var safe_terminal := maxf(0.0, terminal_speed)
	return maxf(vertical_speed - safe_gravity * safe_delta, -safe_terminal)


static func slide_entry_speed(current_speed: float, trigger_speed: float) -> float:
	if current_speed < maxf(0.0, trigger_speed):
		return 0.0
	return maxf(0.0, current_speed)


static func body_pitch_for_state(is_sliding: bool, is_sprinting: bool) -> float:
	if is_sliding:
		return BODY_SLIDE_LEAN
	if is_sprinting:
		return BODY_SPRINT_LEAN
	return 0.0


static func body_roll_for_strafe(strafe_input: float) -> float:
	return BODY_STRAFE_LEAN * clampf(strafe_input, -1.0, 1.0)


static func horizontal_velocity_step(current_velocity: Vector3, desired_velocity: Vector3, acceleration: float, delta: float) -> Vector3:
	var current := Vector3(current_velocity.x, 0.0, current_velocity.z)
	var desired := Vector3(desired_velocity.x, 0.0, desired_velocity.z)
	return current.move_toward(desired, maxf(0.0, acceleration * delta))


static func desired_move_velocity(input_vector: Vector2, basis: Basis, speed: float) -> Vector3:
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if local_direction.length_squared() > 1.0:
		local_direction = local_direction.normalized()
	var world_direction := basis * local_direction
	world_direction.y = 0.0
	if world_direction.is_zero_approx():
		return Vector3.ZERO
	return world_direction.normalized() * maxf(0.0, speed)


static func slide_speed_after_friction(initial_speed: float, friction: float, delta: float) -> float:
	return maxf(0.0, initial_speed - maxf(0.0, friction) * maxf(0.0, delta))


## The first recovered record changes the shape of the fourth. Same three clues,
## different interpretation depending on which part of the city the player
## learned to distrust first.
static func unwritten_fragments_for_order(discovery_order: Array[String]) -> PackedStringArray:
	if discovery_order.is_empty():
		return PackedStringArray([
			"The page is blank. Then a line appears: 'You were not meant to find me.'",
			"'The Ledger records what people surrender. It never records who taught them to surrender it.'",
			"'Look beneath the first rule. The author signed it with a name that was removed.'"
		])
	match discovery_order[0]:
		"echo_south_gate":
			return PackedStringArray([
			"The page smells of wet stone. 'The first gate did not keep people out. It kept their old lives from following them in.'",
			"'The woman at the toll was not selling her home. She was paying to forget the road that led back to it.'",
			"'Find the route that appears only when nobody remembers arriving.'"
			])
		"echo_memory_exchange":
			return PackedStringArray([
			"A price is written on the blank page: ZERO. Beneath it: 'The first auction had no buyers.'",
			"'The Founders did not sell memories. They sold the right to decide which memories counted as property.'",
			"'The auctioneer's hammer was a judge's gavel. The room was a courtroom.'"
			])
		"echo_assessor_hall":
			return PackedStringArray([
			"The page bears the Hall's seal, but the seal is stamped from the inside.",
			"'The first Assessor was not a clerk. They were the first person to remember a crime nobody else could remember.'",
			"'The founding record is filed under the name of its victim.'"
		])
		_:
			return PackedStringArray([
			"The page has no date. 'You found the wrong beginning.'",
			"'The city has many first memories. The Ledger has only one first entry.'",
			"'The next record is not hidden in a vault. It is hidden in a person.'"
			])
