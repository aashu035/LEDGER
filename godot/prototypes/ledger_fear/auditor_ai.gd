extends Node
class_name AuditorBrain

signal player_caught
signal attack_telegraphed
signal state_changed(state_name: StringName)

enum State {
	DORMANT,
	PATROL,
	INVESTIGATE,
	CHASE,
	SEARCH,
	TELEGRAPH_ATTACK,
	RECOVER,
}

@export_group("Movement")
@export var patrol_speed := 2.2
@export var investigate_speed := 3.4
@export var chase_speed := 4.6
@export var acceleration := 16.0
@export var gravity := 24.0
@export var turn_speed := 5.5
@export var patrol_waypoints: PackedVector3Array = PackedVector3Array()

@export_group("Senses")
@export var sight_range := 10.0
@export var memory_light_sight_range := 14.0
@export_range(1.0, 180.0, 1.0) var sight_angle_degrees := 70.0
@export var eye_height := 1.35
@export var hearing_falloff := 1.0
@export var hidden_reveal_distance := 2.2

@export_group("Search and attack")
@export var search_duration := 6.0
@export var investigate_timeout := 9.0
@export var lost_sight_grace := 0.65
@export var attack_range := 1.35
@export var attack_telegraph_seconds := 0.85
@export var attack_cooldown_seconds := 2.8
@export var recover_seconds := 0.65
@export var wall_probe_distance := 1.15
@export var wall_probe_height := 0.7
@export var stuck_timeout := 1.4

var _body: CharacterBody3D
var _player: Node3D
var _configured := false
var _active := false
var _player_hidden := false

var _state: State = State.DORMANT
var _state_time := 0.0
var _attack_timer := 0.0
var _attack_cooldown := 0.0
var _stun_remaining := 0.0
var _lost_sight_time := 0.0
var _investigate_time := 0.0
var _search_center := Vector3.ZERO
var _search_target := Vector3.ZERO
var _search_leg := 0
var _patrol_index := 0
var _last_known_position := Vector3.ZERO
var _last_position := Vector3.ZERO
var _stuck_time := 0.0

const ARRIVAL_DISTANCE := 0.58
const ATTACK_RECOVERY_SPEED := 0.7
const SEARCH_OFFSETS: Array[Vector3] = [
	Vector3.ZERO,
	Vector3(1.5, 0.0, 0.0),
	Vector3(0.0, 0.0, -1.5),
	Vector3(-1.5, 0.0, 0.0),
	Vector3(0.0, 0.0, 1.5),
]


## Bind this brain to the environment-owned CharacterBody3D and the player.
## It begins dormant so the scene can stage the reflection reveal first.
func setup(body: CharacterBody3D, player: Node3D) -> void:
	_body = body
	_player = player
	_configured = is_instance_valid(_body) and is_instance_valid(_player)
	_active = false
	_player_hidden = false
	_state = State.DORMANT
	_state_time = 0.0
	_attack_timer = 0.0
	_attack_cooldown = 0.0
	_stun_remaining = 0.0
	_lost_sight_time = 0.0
	_investigate_time = 0.0
	_search_leg = 0
	_patrol_index = 0
	_stuck_time = 0.0
	if not _configured:
		push_error("AuditorBrain.setup requires a valid CharacterBody3D and player Node3D.")
		return

	_last_known_position = _player.global_position
	_search_center = _body.global_position
	_last_position = _body.global_position
	_ensure_patrol_route()
	state_changed.emit(&"dormant")


## Enable or pause sensing and movement. Calling set_active(true) begins patrol;
## a noise heard immediately afterward will switch it into investigate.
func set_active(active: bool) -> void:
	if not _configured or _active == active:
		return
	_active = active
	if active:
		_lost_sight_time = 0.0
		_investigate_time = 0.0
		_transition_to(State.PATROL)
	else:
		_transition_to(State.DORMANT)
		_body.velocity = Vector3.ZERO


## Noise is a world-space source and hearing radius, matching the player's
## footstep_noise signal. The Auditor investigates the sound's last location.
func hear_noise(origin: Vector3, radius: float) -> void:
	if not _configured or not _active or radius <= 0.0:
		return
	if _state == State.TELEGRAPH_ATTACK:
		return
	var hearing_distance := radius * hearing_falloff
	if _body.global_position.distance_to(origin) > hearing_distance:
		return
	if _state == State.CHASE and _can_see_player():
		return

	_last_known_position = origin
	_search_center = origin
	_investigate_time = 0.0
	_transition_to(State.INVESTIGATE)


## True means a hiding spot or other gameplay rule is suppressing visual
## detection. Walls are still checked independently with a physics ray.
func set_player_hidden(hidden: bool) -> void:
	_player_hidden = hidden


## Called by the Grief Pulse. A stun cancels an in-progress telegraph, giving
## the player a brief escape window without moving the Auditor through walls.
func stun_for(seconds: float) -> void:
	if not _configured or not _active or seconds <= 0.0:
		return
	_stun_remaining = maxf(_stun_remaining, seconds)
	if _state == State.TELEGRAPH_ATTACK:
		_attack_cooldown = maxf(_attack_cooldown, attack_cooldown_seconds * 0.5)
		_transition_to(State.RECOVER)


func _physics_process(delta: float) -> void:
	if not _configured or not is_instance_valid(_body) or not _body.is_inside_tree():
		return
	if not _active:
		return
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _stun_remaining > 0.0:
		_stun_remaining = maxf(0.0, _stun_remaining - delta)
		_move_body(Vector3.ZERO, 0.0, delta)
		return
	_state_time += delta

	var move_direction := Vector3.ZERO
	var move_speed := 0.0
	var target_position := _body.global_position
	var has_target := false

	match _state:
		State.PATROL:
			if _can_see_player():
				_acquire_player()
			else:
				target_position = _current_patrol_target()
				has_target = true
				move_speed = patrol_speed
				if _flat_distance(_body.global_position, target_position) <= ARRIVAL_DISTANCE:
					_advance_patrol()
					target_position = _current_patrol_target()

		State.INVESTIGATE:
			_investigate_time += delta
			if _can_see_player():
				_acquire_player()
			else:
				target_position = _last_known_position
				has_target = true
				move_speed = investigate_speed
				if _flat_distance(_body.global_position, target_position) <= ARRIVAL_DISTANCE:
					_begin_search()
				elif _investigate_time >= investigate_timeout:
					_begin_search()

		State.CHASE:
			if _can_see_player():
				_lost_sight_time = 0.0
				_last_known_position = _player.global_position
				var distance_to_player := _flat_distance(_body.global_position, _player.global_position)
				if distance_to_player <= attack_range and _attack_cooldown <= 0.0:
					_begin_attack()
				else:
					target_position = _player.global_position
					has_target = true
					move_speed = chase_speed
			else:
				_lost_sight_time += delta
				target_position = _last_known_position
				has_target = true
				move_speed = investigate_speed
				if _lost_sight_time >= lost_sight_grace:
					_begin_search()

		State.SEARCH:
			if _can_see_player():
				_acquire_player()
			else:
				if _state_time >= search_duration:
					_transition_to(State.PATROL)
				else:
					target_position = _search_target
					has_target = true
					move_speed = investigate_speed * 0.78
					if _flat_distance(_body.global_position, _search_target) <= ARRIVAL_DISTANCE:
						_advance_search()

		State.TELEGRAPH_ATTACK:
			if _can_turn_to_player():
				_face_toward(_player.global_position, delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				if _can_see_player() and _flat_distance(_body.global_position, _player.global_position) <= attack_range + 0.15:
					player_caught.emit()
				_attack_cooldown = attack_cooldown_seconds
				_transition_to(State.RECOVER)

		State.RECOVER:
			if _can_turn_to_player():
				_face_toward(_player.global_position, delta * ATTACK_RECOVERY_SPEED)
			if _state_time >= recover_seconds:
				if _can_see_player():
					_transition_to(State.CHASE)
				else:
					_begin_search()

		State.DORMANT:
			return

	if has_target and _state not in [State.TELEGRAPH_ATTACK, State.RECOVER]:
		var direction_to_target := target_position - _body.global_position
		direction_to_target.y = 0.0
		move_direction = _choose_wall_safe_direction(direction_to_target)
		if move_direction.length_squared() > 0.001:
			_face_toward(_body.global_position + move_direction, delta)
	else:
		move_speed = 0.0

	_update_stuck_timer(move_direction, delta)
	_move_body(move_direction, move_speed, delta)
	if _stuck_time >= stuck_timeout and _state in [State.INVESTIGATE, State.SEARCH]:
		_stuck_time = 0.0
		_begin_search()


func _begin_attack() -> void:
	if _state == State.TELEGRAPH_ATTACK:
		return
	_attack_timer = attack_telegraph_seconds
	_transition_to(State.TELEGRAPH_ATTACK)
	attack_telegraphed.emit()


func _acquire_player() -> void:
	_last_known_position = _player.global_position
	_lost_sight_time = 0.0
	_transition_to(State.CHASE)


func _begin_search() -> void:
	_search_center = _last_known_position
	_search_leg = 0
	_search_target = _search_center + SEARCH_OFFSETS[0]
	_transition_to(State.SEARCH)


func _advance_search() -> void:
	_search_leg += 1
	if _search_leg >= SEARCH_OFFSETS.size():
		_search_leg = 1
	_search_target = _search_center + SEARCH_OFFSETS[_search_leg]


func _transition_to(next_state: State) -> void:
	if _state == next_state:
		return
	_state = next_state
	_state_time = 0.0
	_stuck_time = 0.0
	if next_state == State.CHASE:
		_lost_sight_time = 0.0
	if next_state == State.INVESTIGATE:
		_investigate_time = 0.0
	state_changed.emit(_state_name(next_state))


func _state_name(state_value: State) -> StringName:
	match state_value:
		State.DORMANT:
			return &"dormant"
		State.PATROL:
			return &"patrol"
		State.INVESTIGATE:
			return &"investigate"
		State.CHASE:
			return &"chase"
		State.SEARCH:
			return &"search"
		State.TELEGRAPH_ATTACK:
			return &"telegraph_attack"
		State.RECOVER:
			return &"recover"
	return &"unknown"


func _can_see_player() -> bool:
	if not is_instance_valid(_player):
		return false
	var eye_position := _body.global_position + Vector3.UP * eye_height
	var target_position := _player_aim_position()
	var to_target := target_position - eye_position
	var distance := to_target.length()
	if distance <= 0.001:
		return true
	if _player_hidden and distance > hidden_reveal_distance:
		return false
	var visible_range := hidden_reveal_distance if _player_hidden else (memory_light_sight_range if _player_has_memory_light() else sight_range)
	if distance > visible_range:
		return false
	var horizontal_to_target := to_target
	horizontal_to_target.y = 0.0
	var forward := -_body.global_transform.basis.z
	forward.y = 0.0
	if horizontal_to_target.length_squared() > 0.001 and forward.length_squared() > 0.001:
		var half_angle := deg_to_rad(sight_angle_degrees * 0.5)
		if forward.normalized().dot(horizontal_to_target.normalized()) < cos(half_angle):
			return false
	return _ray_is_clear(eye_position, target_position)


func _can_turn_to_player() -> bool:
	return is_instance_valid(_player)


func _player_aim_position() -> Vector3:
	var camera_node := _player.get_node_or_null("Head/Camera3D")
	if camera_node is Node3D:
		return (camera_node as Node3D).global_position
	return _player.global_position + Vector3.UP * 1.2


func _player_has_memory_light() -> bool:
	var lamp := _player.find_child("MemoryLamp", true, false)
	return lamp is Light3D and (lamp as Light3D).visible


func _ray_is_clear(from: Vector3, to: Vector3) -> bool:
	var world := _body.get_world_3d()
	if world == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Object = hit.get("collider")
	if collider == _player:
		return true
	if collider is Node and _player.is_ancestor_of(collider as Node):
		return true
	return false


func _choose_wall_safe_direction(toward: Vector3) -> Vector3:
	if toward.length_squared() <= 0.001:
		return Vector3.ZERO
	var goal := toward.normalized()
	var angles := [0.0, 28.0, -28.0, 58.0, -58.0, 90.0, -90.0]
	var best_direction := Vector3.ZERO
	var best_score := -INF
	for angle in angles:
		var candidate := goal.rotated(Vector3.UP, deg_to_rad(angle)).normalized()
		if not _motion_ray_is_clear(candidate):
			continue
		var score := candidate.dot(goal) - absf(angle) * 0.0015
		if score > best_score:
			best_score = score
			best_direction = candidate
	return best_direction


func _motion_ray_is_clear(direction: Vector3) -> bool:
	var world := _body.get_world_3d()
	if world == null:
		return false
	var from := _body.global_position + Vector3.UP * wall_probe_height
	var to := from + direction.normalized() * wall_probe_distance
	var query := PhysicsRayQueryParameters3D.create(from, to, _body.collision_mask)
	query.exclude = [_body.get_rid()]
	query.collide_with_areas = false
	return world.direct_space_state.intersect_ray(query).is_empty()


func _move_body(direction: Vector3, speed: float, delta: float) -> void:
	if not is_instance_valid(_body):
		return
	var horizontal_direction := direction
	horizontal_direction.y = 0.0
	if horizontal_direction.length_squared() > 0.001:
		horizontal_direction = horizontal_direction.normalized()
	var target_velocity := horizontal_direction * speed
	_body.velocity.x = move_toward(_body.velocity.x, target_velocity.x, acceleration * delta)
	_body.velocity.z = move_toward(_body.velocity.z, target_velocity.z, acceleration * delta)
	if _body.is_on_floor():
		if _body.velocity.y < 0.0:
			_body.velocity.y = -0.4
	else:
		_body.velocity.y -= gravity * delta
	_body.move_and_slide()
	_last_position = _body.global_position


func _face_toward(world_position: Vector3, delta: float) -> void:
	if not is_instance_valid(_body):
		return
	var direction := world_position - _body.global_position
	direction.y = 0.0
	if direction.length_squared() <= 0.001:
		return
	var target_yaw := atan2(direction.x, -direction.z)
	_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, minf(1.0, turn_speed * delta))


func _current_patrol_target() -> Vector3:
	if patrol_waypoints.is_empty():
		return _body.global_position
	_patrol_index = posmod(_patrol_index, patrol_waypoints.size())
	return patrol_waypoints[_patrol_index]


func _advance_patrol() -> void:
	if patrol_waypoints.size() > 1:
		_patrol_index = (_patrol_index + 1) % patrol_waypoints.size()


func _ensure_patrol_route() -> void:
	if not patrol_waypoints.is_empty():
		return
	var start := _body.global_position
	var right := _body.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var forward := -_body.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	patrol_waypoints = PackedVector3Array([
		start,
		start + right * 1.8,
		start + right * 1.8 + forward * 1.8,
		start + forward * 1.8,
	])


func _update_stuck_timer(direction: Vector3, delta: float) -> void:
	if direction.length_squared() <= 0.001 or _state not in [State.INVESTIGATE, State.SEARCH]:
		_stuck_time = 0.0
		return
	if _body.global_position.distance_to(_last_position) < 0.025:
		_stuck_time += delta
	else:
		_stuck_time = 0.0


func _flat_distance(a: Vector3, b: Vector3) -> float:
	a.y = 0.0
	b.y = 0.0
	return a.distance_to(b)
