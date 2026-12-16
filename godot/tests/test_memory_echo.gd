extends TestCase
## Memory Echo: fragment playback is gated by memory sight, deterministic,
## one-shot on completion, and independent of Ledger save events.

const Echo := preload("res://scenes/memory_echo.gd")
const Player := preload("res://scenes/player.gd")
const MemoryWeather := preload("res://scenes/memory_weather.gd")


func make_echo(id: String = "test_echo") -> Node:
	var echo: Node = Echo.new()
	track(echo)
	echo.call("configure", id, "Test Echo", PackedStringArray(["First fragment", "Second fragment", "Final fragment"]))
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(echo)
	return echo


func test_echo_requires_sight_and_returns_fragments_in_order() -> void:
	var echo := make_echo()
	check_eq(echo.call("read_fragment"), "", "hidden echo cannot be read")
	echo.call("set_echo_sight", true)
	check_eq(echo.call("read_fragment"), "First fragment", "first fragment")
	check_eq(echo.get("fragment_index"), 1, "index advances exactly once")
	check_eq(echo.call("read_fragment"), "Second fragment", "second fragment")
	check_eq(echo.get("completed"), false, "echo remains open before final fragment")


func test_echo_completes_once_and_counts_other_completed_echoes() -> void:
	var first := make_echo("echo_south_gate")
	var second := make_echo("echo_memory_exchange")
	first.call("set_echo_sight", true)
	second.call("set_echo_sight", true)
	first.call("read_fragment")
	first.call("read_fragment")
	var final: String = first.call("read_fragment")
	check_eq(first.get("completed"), true, "last fragment completes echo")
	check_has(final, "ECHO RECOVERED", "completion message")
	check_has(final, "1/3", "first echo count")
	check_eq(first.call("read_fragment"), "", "completed echo cannot replay")
	second.call("read_fragment")
	second.call("read_fragment")
	var second_final: String = second.call("read_fragment")
	check_has(second_final, "2/3", "second completed echo counted")


func test_three_unique_echoes_unlock_echo_step_and_duplicates_do_not_count() -> void:
	var player: Node = Player.new()
	track(player)
	player.call("on_memory_echo_completed", "echo_south_gate")
	player.call("on_memory_echo_completed", "echo_south_gate")
	check_eq(player.get("recovered_echoes").size(), 1, "duplicate echo does not count twice")
	check_eq(player.get("echo_step_unlocked"), false, "one echo is not enough")
	player.call("on_memory_echo_completed", "echo_memory_exchange")
	check_eq(player.get("echo_step_unlocked"), false, "two echoes are not enough")
	player.call("on_memory_echo_completed", "echo_assessor_hall")
	check_eq(player.get("recovered_echoes").size(), 3, "three distinct memories recovered")
	check_eq(player.get("echo_step_unlocked"), true, "Echo Step unlocked")


func test_main_district_creates_three_memory_traces() -> void:
	var district := Node3D.new()
	district.set_script(load("res://scenes/district.gd"))
	track(district)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(district)
	var echoes := tree.get_nodes_in_group("memory_echoes")
	check_eq(echoes.size(), 4, "district has three ordinary traces and one hidden trace")
	check(district.find_child("echo_south_gate", true, false) != null, "South Gate echo exists")
	check(district.find_child("echo_memory_exchange", true, false) != null, "Memory Exchange echo exists")
	check(district.find_child("echo_assessor_hall", true, false) != null, "Assessor Hall echo exists")
	var secret := district.find_child("echo_unwritten", true, false)
	check(secret != null, "Unwritten trace exists")
	check_eq(secret.get("locked"), true, "Unwritten trace starts hidden")
	check_eq(secret.get("archive_counted"), false, "secret trace does not change the three-echo reward count")



func test_unwritten_echo_reveals_after_unlock_but_never_inflates_archive_count() -> void:
	var secret: Node = Echo.new()
	track(secret)
	secret.call("configure", "echo_unwritten", "The Unwritten", PackedStringArray(["One", "Two", "Three"]), true, false)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(secret)
	secret.call("set_echo_sight", true)
	check_eq(secret.get("monitoring"), false, "locked echo cannot be approached")
	secret.call("reveal_secret")
	check_eq(secret.get("locked"), false, "archive completion reveals the secret")
	check_eq(secret.get("monitoring"), true, "revealed trace responds to Memory Sight")
	secret.call("read_fragment")
	secret.call("read_fragment")
	var final: String = secret.call("read_fragment")
	check_has(final, "UNWRITTEN RECORD RECOVERED", "secret completion message")
	check_eq(secret.call("_completed_echo_count"), 0, "secret echo is outside the three-record archive count")

class RewardSpy:
	extends Node
	var completed_ids: Array[String] = []

	func on_memory_echo_completed(echo_id: String) -> void:
		completed_ids.append(echo_id)


func test_unwritten_record_does_not_award_a_fourth_archive_imprint() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var spy := RewardSpy.new()
	spy.name = "Player"
	spy.add_to_group("player")
	track(spy)
	tree.root.add_child(spy)
	var secret: Node = Echo.new()
	track(secret)
	secret.call("configure", "echo_unwritten", "The Unwritten", PackedStringArray(["One", "Two", "Three"]), false, false)
	tree.root.add_child(secret)
	secret.call("set_echo_sight", true)
	secret.call("read_fragment")
	secret.call("read_fragment")
	secret.call("read_fragment")
	check_eq(spy.completed_ids.size(), 0, "secret echo never reaches the three-memory reward callback")
	check_eq(secret.call("_completed_echo_count"), 0, "secret remains outside the archive count")
	tree.root.remove_child(spy)
	tree.root.remove_child(secret)


func test_unwritten_record_changes_with_the_first_discovery() -> void:
	var gate_order: Array[String] = ["echo_south_gate", "echo_assessor_hall", "echo_memory_exchange"]
	var exchange_order: Array[String] = ["echo_memory_exchange", "echo_south_gate", "echo_assessor_hall"]
	var hall_order: Array[String] = ["echo_assessor_hall", "echo_memory_exchange", "echo_south_gate"]
	var gate_lines := Player.unwritten_fragments_for_order(gate_order)
	var exchange_lines := Player.unwritten_fragments_for_order(exchange_order)
	var hall_lines := Player.unwritten_fragments_for_order(hall_order)
	check_has("\\n".join(gate_lines), "first gate did not keep people out", "gate-first revelation")
	check_has("\\n".join(exchange_lines), "first auction had no buyers", "exchange-first revelation")
	check_has("\\n".join(hall_lines), "seal is stamped from the inside", "Hall-first revelation")
	check(gate_lines != exchange_lines, "gate and exchange orders produce different testimony")
	check(exchange_lines != hall_lines, "exchange and Hall orders produce different testimony")


func test_unwritten_record_has_a_safe_fallback_for_an_empty_order() -> void:
	var empty_order: Array[String] = []
	var lines := Player.unwritten_fragments_for_order(empty_order)
	check_eq(lines.size(), 3, "fallback still returns a complete three-fragment record")
	check_has("\\n".join(lines), "not meant to find me", "fallback text is valid")


func test_locked_echo_rejects_direct_reads_even_after_memory_sight() -> void:
	var secret: Node = Echo.new()
	track(secret)
	secret.call("configure", "echo_unwritten", "The Unwritten", PackedStringArray(["One", "Two", "Three"]), true, false)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(secret)
	secret.call("set_echo_sight", true)
	check_eq(secret.call("read_fragment"), "", "locked trace cannot be read through the public API")
	check_eq(secret.get("fragment_index"), 0, "locked attempt does not consume a fragment")
	check_eq(secret.get("completed"), false, "locked attempt cannot complete the trace")


func test_overlapping_echoes_route_focus_to_the_nearest_valid_trace() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var player := Node3D.new()
	player.name = "Player"
	track(player)
	tree.root.add_child(player)
	var far_echo := make_echo("far_echo")
	var near_echo := make_echo("near_echo")
	far_echo.position = Vector3(2.0, 0.0, 0.0)
	near_echo.position = Vector3(1.0, 0.0, 0.0)
	far_echo.call("set_echo_sight", true)
	near_echo.call("set_echo_sight", true)
	far_echo.set("player_in_range", true)
	near_echo.set("player_in_range", true)
	check_eq(far_echo.call("_is_nearest_active_echo"), false, "far trace does not steal interaction")
	check_eq(near_echo.call("_is_nearest_active_echo"), true, "nearest trace owns interaction")
	near_echo.set("completed", true)
	check_eq(far_echo.call("_is_nearest_active_echo"), true, "completed nearest trace releases focus")
	near_echo.set("completed", false)
	near_echo.set("locked", true)
	check_eq(far_echo.call("_is_nearest_active_echo"), true, "locked nearest trace releases focus")


func test_fragment_playback_is_independent_when_two_echoes_are_interleaved() -> void:
	var first := make_echo("first_interleaved")
	var second := make_echo("second_interleaved")
	first.call("set_echo_sight", true)
	second.call("set_echo_sight", true)
	check_eq(first.call("read_fragment"), "First fragment", "first trace starts")
	check_eq(second.call("read_fragment"), "First fragment", "second trace starts independently")
	check_eq(first.call("read_fragment"), "Second fragment", "first trace resumes at fragment two")
	check_eq(second.call("read_fragment"), "Second fragment", "second trace resumes at fragment two")
	check_has(first.call("read_fragment"), "ECHO RECOVERED", "first trace completes independently")
	check_has(second.call("read_fragment"), "ECHO RECOVERED", "second trace completes independently")


func test_duplicate_echo_instances_do_not_inflate_unique_archive_count() -> void:
	var first: Node = Echo.new()
	var second: Node = Echo.new()
	track(first)
	track(second)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(first)
	tree.root.add_child(second)
	first.call("configure", "echo_south_gate", "First copy", PackedStringArray(["One"]), false, true)
	second.call("configure", "echo_south_gate", "Duplicate copy", PackedStringArray(["One"]), false, true)
	first.call("set_echo_sight", true)
	second.call("set_echo_sight", true)
	first.call("read_fragment")
	second.call("read_fragment")
	check_eq(first.call("_completed_echo_count"), 1, "two copies of one id count once")
	check_eq(second.call("_completed_echo_count"), 1, "duplicate cannot change archive total")


func test_reward_unlock_is_independent_of_collection_order_and_rejects_forged_ids() -> void:
	var forged: Node = Player.new()
	track(forged)
	for fake_id in ["", "fake_echo", "echo_unwritten", "../echo_south_gate", "ECHO_SOUTH_GATE"]:
		forged.call("on_memory_echo_completed", fake_id)
	check_eq(forged.get("recovered_echoes").size(), 0, "unknown and malformed ids award nothing")
	check_eq(forged.get("echo_step_unlocked"), false, "forged ids cannot unlock Echo Step")

	var orders := [
		["echo_south_gate", "echo_memory_exchange", "echo_assessor_hall"],
		["echo_south_gate", "echo_assessor_hall", "echo_memory_exchange"],
		["echo_memory_exchange", "echo_south_gate", "echo_assessor_hall"],
		["echo_memory_exchange", "echo_assessor_hall", "echo_south_gate"],
		["echo_assessor_hall", "echo_south_gate", "echo_memory_exchange"],
		["echo_assessor_hall", "echo_memory_exchange", "echo_south_gate"]
	]
	for order in orders:
		var player: Node = Player.new()
		track(player)
		for echo_id in order:
			player.call("on_memory_echo_completed", echo_id)
		check_eq(player.get("recovered_echoes").size(), 3, "three unique imprints recorded in any order")
		check_eq(player.get("echo_step_unlocked"), true, "all six collection orders unlock Echo Step")



func test_third_imprint_reveals_the_personalized_secret_in_the_live_scene() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var original_mouse_mode := Input.mouse_mode
	var orders := [
		["echo_south_gate", "echo_memory_exchange", "echo_assessor_hall"],
		["echo_memory_exchange", "echo_assessor_hall", "echo_south_gate"],
		["echo_assessor_hall", "echo_south_gate", "echo_memory_exchange"]
	]
	for raw_order in orders:
		var order: Array[String] = []
		for raw_id in raw_order:
			order.append(String(raw_id))
		var player: Node = Player.new()
		player.name = "Player"
		var camera := Camera3D.new()
		camera.name = "Camera3D"
		player.add_child(camera)
		track(player)
		tree.root.add_child(player)
		var secret: Node = Echo.new()
		secret.name = "echo_unwritten"
		secret.call("configure", "echo_unwritten", "The Unwritten", PackedStringArray(["Old one", "Old two", "Old three"]), true, false)
		track(secret)
		tree.root.add_child(secret)
		secret.call("set_echo_sight", true)
		for echo_id in order:
			player.call("on_memory_echo_completed", echo_id)
		check_eq(player.get("echo_step_unlocked"), true, "third canonical imprint unlocks Echo Step")
		check_eq(secret.get("locked"), false, "third canonical imprint reveals the secret in the live tree")
		check_eq(secret.get("monitoring"), true, "revealed secret becomes interactable while Memory Sight is active")
		check_eq(secret.get("fragments"), Player.unwritten_fragments_for_order(order), "live secret receives the first-discovery variant")
		player.free()
		secret.free()
	Input.mouse_mode = original_mouse_mode



func test_memory_weather_has_distinct_stories_and_grants_capped_dash_charges() -> void:
	check_eq(MemoryWeather.STORIES.size(), 4, "four distinct memory weather events are authored")
	var player: Node = Player.new()
	track(player)
	player.call("on_weather_echo_completed", "weather_echo_001")
	check_eq(player.get("weather_dash_charges"), 1, "first weather recovery grants one charge")
	player.call("on_weather_echo_completed", "weather_echo_001")
	check_eq(player.get("weather_dash_charges"), 1, "duplicate recovery cannot duplicate a charge")
	player.call("on_weather_echo_completed", "weather_echo_002")
	check_eq(player.get("weather_dash_charges"), 2, "second distinct event grants a second charge")
	player.call("on_weather_echo_completed", "weather_echo_003")
	check_eq(player.get("weather_dash_charges"), 2, "charges are capped at two")
	check_eq(player.get("recovered_echoes").size(), 0, "weather charges do not count as archive imprints")
