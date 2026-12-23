extends SceneTree
## Scene-level smoke runner for the first-person Assessment Chamber.
## Waits through the actual hand tweens and uses the scene's real interaction methods.

var _checks := 0
var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed := load("res://assessment_chamber_3d.tscn") as PackedScene
	_check(packed != null, "3D chamber scene loads")
	if packed == null:
		_finish()
		return

	var chamber := packed.instantiate() as Node3D
	_check(chamber != null, "scene root is Node3D")
	if chamber == null:
		_finish()
		return
	root.add_child(chamber)
	await process_frame

	var player := chamber.get("_player") as CharacterBody3D
	var subject := chamber.get("_subject") as Node3D
	var counter := chamber.get("_counter") as Node3D
	var hand := chamber.get("_hand_rig") as Node3D
	var camera := chamber.get("_camera") as Camera3D
	var choices := chamber.get("_choice_panel") as Panel
	var economy: Variant = chamber.get("_economy")

	_check(player != null and subject != null and counter != null, "player, assessment subject and counter are built")
	_check(hand != null and hand.find_child("Finger0", true, false) != null,
		"first-person hand has visible articulated fingers")
	_check(hand != null and hand.find_child("ThumbRoot", true, false) != null,
		"thumb articulation exists")
	var palm := hand.find_child("Palm", true, false) as Node3D if hand != null else null
	_check(palm != null and camera != null, "first-person hand and camera are linked")
	if palm != null and camera != null:
		var palm_from_camera := palm.global_position - camera.global_position
		_check(palm_from_camera.y < -0.35 and palm_from_camera.y > -1.05,
			"palm stays within the lower camera frame rather than below the floor")
		_check(palm_from_camera.z < -0.55 and palm_from_camera.z > -1.2,
			"palm remains forward of the camera, visible during idle hold")
	_check(chamber.find_child("CurvedArchiveWall", true, false) != null,
		"curved stone chamber is present")
	_check(chamber.find_child("AssessmentDais", true, false) != null,
		"round assessment dais is present")
	var subject_collision := chamber.find_child("AssessmentSubjectCollision", true, false) as StaticBody3D
	var counter_collision := chamber.find_child("CounterPedestal", true, false) as StaticBody3D
	var pillar_collision := chamber.find_child("PillarShaft_00", true, false) as StaticBody3D
	_check(subject_collision != null and subject_collision.get_node_or_null("CollisionShape3D") is CollisionShape3D,
		"assessment subject has collision")
	_check(counter_collision != null and counter_collision.get_node_or_null("CollisionShape3D") is CollisionShape3D,
		"counter has collision")
	_check(pillar_collision != null and pillar_collision.get_node_or_null("CollisionShape3D") is CollisionShape3D,
		"pillar has collision")
	_check(player != null and (player.collision_mask & 1) != 0,
		"player collision mask includes environment obstacles")

	# Exercise the actual chamber _physics_process -> CharacterBody3D.move_and_slide path.
	# These are physical approaches, not tree/node-presence checks.
	if subject_collision != null and counter_collision != null and pillar_collision != null:
		await _attempt_blocked_approach(
			chamber, player, subject_collision,
			subject.global_position + Vector3(0.0, 0.0, 2.15),
			0.52, "assessment subject"
		)
		await _attempt_blocked_approach(
			chamber, player, counter_collision,
			Vector3(counter.global_position.x, 0.0, counter.global_position.z + 2.2),
			0.70, "counter"
		)
		await _attempt_blocked_approach(
			chamber, player, pillar_collision,
			Vector3(pillar_collision.global_position.x, 0.0, pillar_collision.global_position.z + 2.0),
			0.42, "pillar"
		)
	player.global_position = Vector3(0.0, 0.0, 5.15)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	await physics_frame
	var subject_head_for_face := chamber.get("_subject_head_pivot") as Node3D
	var visible_eye_features := 0
	if subject_head_for_face != null:
		for feature in subject_head_for_face.get_children():
			if String(feature.name).begins_with("AssessmentSubjectEyeWhite_"):
				visible_eye_features += 1
	_check(visible_eye_features == 2, "AssessmentSubject has two readable eye features facing the player")
	_check(subject_head_for_face != null and subject_head_for_face.find_child("AssessmentSubjectMouth", true, false) != null,
		"AssessmentSubject has a visible mouth instead of a blank cutout head")
	_check(choices != null and not choices.visible, "economic choice is hidden before account settlement")
	_check(ProjectSettings.get_setting("autoload/LedgerService", null) == null,
		"standalone project has no LedgerService autoload")
	if player == null or subject == null or counter == null or hand == null or economy == null:
		chamber.queue_free()
		_finish()
		return

	# Invalid interaction from the starting position must be side-effect free.
	chamber.call("_interact")
	_check(chamber.get("_phase") == "await_extraction", "out-of-range interaction does not extract")
	_check(economy.snapshot()["wallet_marks"] == 0, "invalid interaction mints no marks")

	# Interrupt extraction, reset during the tween, then allow the old tween time to elapse.
	player.global_position = subject.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	_check(chamber.get("_phase") == "extracting", "near assessment subject starts extraction")
	chamber.call("_reset_sandbox")
	economy = chamber.get("_economy")
	await create_timer(2.05).timeout
	_check(chamber.get("_phase") == "await_extraction", "reset cancels an in-flight extraction")
	_check(economy.snapshot()["wallet_marks"] == 0, "cancelled extraction grants no currency")
	_check(not bool(hand.get("_is_busy")), "hand rig is released after interrupted gesture")

	# Full first branch: extraction -> deposit -> settle -> hold marks in reserve.
	player.global_position = subject.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	await create_timer(2.10).timeout
	_check(chamber.get("_phase") == "carrying_memory", "completed extraction leaves memory in hand")
	_check(hand.find_child("HeldMemory", true, false) != null, "held memory is attached to the animated palm")
	var subject_head := chamber.get("_subject_head_pivot") as Node3D
	_check(subject_head != null and subject_head.rotation.is_zero_approx(),
		"clean tutorial extraction leaves the consenting subject composed")

	# Interrupt deposit after the hand starts moving. The cancelled tween must
	# not complete a deposit callback or credit a wallet after reset.
	player.global_position = counter.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	_check(chamber.get("_phase") == "depositing", "near counter starts deposit gesture")
	chamber.call("_reset_sandbox")
	economy = chamber.get("_economy")
	await create_timer(1.42).timeout
	_check(chamber.get("_phase") == "await_extraction", "reset cancels an in-flight deposit")
	_check(economy.snapshot()["wallet_marks"] == 0, "cancelled deposit credits no marks")
	_check(not bool(hand.get("_is_busy")), "hand rig is released after interrupted deposit")

	# Re-extract for the valid full transaction path.
	player.global_position = subject.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	await create_timer(2.10).timeout
	_check(chamber.get("_phase") == "carrying_memory", "extraction can be repeated after cancelled deposit")

	# Trying to deposit from too far away must not credit the wallet.
	player.global_position = counter.global_position + Vector3(0.0, 0.0, 4.2)
	chamber.call("_interact")
	_check(chamber.get("_phase") == "carrying_memory", "out-of-range counter interaction is refused")
	_check(economy.snapshot()["wallet_marks"] == 0, "out-of-range deposit mints no marks")

	player.global_position = counter.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	await create_timer(1.42).timeout
	var after_deposit: Dictionary = economy.snapshot()
	_check(chamber.get("_phase") == "account_due", "deposit completes before account payment")
	_check(after_deposit["wallet_marks"] == 12 and after_deposit["account_due"] == 6,
		"deposit credits 12 marks and leaves six due")
	_check(hand.find_child("HeldMemory", true, false) == null, "deposit releases the held memory orb")

	# A player still near assessment subject cannot use the counter action out of sequence.
	player.global_position = subject.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	_check(chamber.get("_phase") == "account_due", "account due cannot be bypassed at the wrong target")

	player.global_position = counter.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	_check(chamber.get("_phase") == "choice", "account payment unlocks economic choice")
	_check(choices.visible, "choice panel becomes visible after settlement")
	_check(economy.snapshot()["wallet_marks"] == 6 and economy.snapshot()["account_due"] == 0,
		"account payment deducts six marks exactly once")
	chamber.call("_choose_reserve")
	var saved: Dictionary = economy.snapshot()
	_check(chamber.get("_phase") == "marks_reserved", "reserve branch commits")
	_check(saved["reserved_marks"] == 6 and not saved["buyback_available"],
		"reserve branch holds six without unlocking buy-back")

	# Reset and replay using the alternate capacity path.
	chamber.call("_reset_sandbox")
	economy = chamber.get("_economy")
	_check(chamber.get("_phase") == "await_extraction", "reset returns to opening phase")
	subject_head = chamber.get("_subject_head_pivot") as Node3D
	_check(subject_head != null and subject_head.rotation.is_zero_approx(),
		"reset restores the assessment subject's neutral pose")
	_check(economy.snapshot()["wallet_marks"] == 0, "reset clears ephemeral economy state only")

	player.global_position = subject.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	await create_timer(2.10).timeout
	_check(chamber.get("_phase") == "carrying_memory", "second extraction can be performed after reset")
	player.global_position = counter.global_position + Vector3(0.0, 0.0, 2.0)
	chamber.call("_interact")
	await create_timer(1.42).timeout
	chamber.call("_interact")
	_check(chamber.get("_phase") == "choice", "second account payment reaches choice phase")
	chamber.call("_choose_capacity")
	var capacity_state: Dictionary = economy.snapshot()
	_check(chamber.get("_phase") == "capacity_bought", "capacity branch commits")
	_check(capacity_state["wallet_marks"] == 2 and capacity_state["capacity_slots"] == 2,
		"capacity branch spends four and adds one slot")
	_check(not choices.visible, "choice panel closes after decision")

	# Reset after a committed choice and make sure no state leaks into the next run.
	chamber.call("_reset_sandbox")
	economy = chamber.get("_economy")
	_check(economy.snapshot()["wallet_marks"] == 0, "final reset clears sandbox wallet")
	_check(chamber.get("_phase") == "await_extraction", "final reset restores opening phase")

	chamber.queue_free()
	await process_frame
	_finish()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr("FAIL  " + failure)
	print("RESULT: %d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() and _checks > 0 else 1)


func _attempt_blocked_approach(
	chamber: Node3D,
	player: CharacterBody3D,
	obstacle: PhysicsBody3D,
	start_position: Vector3,
	minimum_gap: float,
	label: String
) -> void:
	chamber.set_physics_process(true)
	player.global_position = start_position
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await physics_frame

	Input.action_press("move_forward")
	var wall_contact_detected := false
	for _frame in 120:
		await physics_frame
		if player.is_on_wall() or player.get_slide_collision_count() > 1:
			wall_contact_detected = true
			break
	Input.action_release("move_forward")
	for _frame in 6:
		await physics_frame

	var player_position := player.global_position
	var obstacle_position := obstacle.global_position
	var horizontal_gap := Vector2(
		player_position.x - obstacle_position.x,
		player_position.z - obstacle_position.z
	).length()
	_check(player_position.z > obstacle_position.z + 0.1,
		"real movement cannot pass through %s" % label)
	_check(horizontal_gap >= minimum_gap,
		"%s collision keeps the player outside the obstacle" % label)
	_check(wall_contact_detected,
		"%s approach reports a wall collision during actual movement" % label)

	Input.action_release("move_forward")
	player.velocity = Vector3.ZERO
