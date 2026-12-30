extends "res://shift/checks/field_route.gd"

## Scripted mouse tracking follows the visible bird lanes. Only input events
## change gameplay. Use both isolation flags and --fixed-fps 20.
func fire(down: bool):
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	Input.parse_input_event(e)

func track(s, index: int):
	var yaw := 0.0
	var pitch := -0.088
	if index >= 0:
		var offset: Vector3 = s.flock.birds[index].position-s.lens.global_position
		yaw = atan2(offset.x,-offset.z)
		pitch = atan2(offset.y,Vector2(offset.x,offset.z).length())
	look(clampf(yaw+s.player.rotation.y,-0.14,0.14)/0.0024,clampf(s.lens.rotation.x-pitch,-0.10,0.10)/0.0024)

func run():
	var args := OS.get_cmdline_user_args()
	if not args.has("--ledger-test") or not args.has("--after-hours"):
		quit(2)
		return
	change_scene_to_file("res://shift/reckoning.tscn")
	await scene_changed
	var left := args.has("--bell")
	var out := KEY_A if left else KEY_D
	var back := KEY_D if left else KEY_A
	var s = current_scene
	var blind := args.has("--blind")
	var camp := args.has("--camp")
	var miss := args.has("--miss")
	var freeze := args.has("--freeze")
	var frozen := 0.0
	while frame < 307:
		await process_frame
		frame += 1
		if left and frame == 130: key(KEY_W,false)
		if args.has("--pillar"):
			match frame:
				7: key(KEY_W,true)
				18: key(KEY_A,true)
				34: key(KEY_A,false)
				36: key(KEY_W,false)
				55: check(s.memory.last_pillar >= 0,"pillar blocked first wave")
				180:
					check(s.fight.wounds >= 3 and not s.outcome.is_empty(),"staying in cover loses")
					break
			continue
		if args.has("--switch"):
			match frame:
				8: fire(true)
				25: key(KEY_ESCAPE,true)
				26: key(KEY_ESCAPE,false)
				27: key(KEY_F2,true)
				28: key(KEY_F2,false)
				32: check(current_scene.scene_file_path.ends_with("field_trial.tscn") and not paused,"practice opens")
				33: fire(false)
				34: key(KEY_ESCAPE,true)
				35: key(KEY_ESCAPE,false)
				36: key(KEY_F2,true)
				37: key(KEY_F2,false)
				45:
					check(current_scene.scene_file_path.ends_with("reckoning.tscn") and not current_scene.engaged and current_scene.volley == 5,"fresh encounter after switch")
					break
			continue
		if camp:
			if frame == 7: key(KEY_W,true)
			if frame == 36: key(KEY_W,false)
			if frame == 39: key(KEY_E,true)
			if frame == 180:
				check(s.fight.wounds >= 3 and not s.outcome.is_empty() and not s.fight.extracted(),"holding extract under fire loses")
				break
			continue
		if freeze and frame >= 54:
			if frame == 54:
				frozen = s.flock.age
				key(KEY_ESCAPE,true)
			if frame == 55: key(KEY_ESCAPE,false)
			if frame == 65:
				check(paused and is_equal_approx(s.flock.age,frozen) and not s.flock.bolts.is_empty(),"pause freezes live shot")
				key(KEY_ESCAPE,true)
			if frame == 66: key(KEY_ESCAPE,false)
			if frame == 79:
				check(not paused and s.fight.wounds == 1,"resumed projectile hits once")
				break
			continue
		if blind and frame == 69:
			check(s.fight.wounds == 1 and s.flock.returns == 0,"blind guard misses flanking shot")
			break
		if miss and frame == 165:
			check(s.fight.wounds == 1 and s.fight.charge == 0 and not s.fight.extracted(),"uncountered sweep keeps glass locked")
			break
		if frame%20 == 0: print(frame," ",s.player.position.snapped(Vector3.ONE*0.01)," ",s.flock.plates," ",s.fight.phase," ",snapped(s.fight.t,0.1)," ",s.fight.wounds," ",s.prompt.text)
		if frame >= 6 and frame < 28: track(s,0)
		if not blind and frame >= 28 and frame < 60: track(s,1)
		if frame >= 60 and frame < 98: track(s,2)
		if frame >= 98 and frame < 111: track(s,-1)
		match frame:
			14: fire(true)
			29: fire(false)
			59,79: key(KEY_F,true)
			60,80: key(KEY_F,false)
			138:
				if not miss: key(KEY_SPACE if left else KEY_F,true)
			139: key(KEY_SPACE if left else KEY_F,false)
			109: key(KEY_W,true)
			137: key(KEY_W,false)
			142: key(KEY_E,true)
			160: key(KEY_E,false)
			178: key(out,true)
			184: key(out,false)
			186: key(KEY_W,true)
			224: key(KEY_W,false)
			226: key(out,true)
			229: key(out,false)
			233: key(KEY_E,true)
			235: key(KEY_E,false)
			256: key(back,true)
			265: key(back,false)
			266: key(KEY_W,true)
			290: key(KEY_W,false)
	if frame == 307:
		check(s.flock.direct_hits == 3 and s.flock.returns == 2,"three aimed hits and two returns")
		check(s.fight.wounds == 0 and (s.evasions == 1 if left else s.parries == 1),"clean counter")
		check(s.fight.ledger.event_count() == 2 and s.fight.destination() == ("bell" if left else "vault"),"one extraction and correct delivery")
		check(s.player.position.z < -8.35 and not s.outcome.is_empty(),"cleared gate")
	check(root.get_node("LedgerService").log_path.is_empty(),"in memory")
	print("Duel failures ",failures)
	quit(1 if failures else 0)
