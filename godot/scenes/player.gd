extends CharacterBody3D

const SPEED := 5.0
const SPRINT_SPEED := 8.5
const JUMP_VELOCITY := 4.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var memory_sight_enabled: bool = false


func _ready() -> void:
	$Camera3D.make_current()
	add_to_group("player")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var move_speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("memory_sight") and not (event is InputEventKey and (event as InputEventKey).echo):
		memory_sight_enabled = not memory_sight_enabled
		for echo in get_tree().get_nodes_in_group("memory_echoes"):
			echo.set_echo_sight(memory_sight_enabled)
		var hud := get_tree().root.find_child("HUD", true, false) as Control
		if is_instance_valid(hud):
			if memory_sight_enabled:
				hud.show_prompt("MEMORY SIGHT ACTIVE — follow the gold traces")
			else:
				hud.hide_prompt()
		get_viewport().set_input_as_handled()
