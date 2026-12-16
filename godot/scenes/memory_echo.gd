extends Area3D
## A discoverable memory trace. The player must focus with Q before it can be
## approached; E then reconstructs the scene one fragment at a time.
##
## Echoes are environmental testimony, not new Ledger events. They never write
## to the save or create a second source of truth for an NPC.

signal echo_completed(echo_id: String)

const TOTAL_CITY_ECHOES := 3
const COUNTED_ECHO_IDS := PackedStringArray(["echo_south_gate", "echo_memory_exchange", "echo_assessor_hall"])

var echo_id: String = ""
var title: String = ""
var fragments: PackedStringArray = []
var fragment_index: int = 0
var completed: bool = false
var locked: bool = false
var archive_counted: bool = true
var sight_enabled: bool = false
var player_in_range: bool = false

var _hud: Control
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _shape: CollisionShape3D
var _light: OmniLight3D


func configure(p_echo_id: String, p_title: String, p_fragments: PackedStringArray, p_locked: bool = false, p_archive_counted: bool = true) -> void:
	echo_id = p_echo_id
	title = p_title
	fragments = p_fragments.duplicate()
	fragment_index = 0
	completed = false
	locked = p_locked
	archive_counted = p_archive_counted
	collision_layer = 0
	collision_mask = 1
	monitoring = false
	monitorable = false
	add_to_group("memory_echoes")

	_shape = CollisionShape3D.new()
	_shape.name = "Proximity"
	var sphere := SphereShape3D.new()
	sphere.radius = 3.5
	_shape.shape = sphere
	add_child(_shape)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.25
	ring_mesh.outer_radius = 1.42
	_ring = MeshInstance3D.new()
	_ring.name = "ResonanceRing"
	_ring.mesh = ring_mesh
	_ring.position.y = 0.08
	_ring.rotation.x = deg_to_rad(90)
	_ring.material_override = _memory_material(Color(0.92, 0.62, 0.19, 1.0), true)
	_ring.visible = false
	add_child(_ring)

	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.035
	beam_mesh.bottom_radius = 0.11
	beam_mesh.height = 2.6
	beam_mesh.radial_segments = 12
	_beam = MeshInstance3D.new()
	_beam.name = "ResonanceBeam"
	_beam.mesh = beam_mesh
	_beam.position.y = 1.32
	_beam.material_override = _memory_material(Color(0.92, 0.62, 0.19, 0.24), false)
	_beam.visible = false
	add_child(_beam)

	_light = OmniLight3D.new()
	_light.name = "MemoryGlow"
	_light.light_color = Color(1.0, 0.58, 0.20)
	_light.light_energy = 0.0
	_light.omni_range = 5.5
	_light.shadow_enabled = false
	_light.position.y = 1.15
	add_child(_light)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _memory_material(color: Color, opaque: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b, 1.0)
	if not opaque:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func set_echo_sight(enabled: bool) -> void:
	sight_enabled = enabled
	if completed:
		return
	monitoring = enabled and not locked
	_ring.visible = enabled and not locked
	_beam.visible = enabled and not locked
	_light.visible = enabled and not locked
	_light.light_energy = 1.0 if enabled and not locked else 0.0
	if not enabled:
		player_in_range = false
		if is_instance_valid(_hud):
			_hud.hide_prompt()
			_hud.hide_dialogue()


func reveal_secret() -> void:
	if echo_id != "echo_unwritten" or not locked:
		return
	locked = false
	if sight_enabled:
		monitoring = true
		_ring.visible = true
		_beam.visible = true
		_light.visible = true
		_light.light_energy = 1.0


func set_fragments(p_fragments: PackedStringArray) -> void:
	if echo_id != "echo_unwritten" or completed or p_fragments.is_empty():
		return
	fragments = p_fragments.duplicate()
	fragment_index = 0


func _process(delta: float) -> void:
	if not sight_enabled or completed or locked:
		return
	var pulse := 0.78 + 0.22 * sin(float(Time.get_ticks_msec()) * 0.003)
	_ring.rotate_y(delta * 0.65)
	_ring.scale = Vector3.ONE * pulse
	_beam.scale.y = 0.92 + 0.08 * pulse
	_light.light_energy = 0.75 + 0.55 * pulse


func _on_body_entered(body: Node3D) -> void:
	if body.name != "Player" or completed or not sight_enabled:
		return
	player_in_range = true
	_refresh_focus_prompt()


func _on_body_exited(body: Node3D) -> void:
	if body.name != "Player":
		return
	player_in_range = false
	_refresh_focus_prompt()


func _input(event: InputEvent) -> void:
	if completed or locked or not sight_enabled or not player_in_range:
		return
	if event.is_action_pressed("interact") and not (event is InputEventKey and (event as InputEventKey).echo):
		if not _is_nearest_active_echo():
			return
		var fragment := read_fragment()
		if fragment.is_empty():
			return
		get_viewport().set_input_as_handled()
		if is_instance_valid(_hud):
			_hud.show_dialogue(fragment)
			if completed:
				_refresh_focus_prompt()
				var player := get_tree().root.find_child("Player", true, false)
				if player != null and (player.get("echo_step_unlocked") == true or int(player.get("weather_dash_charges")) > 0):
					var active := _nearest_active_echo(player as Node3D) if player is Node3D else null
					if active == null:
						if int(player.get("weather_dash_charges")) > 0:
							_hud.show_prompt("TEMPORAL CHARGE READY — Press F")
						else:
							_hud.show_prompt("ECHO STEP UNLOCKED — Press F")
			else:
				_hud.show_prompt("E — Continue echo (%d/%d)" % [fragment_index, fragments.size()])


## Public and deterministic so the fragment sequence can be tested without a
## running scene or an actual keyboard event.
func read_fragment() -> String:
	if locked or not sight_enabled or completed or fragments.is_empty() or fragment_index >= fragments.size():
		return ""
	var fragment := fragments[fragment_index]
	fragment_index += 1
	if fragment_index >= fragments.size():
		completed = true
		echo_completed.emit(echo_id)
		if archive_counted and is_inside_tree():
			get_tree().call_group("player", "on_memory_echo_completed", echo_id)
		monitoring = false
		_ring.visible = false
		_beam.visible = false
		_light.visible = false
		_refresh_focus_prompt()
		if echo_id == "echo_unwritten":
			fragment += "\n\n[UNWRITTEN RECORD RECOVERED]"
		else:
			fragment += "\n\n[ECHO RECOVERED — %d/%d]" % [_completed_echo_count(), TOTAL_CITY_ECHOES]
			if _completed_echo_count() >= TOTAL_CITY_ECHOES:
				fragment += "\n\nARCHIVE SYNCHRONIZED: The city is not forgetting. Someone is editing what it remembers."
	return fragment


func _nearest_active_echo(player: Node3D) -> Node:
	var nearest: Node = null
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group("memory_echoes"):
		if candidate.get("player_in_range") != true:
			continue
		if candidate.get("sight_enabled") != true or candidate.get("completed") == true or candidate.get("locked") == true:
			continue
		var candidate_3d := candidate as Node3D
		if candidate_3d == null:
			continue
		var distance := player.global_position.distance_squared_to(candidate_3d.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


func _is_nearest_active_echo() -> bool:
	var player := get_tree().root.find_child("Player", true, false) as Node3D
	return is_instance_valid(player) and _nearest_active_echo(player) == self


func _refresh_focus_prompt() -> void:
	var player := get_tree().root.find_child("Player", true, false) as Node3D
	if not is_instance_valid(player):
		return
	var focused := _nearest_active_echo(player)
	_hud = get_tree().root.find_child("HUD", true, false) as Control
	if not is_instance_valid(_hud):
		return
	if focused == null:
		_hud.hide_prompt()
		return
	focused.call("_show_focus_prompt")


func _show_focus_prompt() -> void:
	_hud = get_tree().root.find_child("HUD", true, false) as Control
	if not is_instance_valid(_hud):
		return
	if fragment_index == 0:
		_hud.show_prompt("E — Read memory echo: " + title)
	else:
		_hud.show_prompt("E — Continue echo (%d/%d)" % [fragment_index, fragments.size()])


func _completed_echo_count() -> int:
	var completed_ids: Dictionary = {}
	if not is_inside_tree():
		if completed and archive_counted and COUNTED_ECHO_IDS.has(echo_id):
			return 1
		return 0
	for echo in get_tree().get_nodes_in_group("memory_echoes"):
		var id := String(echo.get("echo_id"))
		if echo.get("completed") == true and echo.get("archive_counted") == true and COUNTED_ECHO_IDS.has(id):
			completed_ids[id] = true
	return completed_ids.size()
