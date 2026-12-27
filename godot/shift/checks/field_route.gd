extends SceneTree
## Fixed inputs for a replay, independent of the live result. No state writes.
## Record or run with --fixed-fps 20 and -- --after-hours --ledger-test.
var frame := 0
var failures := 0

func _initialize():
	run.call_deferred()

func key(code: int, pressed: bool):
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func look(x: float, y: float):
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(x,y)
	e.screen_relative = e.relative
	Input.parse_input_event(e)

func check(condition: bool, label: String):
	print("ok " if condition else "FAILED ",label)
	if not condition: failures += 1

func run():
	if not OS.get_cmdline_user_args().has("--ledger-test") or not OS.get_cmdline_user_args().has("--after-hours"):
		quit(2)
		return
	change_scene_to_file("res://shift/field_trial.tscn")
	await scene_changed
	var variant := "normal"
	for option in ["release","turn","pause","miss","range","appeal","late","clearance","restart"]:
		if OS.get_cmdline_user_args().has("--"+option): variant = option
	print("Route ",variant)
	var left := variant in ["appeal","late","clearance","restart"]
	var toward := KEY_A if left else KEY_D
	var center := KEY_D if left else KEY_A
	var end := 425
	if variant == "appeal": end = 455
	if variant == "late": end = 552
	if variant == "clearance": end = 507
	if variant == "restart": end = 407
	while frame < end:
		await process_frame
		frame += 1
		var s = current_scene
		if s == null:
			check(frame == 174 or (variant == "restart" and frame == 399),"scene available outside retry")
			continue
		# Attempt the same extraction but remove one required input or interrupt it.
		if variant == "range" and frame >= 193:
			if frame == 193: key(KEY_W,false)
			if frame == 235: key(KEY_E,true)
			if frame == 270:
				check(s.fight.wounds == 0 and s.fight.charge == 0.0 and not s.fight.extracted(),"outside ring avoids damage and cannot pull")
				key(KEY_E,false)
				break
			continue
		if variant in ["release","turn","pause"] and frame >= 271:
			if frame == 271:
				check(s.fight.charge > 0.0,"started partial hold")
				if variant == "release": key(KEY_E,false)
				if variant == "turn": look(1020,0)
				if variant == "pause": key(KEY_ESCAPE,true)
			if frame == 273 and variant == "pause":
				check(paused,"pause interrupts hold")
				key(KEY_ESCAPE,false)
			if frame == 276 and variant == "pause": key(KEY_ESCAPE,true)
			if frame == 277 and variant == "pause": key(KEY_ESCAPE,false)
			if frame == 286:
				check(not paused and s.fight.charge == 0.0 and not s.fight.extracted(),"interruption cancels hold")
				key(KEY_E,false)
				break
			continue
		if variant == "miss" and frame == 363: continue
		if variant == "miss" and frame == 387:
			check(not s.opened and not s.ball.visible,"skipped deposit")
			continue
		if variant == "miss" and frame == 424:
			check(s.player.position.z > -7.0 and s.outcome.is_empty(),"locked gate blocks exit")
			break
		# Force a second delivery attempt during transfer. The destination is locked.
		if left and frame == 372: key(KEY_E,true)
		if left and frame == 373: key(KEY_E,false)
		if variant == "restart" and frame >= 397:
			match frame:
				397: key(KEY_ESCAPE,true)
				398: key(KEY_R,true)
				400: key(KEY_R,false)
				405: check(not s.opened and not s.ball.visible and s.fight.ledger.event_count() == 0 and s.gate.position.y == 0.0,"restart discards appeal and motion")
			continue
		if variant == "late" and frame >= 381:
			match frame:
				390: key(KEY_ESCAPE,true)
				391: key(KEY_ESCAPE,false)
				404: check(paused and s.toll_time < 0.6,"pause freezes toll")
				405: key(KEY_ESCAPE,true)
				406: key(KEY_ESCAPE,false)
				423: key(center,true)
				433:
					key(center,false)
				463: key(KEY_W,true)
				480: check(s.gate.position.y < 0.01 and s.player.position.z > -7.0 and s.outcome.is_empty(),"missed opening leaves a physical barrier")
				551: check(s.outcome == "The ward heard the bell","next toll permits escape")
			continue
		if variant == "clearance" and frame >= 401:
			match frame:
				401: key(KEY_W,false)
				460:
					check(absf(s.player.position.z+7.2)<0.60 and s.gate.position.y>1.75,"gate held above a stopped player")
					key(KEY_W,true)
				506: check(s.outcome == "The ward heard the bell","leave the threshold after closure")
			continue
		match frame:
			7: key(KEY_W,true)
			33: key(KEY_W,false)
			173: key(KEY_R,true)
			174: key(KEY_R,false)
			183: key(KEY_W,true)
			194: key(KEY_A,true)
			210: key(KEY_A,false)
			214: key(KEY_W,false)
			220: check(s.prompt.text.begins_with("In cover") and s.player.position.length() < 3.65,"behind a pillar inside the ring")
			246: key(KEY_D,true)
			253:
				key(KEY_D,false)
				key(KEY_W,true)
			262:
				key(KEY_W,false)
			263: key(KEY_E,true)
			280: key(KEY_E,false)
			310: check(s.fight.extracted() and not s.opened,"directive taken, gate still shut")
			311: key(toward,true)
			316:
				key(KEY_W,true)
				key(toward,false)
			349: key(toward,true)
			355: key(toward,false)
			359: key(KEY_W,false)
			363: key(KEY_E,true)
			364: key(KEY_E,false)
			381: key(center,true)
			390:
				key(center,false)
				key(KEY_W,true)
			415: key(KEY_W,false)

			80: check(s.fight.wounds == 1,"first exposed strike wounds")
			161: check(s.outcome == "The vault kept you" and not s.opened,"second exposed strike ends attempt")
			178: check(s.fight.wounds == 0 and not s.fight.extracted(),"retry starts empty")
			245: check(s.fight.wounds == 0 and s.fight.phase == "brace","cover prevents damage")
			273: check(not s.fight.extracted() and s.fight.charge > 0.0,"partial hold cannot take memory")
			362: check(not s.opened and not s.ball.visible,"arrival alone cannot unlock gate")
			387:
				check(s.opened and s.ball.visible,"delivery committed")
				var log_events = s.fight.ledger.events()
				check(log_events.size() == 2 and log_events[1].related_event_id == log_events[0].event_id,"one linked delivery")
				check(s.fight.destination() == ("bell" if left else "vault"),"aim selects destination")
				check(s.fight.ledger.states_snapshot() == s.fight.ledger.rebuild_states(),"rebuilding log preserves the consequences")
			424: check(s.outcome == ("The ward heard the bell" if left else "Escaped with the vault open") and s.fight.wounds == 0,"walk through unharmed")
		# Lift the player's gaze to the swinging bell, then find the gate.
		if variant == "appeal":
			if frame >= 369 and frame < 380: look(0,-17)
			if frame >= 383 and frame < 394: look(0,17)
		if frame >= 214 and frame < 225: look(25,0)
		if frame >= 262 and frame < 267: look(-55,18.8)
		if frame >= 306 and frame < 314: look(0,-11.75)
		if frame%20 == 0: print(frame," ",s.player.position.snapped(Vector3.ONE*0.01)," ",s.prompt.text)
	var last_frame := {"normal":425,"release":286,"turn":286,"pause":286,"miss":424,"range":270}
	check(frame == last_frame.get(variant,end) and current_scene != null and root.get_node("LedgerService").log_path.is_empty(),"completed in memory")
	print("Field route failures ",failures)
	quit(1 if failures else 0)
