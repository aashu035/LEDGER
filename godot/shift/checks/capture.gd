extends SceneTree
## Scripted input for a reproducible capture. Run with --fixed-fps 12 and
## --write-movie /tmp/night.png. The demo has no autoplay or capture controls.
var ui

func _initialize():
	call_deferred("run")

func press(k, down := true):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	root.push_input(e)

func choose(action, delay := 1.0):
	await create_timer(delay).timeout
	var index = ui.game.choices.keys().find(action)
	print(Engine.get_process_frames()," ",ui.game.page,"  ->  ",action)
	if index<0 or ui.guard>0:
		push_error("Missed input")
		quit(1)
		return
	press(KEY_1+index)
	press(KEY_1+index,false)

func until(page):
	for i in 240:
		if ui.game.page==page: return
		await process_frame
	push_error("Could not reach "+page)
	quit(1)

func run():
	var service = root.get_node("LedgerService")
	if not service.is_demo() or not OS.get_cmdline_user_args().has("--ledger-test"):
		quit(2)
		return
	change_scene_to_file("res://shift/after_hours.tscn")
	await scene_changed
	ui = current_scene
	ui.game.rng.seed = 119
	await choose("wager",3.25)
	await choose("play",2.4)
	await until("guess")
	await choose(["left","middle","right"][ui.game.deal.answer()],1.35)
	await until("result")
	await choose("balcony",1.8)
	await choose("mirror",2.65)
	await choose("stay",2.7)
	await choose("brief",3)
	await choose("stall",2.8)
	await choose("booth",2.65)
	await choose("private",2.35)
	await choose("reverse",1.4)
	await choose("unload",1.25)
	await choose("collar",1.15)
	await choose("barrier",1.1)
	await choose("fight",2.4)
	await until("injured")
	await choose("fight",2.0)
	await create_timer(0.9).timeout
	var k := KEY_D if ui.game.fight.side<0 else KEY_A
	press(k)
	press(k,false)
	await create_timer(2.3).timeout
	press(KEY_SPACE)
	await create_timer(0.94).timeout
	press(KEY_SPACE,false)
	await until("book")
	await choose("hearing",2.45)
	await choose("strike",2.5)
	await choose("offer",2.6)
	await choose("trace",2.7)
	await choose("train",2.1)
	await choose(ui.game.leak,2.55)
	await choose("publish",3.35)
	await choose("terms",3.0)
	await choose("extract",2.85)
	await until("held")
	await choose("seal",2.4)
	await until("friday")
	await choose("patron",2.85)
	await choose("buy",2.65)
	await choose("end",3.05)
	await create_timer(3.45).timeout
	ui._leave()
