extends SceneTree
## External review probe, run against a trusted After Hours checkout.
## Compare identical input at the consent screen with and without a pause.
## Never rewrite the game's guard, timer, page or ledger. Never open a disk save.
var game_ui
var service
var failures := 0
var observations := 0

func _initialize():
	run.call_deferred()

func press(k: int):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = k
		event.pressed = down
		root.push_input(event)

func trial(label: String, interrupt: bool, seconds: float, choice: int, expected: String):
	if game_ui != null:
		game_ui.queue_free()
		await process_frame
	service.start_demo()
	game_ui = load("res://shift/after_hours.tscn").instantiate()
	root.add_child(game_ui)
	# Take the business route, leave the fine and read Dahl his terms.
	for step in [["club",KEY_3],["brief",KEY_1],["stall",KEY_2],["dahl",KEY_1],["offer",KEY_2]]:
		await create_timer(0.70).timeout
		if game_ui.game.page != step[0]:
			print("BLOCKED route changed at ", step[0])
			return
		press(step[1])
	if game_ui.game.page != "terms":
		print("BLOCKED could not reach terms")
		return
	if interrupt:
		press(KEY_ESCAPE)
		await create_timer(0.4).timeout
		if not paused: return
		press(KEY_ESCAPE)
		if paused: return
	await create_timer(seconds).timeout
	press(choice)
	var state = service.npc_state("npc.dahl_merchant")
	var want := "cold_efficient" if expected == "extract" else "personal"
	var ok: bool = game_ui.game.page == expected and state.dialogue_state == want
	print(label, "   ", game_ui.game.page, " / ", state.dialogue_state, "   expected ", expected, " / ", want)
	observations += 1
	if not ok: failures += 1

func run():
	service = root.get_node_or_null("LedgerService")
	var args := OS.get_cmdline_user_args()
	if not (args.has("--ledger-test") and args.has("--after-hours") and service and service.has_method("is_demo") and service.is_demo() and service.log_path.is_empty() and ResourceLoader.exists("res://shift/after_hours.tscn")):
		print("BLOCKED requires the temporary After Hours build and both flags")
		quit(2)
		return
	await trial("early, no pause",false,0.30,KEY_2,"terms")
	await trial("early, pause then resume",true,0.30,KEY_2,"terms")
	await trial("deliberate, pause then decline",true,0.70,KEY_1,"friday")
	await trial("deliberate, pause then accept",true,0.70,KEY_2,"extract")
	if observations != 4 or not service.log_path.is_empty():
		quit(2)
		return
	print("Independent input check / ",observations," routes / ",failures," mismatches")
	quit(1 if failures else 0)
