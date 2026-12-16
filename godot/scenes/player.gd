extends CharacterBody3D

const SPEED := 5.0
const SPRINT_SPEED := 8.5
const JUMP_VELOCITY := 4.5
const DASH_SPEED := 15.0
const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.25
const WEATHER_DASH_COOLDOWN := 0.35
const WEATHER_DASH_SPEED := 20.0
const ECHO_REWARD_GOAL := 3
const VALID_ECHO_IDS := PackedStringArray(["echo_south_gate", "echo_memory_exchange", "echo_assessor_hall"])
const MOUSE_SENSITIVITY := 0.0022
const LOOK_LIMIT := deg_to_rad(85.0)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var memory_sight_enabled: bool = false
var recovered_echoes: Dictionary = {}
var recovered_echo_order: Array[String] = []
var echo_step_unlocked: bool = false
var weather_dash_charges: int = 0
var weather_echo_rewards: Dictionary = {}
var _dash_speed: float = DASH_SPEED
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

	if Input.is_action_just_pressed("echo_step") and ((echo_step_unlocked and _dash_cooldown_left <= 0.0) or weather_dash_charges > 0):
		_start_echo_step()

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if _dash_time_left > 0.0:
		velocity.x = _dash_direction.x * _dash_speed
		velocity.z = _dash_direction.z * _dash_speed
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
	if weather_dash_charges > 0:
		weather_dash_charges -= 1
		_dash_speed = WEATHER_DASH_SPEED
		_dash_cooldown_left = WEATHER_DASH_COOLDOWN
	else:
		_dash_speed = DASH_SPEED
		_dash_cooldown_left = DASH_COOLDOWN
	var hud := get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("ECHO STEP")


func on_weather_echo_completed(echo_id: String) -> void:
	if echo_id.is_empty() or weather_echo_rewards.has(echo_id):
		return
	weather_echo_rewards[echo_id] = true
	weather_dash_charges = mini(weather_dash_charges + 1, 2)
	var hud := get_tree().root.find_child("HUD", true, false) as Control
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
