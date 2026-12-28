extends "res://shift/checks/field_route.gd"
## Input-only challenge. Two blocks bait a targeted cast. Nothing here moves
## the player directly, forces a phase or chooses a random seed.

func run():
	if not OS.get_cmdline_user_args().has("--ledger-test") or not OS.get_cmdline_user_args().has("--after-hours"):
		quit(2)
		return
	change_scene_to_file("res://shift/field_trial.tscn")
	await scene_changed
	var s = current_scene
	var args := OS.get_cmdline_user_args()
	var mode := "bait"
	for alt in ["stay","swap","reset","break","outside","early","return"]:
		if args.has("--"+alt): mode = alt
	print("Echo route ",mode)
	# Fixed inputs below exercise real cover. Check the exact radial edge
	# separately so a one-frame error doesn't depend on locomotion rounding.
	var trial := preload("res://shift/cast_memory.gd").new()
	for i in 40: trial.track(Vector3(i,0,0))
	trial.block(1,Vector3.ZERO)
	trial.block(1,Vector3.ZERO)
	trial.on_windup()
	check(trial.path.size() == trial.LIMIT and trial.replay(0) == Vector3(17,0,0) and trial.replay(1) == Vector3.ZERO,"bounded trace preserves the latest endpoint")
	check(trial.threatens(Vector3(1.319,0,0)) and not trial.threatens(Vector3(1.321,0,0)),"damage ends at the projected rim")
	trial.clear()
	check(not trial.threatens(Vector3.ZERO) and trial.path.is_empty(),"spent mark is harmless")
	var mark := Vector3.ZERO
	var first := -1
	var frozen := 0.0
	var limit: int = {"stay":285,"swap":225,"reset":248,"break":285,"outside":225,"early":226,"return":285}.get(mode,466)
	while frame < limit:
		await process_frame
		frame += 1
		if mode == "reset" and frame >= 228:
			if frame == 228: key(KEY_ESCAPE,true)
			if frame == 229: key(KEY_R,true)
			if frame == 231: key(KEY_R,false)
			if frame == 247:
				var fresh = current_scene
				check(fresh != null and fresh.memory.path.is_empty() and not fresh.memory.active and not fresh.echo_seal.visible and fresh.fight.wounds == 0,"retry forgets recorded positions and mark")
			continue
		if mode == "break" and frame >= 219:
			if frame == 225:
				frozen = s.fight.t
				key(KEY_ESCAPE,true)
			if frame == 226: key(KEY_ESCAPE,false)
			if frame == 238:
				check(paused and is_equal_approx(s.fight.t,frozen) and s.memory.target() == mark,"pause holds targeting and timeline")
				key(KEY_ESCAPE,true)
			if frame == 239: key(KEY_ESCAPE,false)
			if frame == 284: check(s.fight.wounds == 1 and not s.memory.active,"resumed cast lands once")
			continue
		if mode == "early" and frame >= 174:
			if frame == 174: look(-256,-60)
			if frame == 175: key(KEY_D,true)
			if frame == 186: key(KEY_D,false)
			if frame == 191: key(KEY_W,true)
			if frame == 197: key(KEY_W,false)
			if frame == 198: key(KEY_E,true)
			if frame == 214: key(KEY_E,false)
			if frame == 225: check(s.fight.extracted() and not s.memory.pending and not s.echo_seal.visible,"extraction during warning cancels learned strike")
			continue
		if mode == "outside" and frame >= 94:
			if frame == 94: key(KEY_S,true)
			if frame == 107: key(KEY_S,false)
			if frame == 220: check(s.fight.wounds == 0 and s.memory.last_pillar == -1 and not s.memory.active,"leaving the arena breaks the pattern")
			continue
		if mode == "swap" and frame >= 94:
			if frame == 105: key(KEY_D,false)
			if frame == 220: check(s.fight.wounds == 0 and s.memory.last_pillar >= 0 and first != s.memory.last_pillar and not s.memory.active,"another pillar breaks the pattern")
			continue
		if mode in ["stay","return"] and frame >= 219:
			if mode == "return":
				if frame == 220: key(KEY_D,true)
				if frame == 231: key(KEY_D,false)
				if frame == 240: check(not s.memory.threatens(s._flat()),"left marked area")
				if frame == 242: key(KEY_A,true)
				if frame == 253: key(KEY_A,false)
			if frame == 280: check(s.fight.wounds == 1 and not s.echo_seal.visible and not s.memory.active,"marked ground bypasses cover only on impact")
			continue
		match frame:
			7: key(KEY_W,true)
			18: key(KEY_A,true)
			34: key(KEY_A,false)
			36: key(KEY_W,false)
			75:
				first = s.memory.last_pillar
				check(first >= 0 and not s.memory.pending and s.fight.wounds == 0,"one block does not trigger a counter")
			81: key(KEY_D,true)
			94: key(KEY_D,false)
			124: key(KEY_A,true)
			137: key(KEY_A,false)
			172:
				mark = s._flat()
				check(s.memory.pending and s.memory.last_pillar == first and not s.echo_seal.visible and s.fight.wounds == 0,"second block is safe and warns before next attack")
			218:
				check(s.memory.active and s.echo_seal.visible and s.memory.target().is_equal_approx(mark),"cast locks to the second hiding place")
			219: key(KEY_D,true)
			230: key(KEY_D,false)
			268: key(KEY_W,true)
			274: key(KEY_W,false)
			277: key(KEY_E,true)
			295: key(KEY_E,false)
			325: key(KEY_A,true)
			330:
				key(KEY_W,true)
				key(KEY_A,false)
			363: key(KEY_A,true)
			369: key(KEY_A,false)
			368: key(KEY_W,false)
			376: key(KEY_E,true)
			377: key(KEY_E,false)
			394: key(KEY_D,true)
			405:
				key(KEY_D,false)
				key(KEY_W,true)
			430: key(KEY_W,false)
		if frame>=41 and frame<56: look(17,6)
		if frame>=66 and frame<81: look(-17,-6)
		if frame>=141 and frame<157: look(16,8)
		if frame>=178 and frame<194: look(-16,-8)
		if frame>=230 and frame<243: look(-54,20)
		if frame>=252 and frame<267: look(46.8,-13)
		if frame>=320 and frame<328: look(0,-11.75)
		if frame>=380 and frame<392: look(0,-16)
		if frame>=397 and frame<410: look(0,14.77)
		match frame:
			250:
				check(s.memory.target() == mark and not s.memory.threatens(s._flat()),"mark stays behind when player moves")
				check(s._exposed() and s.echo_seal.steps.visible_instance_count > 0,"path replays while player stands in the open")
			272: check(s.fight.phase == "brace" and s.fight.wounds == 0 and not s.memory.active,"bait leaves an opening")
			305: check(s.fight.extracted() and not s.echo_seal.visible,"take directive after misdirection")
			440: check(s.outcome == "The ward heard the bell" and s.fight.wounds == 0 and s.fight.ledger.event_count() == 2,"bell and escape after counter")
	check(frame == limit and root.get_node("LedgerService").log_path.is_empty(),"completed in memory")
	if DisplayServer.get_name() != "headless":
		current_scene.clang.stop()
		current_scene.foley.stop()
		await create_timer(0.2,true,false,true).timeout
	print("Echo failures ",failures)
	quit(1 if failures else 0)
