extends TestCase
## Physical player movement math. These tests exercise the exact helper
## functions used by the live CharacterBody3D controller.

const Player := preload("res://scenes/player.gd")


func test_jump_impulse_reaches_the_requested_ballistic_height() -> void:
	var height := 1.35
	var gravity := 9.8
	var jump_speed := Player.jump_velocity_for_height(height, gravity)
	var reconstructed_height := jump_speed * jump_speed / (2.0 * gravity)
	check(absf(reconstructed_height - height) < 0.0001, "jump impulse reaches configured height")


func test_invalid_jump_height_or_gravity_never_generates_an_impulse() -> void:
	check_eq(Player.jump_velocity_for_height(0.0, 9.8), 0.0, "zero height produces no jump")
	check_eq(Player.jump_velocity_for_height(-2.0, 9.8), 0.0, "negative height produces no jump")
	check_eq(Player.jump_velocity_for_height(1.0, 0.0), 0.0, "zero gravity produces no impulse")


func test_gravity_changes_for_rising_falling_and_released_jump_phases() -> void:
	var held := Player.gravity_multiplier_for_motion(3.0, true, true)
	var held_after_boost := Player.gravity_multiplier_for_motion(3.0, true, false)
	var released := Player.gravity_multiplier_for_motion(3.0, false, false)
	var falling := Player.gravity_multiplier_for_motion(-3.0, true, true)
	check(held < 1.0, "held jump softens gravity during the jump extension window")
	check_eq(held_after_boost, 1.0, "continuing to hold after the extension window restores normal gravity")
	check(released > held_after_boost, "releasing jump early shortens the rise")
	check(falling > 1.0, "falling gravity is stronger than default")
	check_eq(Player.gravity_multiplier_for_motion(0.0, true), 1.0, "neutral vertical velocity uses normal gravity")


func test_horizontal_acceleration_is_time_scaled_and_preserves_no_vertical_speed() -> void:
	var current := Vector3(0.0, 7.0, 0.0)
	var desired := Vector3(10.0, 0.0, 0.0)
	var moved := Player.horizontal_velocity_step(current, desired, 10.0, 0.1)
	check(absf(moved.x - 1.0) < 0.0001, "ten metres per second squared adds one metre per second over one tenth second")
	check_eq(moved.y, 0.0, "horizontal solver never carries vertical velocity")
	check_eq(moved.z, 0.0, "straight movement has no sideways component")


func test_ground_braking_reduces_speed_without_reversing() -> void:
	var current := Vector3(5.0, 0.0, 0.0)
	var stopped := Player.horizontal_velocity_step(current, Vector3.ZERO, 20.0, 0.1)
	check(absf(stopped.x - 3.0) < 0.0001, "braking removes two metres per second over one tenth second")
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
	var one_step := Player.slide_speed_after_friction(8.2, 5.0, 0.5)
	var many_steps := 8.2
	for _frame in 5:
		many_steps = Player.slide_speed_after_friction(many_steps, 5.0, 0.1)
	check(absf(one_step - 5.7) < 0.0001, "single half-second slide update")
	check(absf(many_steps - one_step) < 0.0001, "five smaller updates produce the same slide speed")


func test_no_input_has_no_desired_horizontal_velocity() -> void:
	var desired := Player.desired_move_velocity(Vector2.ZERO, Basis.IDENTITY, 7.4)
	check_eq(desired, Vector3.ZERO, "released movement keys stop generating a target velocity")
