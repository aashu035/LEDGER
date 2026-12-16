extends Node3D
## Ambient memory-weather director.
##
## These are transient street events, not Ledger facts. They do not write to the
## append-only save. Finding one grants a one-use Echo Step charge.

const MemoryEcho = preload("res://scenes/memory_echo.gd")

const STORIES: Array[Dictionary] = [
	{
		"title": "The Rain That Never Fell",
		"fragments": PackedStringArray([
			"Rain patters on the pavement. Nobody looks up. The sky is clear.",
			"A child cups both hands beneath the invisible drops. 'It rained the day she came home.'",
			"The street dries. The memory does not."
		])
	},
	{
		"title": "A Street Without Footsteps",
		"fragments": PackedStringArray([
			"Footsteps cross the road from one pavement to the other. No one is there.",
			"A tired voice counts them: 'Seven to the corner. Three to the door. Two more when he changed his mind.'",
			"The last step lands behind you. It sounds relieved."
		])
	},
	{
		"title": "The Borrowed Morning",
		"fragments": PackedStringArray([
			"The smell of bread fills the street. The nearest bakery has been closed for eleven years.",
			"Someone laughs behind a shutter. 'You burned the first loaf. We ate it anyway.'",
			"The smell vanishes. A warm crumb remains in the gutter."
		])
	},
	{
		"title": "The Fourth Shadow",
		"fragments": PackedStringArray([
			"Three people pass beneath the lamp. Four shadows stretch across the wall.",
			"The extra shadow stops. It raises a hand as if asking permission to leave.",
			"It walks away in the wrong direction."
		])
	}
]

var _rng := RandomNumberGenerator.new()
var _next_event_timer: Timer
var _expiry_timer: Timer
var _active_echo: Node3D
var _active_echo_id := ""
var _event_serial := 0
var _rewarded_events: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	_next_event_timer = Timer.new()
	_next_event_timer.name = "NextMemoryWeather"
	_next_event_timer.one_shot = true
	add_child(_next_event_timer)
	_next_event_timer.timeout.connect(start_next_event)

	_expiry_timer = Timer.new()
	_expiry_timer.name = "MemoryWeatherExpiry"
	_expiry_timer.one_shot = true
	add_child(_expiry_timer)
	_expiry_timer.timeout.connect(_expire_active_event)

	_schedule_next_event(55.0)


func _schedule_next_event(delay: float = -1.0) -> void:
	if delay < 0.0:
		delay = _rng.randf_range(75.0, 115.0)
	_next_event_timer.start(delay)


func start_next_event() -> bool:
	if is_instance_valid(_active_echo):
		return false
	var player := get_tree().root.find_child("Player", true, false) as Node3D
	if not is_instance_valid(player):
		_schedule_next_event(12.0)
		return false

	_event_serial += 1
	var story: Dictionary = STORIES[_rng.randi_range(0, STORIES.size() - 1)]
	var story_fragments: PackedStringArray = story["fragments"]
	_active_echo_id = "weather_echo_%03d" % _event_serial
	var echo := MemoryEcho.new()
	echo.name = _active_echo_id
	echo.call(
		"configure",
		_active_echo_id,
		String(story["title"]),
		story_fragments,
		false,
		false
	)
	add_child(echo)
	_active_echo = echo

	var forward := -player.global_transform.basis.z
	var right := player.global_transform.basis.x
	var side_offset := _rng.randf_range(-2.5, 2.5)
	var spawn_position := player.global_position + forward * 11.0 + right * side_offset
	spawn_position.y = 0.12
	echo.global_position = spawn_position
	echo.call("set_echo_sight", player.get("memory_sight_enabled") == true)
	echo.connect("echo_completed", _on_weather_echo_completed)

	var hud := get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("MEMORY WEATHER: " + String(story["title"]) + " — Q TO REVEAL")
	_expiry_timer.start(48.0)
	return true


func _on_weather_echo_completed(echo_id: String) -> void:
	if echo_id != _active_echo_id or _rewarded_events.has(echo_id):
		return
	_rewarded_events[echo_id] = true
	var player := get_tree().root.find_child("Player", true, false)
	if is_instance_valid(player):
		player.call("on_weather_echo_completed", echo_id)
	var hud := get_tree().root.find_child("HUD", true, false) as Control
	if is_instance_valid(hud):
		hud.show_prompt("MEMORY WEATHER HARVESTED — TEMPORAL CHARGE EARNED")
	_expiry_timer.start(3.0)


func _expire_active_event() -> void:
	if is_instance_valid(_active_echo):
		if not _active_echo.get("completed"):
			var hud := get_tree().root.find_child("HUD", true, false) as Control
			if is_instance_valid(hud):
				hud.show_prompt("THE MEMORY WEATHER HAS PASSED")
			_active_echo.queue_free()
	_active_echo = null
	_active_echo_id = ""
	_schedule_next_event()
