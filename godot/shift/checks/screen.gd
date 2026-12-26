extends SceneTree
## UI audit, including input through the root viewport. Requires the demo flags.
var ui
var errors := 0
var pages := {}

func _initialize():
	call_deferred("run")

func verify(ok, why):
	if not ok:
		print("FAIL ",ui.game.page," ",why)
		errors += 1

func key(k, pressed := true, echo := false):
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = pressed
	event.echo = echo
	root.push_input(event)

func tap(i):
	var at: Vector2 = ui.buttons[i].get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func measure():
	await process_frame
	await process_frame
	var first_y := 644.0
	if not ui.game.choices.is_empty(): first_y = ui.buttons[0].position.y
	var bottom: float = ui.text.position.y+ui.text.get_minimum_size().y
	verify(bottom <= first_y-6,"text runs to %d, first action %d"%[bottom,first_y])
	for b in ui.buttons:
		if b.visible: verify(b.size.x<=478,"wide choice "+b.text)
	pages[ui.game.page] = true

func route(path: String):
	ui._restart()
	await measure()
	for action in path.split(" ",false):
		var n = ui.game.choices.keys().find(action)
		if n<0:
			verify(false,"missing "+action)
			return
		ui.guard = 0
		key(KEY_1+n)
		key(KEY_1+n,false)
		await measure()
		if ui.game.page in ["extract","deposit","shuffle","reveal"]:
			var wait := 0
			while ui.game.choices.is_empty() and wait < 1400:
				await process_frame
				wait += 1
			verify(not ui.game.choices.is_empty(),"animation did not end")
			await measure()

func run():
	var service = root.get_node("LedgerService")
	if not service.is_demo() or not OS.get_cmdline_user_args().has("--ledger-test"):
		quit(2)
		return
	change_scene_to_file("res://shift/after_hours.tscn")
	await scene_changed
	ui = current_scene
	ui.guard = 0
	tap(1)
	verify(ui.game.page=="balcony","mouse did not reach invitation")
	tap(0)
	verify(ui.game.page=="balcony","second tap accepted")
	ui.guard = 0
	key(KEY_1,true,true)
	verify(ui.game.page=="balcony","key echo accepted")
	await route("balcony mirror stay brief stall booth private reverse unload collar")
	key(KEY_ESCAPE)
	var t: float = ui.game.test.remaining
	for i in 20: await process_frame
	verify(t==ui.game.test.remaining,"watch kept running on pause")
	key(KEY_ESCAPE)
	verify(not paused,"resume failed")
	await route("wager walk balcony friends brief stall booth audit reverse hearing summon named strike offer terms extract seal patron buy end")
	await route("balcony mirror kiss brief stall booth private barrier hearing unpaid offer trace train notes bid")
	ui.guard = 0
	ui.choose(ui.game.choices.keys().find(ui.game.leak))
	await measure()
	ui.guard = 0
	ui.choose(0)
	await measure()
	await route("brief stall booth private barrier fight")
	key(KEY_D if ui.game.fight.side<0 else KEY_A)
	await create_timer(2.94).timeout
	key(KEY_SPACE)
	await create_timer(0.3).timeout
	key(KEY_SPACE,false)
	await process_frame
	verify(ui.game.fight.charge==0,"release failed")
	key(KEY_SPACE)
	await create_timer(1.0).timeout
	key(KEY_SPACE,false)
	verify(ui.game.fight.extracted(),"held Space failed")
	await create_timer(2.3).timeout
	verify(ui.game.page=="book","book did not open")
	await measure()
	await route("brief stall booth private")
	ui.game.test.remaining = 0.03
	await process_frame
	await process_frame
	tap(0)
	verify(ui.game.page=="caught","a late tap entered the passage")
	await measure()
	await route("wager")
	ui.guard = 0
	key(KEY_1)
	await create_timer(2.9).timeout
	key(KEY_ESCAPE)
	var locations = ui.stage.cups.map(func(cup):return cup.position)
	await create_timer(0.72).timeout
	verify(locations==ui.stage.cups.map(func(cup):return cup.position),"swap moved on pause")
	key(KEY_2)
	await create_timer(0.36).timeout
	verify(ui.stage.cups.is_empty() and ui.game.page=="club","restart leaked suspended wager")
	await route("wager play")
	var expected: int = ui.game.deal.answer()
	verify(is_equal_approx(ui.stage.cups[expected].position.x,ui.stage._slot(expected).x),"visual slot wrong")
	for i in 3:
		var p = ui.stage.lens.unproject_position(ui.stage.cups[i].global_position+Vector3.UP*0.14)
		verify(ui.stage.cup_at(p)==i,"cup cannot be clicked")
	ui.guard = 0
	var cup = ui.stage.cups[expected]
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = ui.stage.lens.unproject_position(cup.global_position + Vector3.UP*0.14)
		click.pressed = down
		root.push_input(click,true)
	verify(ui.game.page=="reveal" and ui.game.bonus==12,"cup pointer hit mismatch")
	await create_timer(1.4).timeout
	await measure()
	key(KEY_ESCAPE)
	key(KEY_2)
	verify(ui.game.page=="club" and not paused and service.npc_state(ui.game.DAHL).dialogue_state=="personal","restart failed")
	print("Screen: %d distinct pages measured, %d failures" % [pages.size(),errors])
	ui.queue_free()
	await create_timer(0.3).timeout
	quit(0 if errors==0 else 1)
