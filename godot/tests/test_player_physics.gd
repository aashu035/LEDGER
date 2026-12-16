extends TestCase
## Physical player movement math. These tests exercise the exact helper
## functions used by the live CharacterBody3D controller.

const Player := preload("res://scenes/player.gd")


func make_physical_player() -> Node:
	var player: Node = Player.new()
	var collider := CollisionShape3D.new()
	collider.name = "Collision"
	var capsule := CapsuleShape3D.new()
	capsule.height = Player.STAND_CAPSULE_HEIGHT
	collider.shape = capsule
	collider.position.y = Player.STAND_CAPSULE_HEIGHT * 0.5
	player.add_child(collider)
	return player


func test_jump_impulse_reaches_the_requested_ballistic_height() -> void:
	var height := Player.JUMP_HEIGHT_METERS
	var gravity := 9.8
	var jump_speed := Player.jump_velocity_for_height(height, gravity)
	var reconstructed_height := jump_speed * jump_speed / (2.0 * gravity)
	check(absf(reconstructed_height - height) < 0.0001, "jump impulse reaches configured height")


func test_live_vertical_solver_reaches_the_reference_jump_apex_at_120_hz() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var player: Node = make_physical_player()
	track(player)
	tree.root.add_child(player)
	await tree.physics_frame
	var previous_mouse_mode := Input.mouse_mode
	var step := 1.0 / 120.0
	var height := 0.0
	var apex := 0.0

	Input.action_press("jump")
	player.call("_perform_jump")
	var launch_velocity: Vector3 = player.get("velocity")
	var gravity_vector: Vector3 = player.call("get_gravity")
	var jump_held := Input.is_action_pressed("jump")
	for _frame in 240:
		player.call("_apply_vertical_physics", step)
		var current_velocity: Vector3 = player.get("velocity")
		height += current_velocity.y * step
		apex = maxf(apex, height)
		if current_velocity.y <= 0.0:
			break

	Input.action_release("jump")
	Input.mouse_mode = previous_mouse_mode
	check(jump_held, "synthetic jump input remains held during the ballistic test")
	check(launch_velocity.y > 0.0, "jump action creates an upward launch impulse")
	check(absf(apex - Player.JUMP_HEIGHT_METERS) < 0.025,
		"live gravity apex %.4f m, launch %.4f m/s, gravity %s, held=%s" % [apex, launch_velocity.y, gravity_vector, jump_held])


func test_invalid_jump_height_or_gravity_never_generates_an_impulse() -> void:
	check_eq(Player.jump_velocity_for_height(0.0, 9.8), 0.0, "zero height produces no jump")
	check_eq(Player.jump_velocity_for_height(-2.0, 9.8), 0.0, "negative height produces no jump")
	check_eq(Player.jump_velocity_for_height(1.0, 0.0), 0.0, "zero gravity produces no impulse")


func test_constant_gravity_applies_the_same_acceleration_during_rise_and_fall() -> void:
	var rising := Player.vertical_velocity_after_gravity(3.0, 9.8, 0.5, 48.0)
	var falling := Player.vertical_velocity_after_gravity(-3.0, 9.8, 0.5, 48.0)
	check(absf(rising - (-1.9)) < 0.0001, "gravity reduces rising velocity by 4.9 m/s in half a second")
	check(absf(falling - (-7.9)) < 0.0001, "the same gravity acts during descent")
	check_eq(Player.vertical_velocity_after_gravity(-100.0, 9.8, 1.0, 48.0), -48.0, "terminal fall speed is clamped")


func test_early_jump_release_cuts_upward_velocity_once_without_changing_gravity() -> void:
	var launch_speed := Player.jump_velocity_for_height(Player.JUMP_HEIGHT_METERS, 9.8)
	var held_speed := Player.jump_release_velocity(launch_speed, true, false, Player.JUMP_CUT_MULTIPLIER)
	var cut_speed := Player.jump_release_velocity(launch_speed, false, false, Player.JUMP_CUT_MULTIPLIER)
	var repeated_cut := Player.jump_release_velocity(cut_speed, false, true, Player.JUMP_CUT_MULTIPLIER)
	check_eq(held_speed, launch_speed, "holding jump preserves the ballistic launch speed")
	check(absf(cut_speed - launch_speed * Player.JUMP_CUT_MULTIPLIER) < 0.0001, "early release reduces upward velocity once")
	check_eq(repeated_cut, cut_speed, "release cannot repeatedly multiply velocity on later frames")


func test_slide_entry_never_increases_horizontal_speed() -> void:
	var entry_speed := Player.slide_entry_speed(4.4, Player.SLIDE_TRIGGER_SPEED)
	var below_threshold := Player.slide_entry_speed(3.2, Player.SLIDE_TRIGGER_SPEED)
	check_eq(entry_speed, 4.4, "slide preserves the player's measured entry speed")
	check_eq(below_threshold, 0.0, "below-threshold movement cannot start a powered slide")
	check(entry_speed <= 4.4, "slide entry creates no kinetic energy")


func test_horizontal_acceleration_is_time_scaled_and_preserves_no_vertical_speed() -> void:
	var current := Vector3(0.0, 7.0, 0.0)
	var desired := Vector3(10.0, 0.0, 0.0)
	var moved := Player.horizontal_velocity_step(current, desired, 3.5, 0.1)
	check(absf(moved.x - 0.35) < 0.0001, "3.5 metres per second squared adds 0.35 metres per second over one tenth second")
	check_eq(moved.y, 0.0, "horizontal solver never carries vertical velocity")
	check_eq(moved.z, 0.0, "straight movement has no sideways component")


func test_ground_braking_reduces_speed_without_reversing() -> void:
	var current := Vector3(5.0, 0.0, 0.0)
	var stopped := Player.horizontal_velocity_step(current, Vector3.ZERO, 3.0, 0.5)
	check(absf(stopped.x - 3.5) < 0.0001, "3 m/s² braking removes 1.5 m/s over half a second")
	check(stopped.x >= 0.0, "braking cannot reverse the player")


func test_diagonal_input_is_normalized_to_the_same_top_speed() -> void:
	var diagonal := Player.desired_move_velocity(Vector2(1.0, -1.0), Basis.IDENTITY, 5.0)
	var forward := Player.desired_move_velocity(Vector2(0.0, -1.0), Basis.IDENTITY, 5.0)
	check(absf(diagonal.length() - 5.0) < 0.0001, "diagonal movement does not exceed walk speed")
	check(absf(forward.length() - 5.0) < 0.0001, "forward movement uses the configured speed")
	check(absf(diagonal.length() - forward.length()) < 0.0001, "diagonal and forward speed are equal")


func test_camera_relative_movement_respects_yaw_basis() -> void:
	var rotated_basis := Basis(Vector3.UP, PI * 0.5)
	var forward := Player.desired_move_velocity(Vector2(0.0, -1.0), rotated_basis, 5.0)
	check(absf(forward.x + 5.0) < 0.0001, "forward input follows the player's yaw")
	check(absf(forward.z) < 0.0001, "yaw rotated forward input no longer moves along world Z")


func test_slide_friction_is_frame_rate_independent_for_linear_friction() -> void:
	var one_step := Player.slide_speed_after_friction(4.55, 3.0, 0.5)
	var many_steps := 4.55
	for _frame in 5:
		many_steps = Player.slide_speed_after_friction(many_steps, 3.0, 0.1)
	check(absf(one_step - 3.05) < 0.0001, "single half-second slide update")
	check(absf(many_steps - one_step) < 0.0001, "five smaller updates produce the same slide speed")


func test_no_input_has_no_desired_horizontal_velocity() -> void:
	var desired := Player.desired_move_velocity(Vector2.ZERO, Basis.IDENTITY, 7.4)
	check_eq(desired, Vector3.ZERO, "released movement keys stop generating a target velocity")



func test_visual_body_pitch_matches_sprint_and_slide_states() -> void:
	var neutral := Player.body_pitch_for_state(false, false)
	var sprint := Player.body_pitch_for_state(false, true)
	var slide := Player.body_pitch_for_state(true, true)
	check_eq(neutral, 0.0, "ordinary gait keeps the body upright")
	check(absf(rad_to_deg(sprint) + 3.0) < 0.0001, "sprint adds a restrained forward body lean")
	check(absf(rad_to_deg(slide) + 11.0) < 0.0001, "slide lowers and pitches the capsule body")


func test_visual_body_roll_tracks_strafe_and_clamps_input() -> void:
	var left := Player.body_roll_for_strafe(-1.0)
	var neutral := Player.body_roll_for_strafe(0.0)
	var right := Player.body_roll_for_strafe(1.0)
	check(left > 0.0, "left strafe leans the visible body left")
	check_eq(neutral, 0.0, "no strafe keeps the visible body level")
	check(right < 0.0, "right strafe leans the visible body right")
	check_eq(Player.body_roll_for_strafe(4.0), right, "strafe body lean clamps beyond full input")



func test_area_gravity_override_changes_launch_speed_but_preserves_jump_height() -> void:
	var up := Vector3.UP
	var standard_gravity := Player.gravity_magnitude_along_up(Vector3(0.0, -9.8, 0.0), up)
	var low_gravity := Player.gravity_magnitude_along_up(Vector3(0.0, -3.0, 0.0), up)
	var standard_launch := Player.jump_velocity_for_height(Player.JUMP_HEIGHT_METERS, standard_gravity)
	var low_launch := Player.jump_velocity_for_height(Player.JUMP_HEIGHT_METERS, low_gravity)
	var standard_height := standard_launch * standard_launch / (2.0 * standard_gravity)
	var low_height := low_launch * low_launch / (2.0 * low_gravity)
	check(standard_launch > low_launch, "lower Area3D gravity requires a lower jump impulse")
	check(absf(standard_height - Player.JUMP_HEIGHT_METERS) < 0.0001, "default gravity keeps the same target jump height")
	check(absf(low_height - Player.JUMP_HEIGHT_METERS) < 0.0001, "custom gravity keeps the same target jump height")
	check_eq(Player.gravity_magnitude_along_up(Vector3.ZERO, up), 0.0, "zero gravity has no gravity-driven launch impulse")


func test_gravity_vector_applies_acceleration_and_caps_fall_speed_along_up_axis() -> void:
	var up := Vector3.UP
	var start := Vector3(3.0, 10.0, -2.0)
	var next_velocity := Player.velocity_after_gravity(start, Vector3(1.0, -10.0, 0.0), 0.2, up, 48.0)
	check(absf(next_velocity.x - 3.2) < 0.0001, "gravity vector can contribute a sideways component")
	check(absf(next_velocity.y - 8.0) < 0.0001, "vertical gravity is integrated once over delta")
	check_eq(next_velocity.z, -2.0, "unaffected axis retains its velocity")
	var capped := Player.velocity_after_gravity(Vector3(0.0, -40.0, 0.0), Vector3(0.0, -9.8, 0.0), 1.0, up, 48.0)
	check_eq(capped.y, -48.0, "terminal fall speed is applied along the character up axis")



func test_live_player_jump_reads_the_physics_world_gravity_vector() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var previous_mouse_mode := Input.mouse_mode
	var player: Node = make_physical_player()
	track(player)
	tree.root.add_child(player)
	await tree.physics_frame
	var world_gravity: Vector3 = player.call("get_gravity")
	var expected_strength := Player.gravity_magnitude_along_up(world_gravity, Vector3.UP)
	var live_strength: float = player.call("_gravity_strength_along_up")
	player.call("_perform_jump")
	var launched_velocity: Vector3 = player.get("velocity")
	var expected_launch := Player.jump_velocity_for_height(Player.JUMP_HEIGHT_METERS, expected_strength)
	check(expected_strength > 0.0, "a detached test body still receives configured world gravity")
	check(absf(live_strength - expected_strength) < 0.0001, "controller reads effective physics-space gravity or the detached-world fallback")
	check(absf(launched_velocity.y - expected_launch) < 0.0001, "jump impulse is derived from the effective physics-world gravity")
	Input.mouse_mode = previous_mouse_mode



func test_player_falls_and_lands_on_a_static_floor_without_tunnelling() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var previous_mouse_mode := Input.mouse_mode
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(40.0, 1.0, 40.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position.y = -0.5
	track(floor_body)
	tree.root.add_child(floor_body)

	var player: CharacterBody3D = make_physical_player()
	player.position = Vector3(0.0, 3.0, 0.0)
	track(player)
	tree.root.add_child(player)

	for _frame in 150:
		await tree.physics_frame

	check(player.is_on_floor(), "player reports grounded after falling onto the static floor")
	check(player.global_position.y >= -0.025 and player.global_position.y <= 0.08,
		"capsule bottom rests on the floor plane; player y=%0.4f" % player.global_position.y)
	check(absf(player.velocity.y) < 0.5, "floor contact removes downward velocity")
	Input.mouse_mode = previous_mouse_mode


func test_real_area3d_override_changes_player_gravity_and_jump_impulse() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var previous_mouse_mode := Input.mouse_mode
	var area := Area3D.new()
	area.name = "LowGravityTestArea"
	area.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	area.gravity = 3.0
	area.gravity_direction = Vector3.DOWN
	area.gravity_point = false
	area.priority = 10
	var area_collision := CollisionShape3D.new()
	var area_shape := BoxShape3D.new()
	area_shape.size = Vector3(12.0, 12.0, 12.0)
	area_collision.shape = area_shape
	area.add_child(area_collision)
	track(area)
	tree.root.add_child(area)

	var player: CharacterBody3D = make_physical_player()
	player.position = Vector3.ZERO
	track(player)
	tree.root.add_child(player)
	await tree.physics_frame
	await tree.physics_frame

	var low_gravity: Vector3 = player.get_gravity()
	check(absf(low_gravity.y + 3.0) < 0.05 and absf(low_gravity.x) < 0.05,
		"Area3D SPACE_OVERRIDE_REPLACE supplies 3 m/s² down; got %s" % low_gravity)
	player.velocity = Vector3.ZERO
	player.call("_perform_jump")
	var jump_speed := player.velocity.y
	var expected_speed := Player.jump_velocity_for_height(Player.JUMP_HEIGHT_METERS, 3.0)
	check(absf(jump_speed - expected_speed) < 0.03,
		"live jump impulse uses local Area3D gravity; expected %0.3f, got %0.3f" % [expected_speed, jump_speed])

	area.gravity = 0.0
	await tree.physics_frame
	var zero_gravity: Vector3 = player.get_gravity()
	check(zero_gravity.length() < 0.05, "Area3D can intentionally replace world gravity with zero; got %s" % zero_gravity)
	Input.mouse_mode = previous_mouse_mode
