extends TestCase
## Memory Echo: fragment playback is gated by memory sight, deterministic,
## one-shot on completion, and independent of Ledger save events.

const Echo := preload("res://scenes/memory_echo.gd")


func make_echo(id: String = "test_echo"):
	var echo: Area3D = track(Echo.new())
	echo.configure(id, "Test Echo", PackedStringArray(["First fragment", "Second fragment", "Final fragment"]))
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(echo)
	return echo


func test_echo_requires_sight_and_returns_fragments_in_order() -> void:
	var echo := make_echo()
	check_eq(echo.read_fragment(), "", "hidden echo cannot be read")
	echo.set_echo_sight(true)
	check_eq(echo.read_fragment(), "First fragment", "first fragment")
	check_eq(echo.fragment_index, 1, "index advances exactly once")
	check_eq(echo.read_fragment(), "Second fragment", "second fragment")
	check_eq(echo.completed, false, "echo remains open before final fragment")


func test_echo_completes_once_and_counts_other_completed_echoes() -> void:
	var first := make_echo("first_echo")
	var second := make_echo("second_echo")
	first.set_echo_sight(true)
	second.set_echo_sight(true)
	first.read_fragment()
	first.read_fragment()
	var final := first.read_fragment()
	check(first.completed, "last fragment completes echo")
	check_has(final, "ECHO RECOVERED", "completion message")
	check_has(final, "1/3", "first echo count")
	check_eq(first.read_fragment(), "", "completed echo cannot replay")
	second.read_fragment()
	second.read_fragment()
	var second_final := second.read_fragment()
	check_has(second_final, "2/3", "second completed echo counted")

const Player := preload("res://scenes/player.gd")


func test_three_unique_echoes_unlock_echo_step_and_duplicates_do_not_count() -> void:
	var player: CharacterBody3D = track(Player.new()) as CharacterBody3D
	player.call("on_memory_echo_completed", "echo_south_gate")
	player.on_memory_echo_completed("echo_south_gate")
	check_eq(player.get("recovered_echoes").size(), 1, "duplicate echo does not count twice")
	check_eq(player.get("echo_step_unlocked"), false, "one echo is not enough")
	player.call("on_memory_echo_completed", "echo_memory_exchange")
	check_eq(player.echo_step_unlocked, false, "two echoes are not enough")
	player.call("on_memory_echo_completed", "echo_assessor_hall")
	check_eq(player.recovered_echoes.size(), 3, "three distinct memories recovered")
	check_eq(player.echo_step_unlocked, true, "Echo Step unlocked")


func test_main_district_creates_three_memory_traces() -> void:
	var district := Node3D.new()
	district.set_script(load("res://scenes/district.gd"))
	track(district)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(district)
	var echoes := district.get_tree().get_nodes_in_group("memory_echoes")
	check_eq(echoes.size(), 3, "district starts with three discoverable echoes")
	check(district.find_child("echo_south_gate", true, false) != null, "South Gate echo exists")
	check(district.find_child("echo_memory_exchange", true, false) != null, "Memory Exchange echo exists")
	check(district.find_child("echo_assessor_hall", true, false) != null, "Assessor Hall echo exists")
