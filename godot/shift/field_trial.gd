extends "res://shift/vault.gd"
## Continuous first-person alternative to the seated ambush.
const Fight := preload("res://shift/ambush.gd")
const TYPE := preload("res://shift/NotoSerif-Regular.ttf")
var player := CharacterBody3D.new()
var foley := preload("res://shift/foley.gd").new()
var clang := AudioStreamPlayer3D.new()
var objective := Label.new()
var title := Label.new()
var wound_limit := 2
var prompt := Label.new()
var status := Label.new()
var sight = preload("res://shift/vault_sight.gd").new()
var hurt := ColorRect.new()
var engaged := false
var pulling := false
var placing := false
# Transfer intent is transient. The in-memory Ledger owns the outcome.
const BellRig := preload("res://shift/appeal_bell.gd")
const BELL := BellRig.SOCKET
const INTERVAL := 6.0
var appeal := BellRig.new()
var beacon := OmniLight3D.new()
var memory := preload("res://shift/cast_memory.gd").new()
var echo_seal := preload("res://shift/echo_seal.gd").new()
var delivering_to := Vector3.ZERO
var toll_time := 0.0
var opened: bool:
	get: return fight != null and not fight.destination().is_empty()
var outcome := ""
var cooldown := 0.0
var steps := 0.0
var closing := false

func _ready():
	if not LedgerService.is_demo():
		push_error("Use the Field Trial export or pass -- --after-hours")
		get_tree().quit(2)
		return
	super._ready()
	get_tree().auto_accept_quit = false
	_build_vault()
	_spawn()
	board.add_child(echo_seal)
	board.add_child(appeal)
	appeal.build(self)
	board.add_child(beacon)
	beacon.position = BELL+Vector3(0,1.28,0.63)
	beacon.light_color = Color("ff673a")
	beacon.light_energy = 0
	beacon.omni_range = 5
	_hud()
	add_child(foley)
	sound.connect(foley.play)
	add_child(clang)
	clang.position = Vector3.UP*1.5
	clang.unit_size = 3
	clang.stream = foley.voices.clink.stream
	hand.gesture_completed.connect(_gesture_done)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Only this node handles pause. The hand, audio and gate freeze.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE

func _spawn():
	sentinel = preload("res://shift/vault_bailiff.gd").new()
	board.add_child(sentinel)
	sentinel.build(self)
	sentinel.scale = Vector3.ONE*1.83
	fight = Fight.new(RandomNumberGenerator.new())
	sentinel.pose(fight,0)
	var post := StaticBody3D.new()
	add_child(post)
	var c := CollisionShape3D.new()
	post.add_child(c)
	c.shape = CylinderShape3D.new()
	c.shape.height = 2.5
	c.shape.radius = 0.70
	c.position.y = 1.25
	add_child(player)
	player.collision_mask = COVER | 1
	var body := CollisionShape3D.new()
	player.add_child(body)
	body.shape = CapsuleShape3D.new()
	body.shape.height = 1.74
	body.shape.radius = 0.28
	body.position.y = 0.87
	player.position = Vector3(0,0,6.92)
	lens.reparent(player,false)
	lens.position = Vector3(0,1.58,0)
	lens.rotation.x = -0.088

func _label(layer, l: Label, y: float, sz: int, tint: String):
	layer.add_child(l)
	l.position = Vector2(0,y)
	l.size = Vector2(1280,0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(tint))
	l.add_theme_color_override("font_outline_color",Color("090f15"))
	l.add_theme_constant_override("outline_size",6)

func _hud():
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hurt)
	hurt.size = Vector2(1280,720)
	hurt.color = Color(0.84,0.045,0,0)
	layer.add_child(sight)
	_label(layer,title,26,16,"ffe2af")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position.x = 42
	title.text = "T H E   A P P E A L"
	_label(layer,objective,49,26,"fff7e7")
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	objective.position.x = 40
	objective.size.x = 1190
	objective.add_theme_font_override("font",TYPE)
	_label(layer,prompt,606,23,"fff9ef")
	_label(layer,status,660,18,"e9e7df")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_leave_vault()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and outcome.is_empty():
		_pause(true)

func _pause(value: bool):
	pulling = false
	fight.charge = 0.0
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		var other := "Practice" if scene_file_path.ends_with("reckoning.tscn") else "Reckoning"
		prompt.text = "Paused    /    Esc   Resume    /    R   Restart    /    F2   %s    /    Q   Quit" % other
		sight.update_aim(false,0.0,false)

func _input(event):
	if closing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and outcome.is_empty():
			_pause(not get_tree().paused)
			return
		if get_tree().paused or not outcome.is_empty():
			if event.keycode == KEY_F2:
				var practice := scene_file_path.ends_with("reckoning.tscn")
				get_tree().paused = false
				get_tree().change_scene_to_file("res://shift/field_trial.tscn" if practice else "res://shift/reckoning.tscn")
				return
			if event.keycode == KEY_R:
				get_tree().paused = false
				get_tree().reload_current_scene()
			elif event.keycode == KEY_Q: _leave_vault()
			return
		if event.keycode == KEY_M:
			AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
	if get_tree().paused or not outcome.is_empty(): return
	if event is InputEventMouseMotion:
		player.rotate_y(-event.screen_relative.x*0.0024)
		lens.rotation.x = clampf(lens.rotation.x-event.screen_relative.y*0.0024,-1.22,1.25)
	if event.is_action_released("interact"):
		pulling = false
		fight.charge = 0.0
	if event.is_action_pressed("interact"):
		pulling = true
		if _can_place():
			placing = true
			delivering_to = BELL if _focused(BELL) else WELL
			ball.position = delivering_to
			hand.play_deposit(delivering_to)

func _gesture_done(action: StringName):
	if action != &"deposit" or not placing: return
	placing = false
	var error: String = fight.dispatch(delivering_to == BELL)
	if not error.is_empty():
		ball.hide()
		_finish(error)
		return
	hand.hide()
	if fight.destination() == "bell":
		_toll()
	else:
		socket.material_override = fire
		foley.play("knock")
		gate.create_tween().set_trans(Tween.TRANS_SINE).tween_property(gate,"position:y",3.1,1.15)

func _toll():
	appeal.toll()
	foley.play("bell")
	toll_time = 0.0

func _appeal_cycle(dt: float):
	toll_time += dt
	if toll_time >= INTERVAL: _toll()
	beacon.light_energy = 6.0*exp(-toll_time*1.8)
	clock_hand.rotation.z += dt*TAU/INTERVAL
	var rise := smoothstep(0.12,1.04,toll_time)
	var fall := smoothstep(2.60,3.42,toll_time)
	var height := 3.1*(rise-fall)
	# A descending gate must never trap the capsule. This margin exceeds
	# one sprint tick and covers the bar depth on both sides of the plane.
	if height < gate.position.y and absf(player.position.z-gate.position.z) < 0.60:
		return
	gate.position.y = height

func _flat() -> Vector3:
	return Vector3(player.position.x,0,player.position.z)

func _obstruction(origin: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(origin,lens.global_position,COVER)
	return get_world_3d().direct_space_state.intersect_ray(ray)

func _visible_from(origin: Vector3) -> bool:
	return _obstruction(origin).is_empty()

func _exposed() -> bool:
	return _flat().length() <= RADIUS and _visible_from(Vector3.UP*1.35)

# Called once per impact by Fight.tick. Looking up HUD hints must never
# teach the sentry or consume an echo.
func _impact() -> bool:
	var at := _flat()
	if memory.active:
		var hit := memory.threatens(at)
		memory.clear()
		echo_seal.hide()
		return hit
	if at.length() > RADIUS:
		memory.clear()
		return false
	var cover := _obstruction(Vector3.UP*1.35)
	# Within this ring the four pillar cylinders share one Masonry body.
	# Each has its own shape index, even on the same wall.
	memory.block(cover.get("shape",-1),at)
	return cover.is_empty()

func _echo_time() -> float:
	return fight.t + (Fight.WINDUP if fight.phase == "sweep" else 0.0)

func _focused(target: Vector3) -> bool:
	var offset := target-lens.global_position
	return offset.length() <= 1.92 and -lens.global_basis.z.dot(offset.normalized()) > 0.88 and _visible_from(target)

func _can_place() -> bool:
	return not placing and not opened and fight.extracted() and not hand._is_busy and (_focused(WELL) or _focused(BELL))

func _move(dt: float):
	var raw := Input.get_vector("move_left","move_right","move_forward","move_back")
	var pace := 5.85 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.6
	var wish := player.basis*Vector3(raw.x,0,raw.y)*pace
	player.velocity = player.velocity.move_toward(wish,dt*32)
	player.move_and_slide()
	var speed := player.get_real_velocity().length()
	steps += dt*speed
	lens.position.y = 1.58 + 0.012*sin(steps*7)*minf(1.0,speed)
	if steps >= 1.8:
		steps -= 1.8
		foley.play("slide")

func _advance_cast(dt: float, near_core: bool) -> String:
	return fight.tick(dt,pulling and near_core,_impact)

func _physics_process(dt):
	if get_tree().paused or not outcome.is_empty(): return
	_move(dt)
	if fight.destination() == "bell":
		_appeal_cycle(dt)
	else:
		clock_hand.rotation.z -= dt*TAU/60.0
	var dist := _flat().length()
	hurt.color.a = maxf(0.0,hurt.color.a-dt)
	cooldown = maxf(0.0,cooldown-dt)
	var near_core := _focused(sentinel.core.global_position)
	if not engaged and dist < 5.6:
		engaged = true
		if DisplayServer.get_name() != "headless": clang.play()
	if not fight.extracted():
		var aim_at := _flat()
		if engaged: memory.track(aim_at)
		if memory.active:
			var fraction := _echo_time()/(Fight.WINDUP+Fight.SWEEP)
			aim_at = memory.replay(smoothstep(0.0,0.8,fraction))
			echo_seal.advance(memory,fraction)
		sentinel.rotation.y = rotate_toward(sentinel.rotation.y,atan2(aim_at.x,aim_at.z),4.0*dt)
	if engaged and fight.phase != "hit" and (fight.phase != "fall" or fight.t < 2.0):
		var result := _advance_cast(dt,near_core)
		match result:
			"swing": foley.play("slide")
			"chain":
				memory.on_windup()
				if memory.active:
					var owner_id: int = $Masonry.shape_find_owner(memory.last_pillar)
					var pillar: CollisionShape3D = $Masonry.shape_owner_get_owner(owner_id)
					echo_seal.reveal(memory,pillar.global_position)
					echo_seal.advance(memory,0.0)
					foley.play("glass")
				elif DisplayServer.get_name() != "headless":
					clang.play()
			"brace": foley.play("knock")
			"blood":
				hurt.color.a = 0.51
				foley.play("knock")
				cooldown = 0.85
			"taken":
				memory.clear()
				hand.show()
				hand.play_extraction(sentinel.core)
			"blocked": _finish("Directive refused")
	if fight.phase == "hit": fight.t = 0.85-cooldown
	if fight.phase == "hit" and cooldown <= 0:
		if fight.wounds >= wound_limit: _finish("The vault kept you")
		else: fight._next()
	sentinel.pose(fight,dt)
	if opened and player.position.z < -8.35:
		_finish("The ward heard the bell" if fight.destination() == "bell" else "Escaped with the vault open")
	_feedback(dist,near_core)

func _feedback(dist: float, near_core: bool):
	var exposed := _exposed()
	border.visible = not fight.extracted() and not memory.active
	pulse_ring.visible = fight.phase == "sweep" and not memory.active
	if pulse_ring.visible:
		pulse_ring.scale = Vector3.ONE*maxf(0.1,RADIUS*fight.t/Fight.SWEEP)
	alarm.albedo_color = Color("6de7ff") if fight.phase == "brace" else Color("fd5333")
	objective.text = "Steal the bailiff’s directive"
	status.text = "WASD    Move        Mouse    Look        Shift    Run        Esc    Pause" if not engaged else ""
	if fight.wounds: status.text = "Wounded    /    One strike left"
	var recovering: bool = fight.phase == "brace" and near_core
	sight.update_aim(recovering or _can_place(),fight.charge/Fight.PULL if recovering else 0.0,
			outcome.is_empty() and not placing)
	if not outcome.is_empty():
		objective.text = outcome
		prompt.text = "R   Play again     /     Q   Quit"
		status.text = ""
		if opened:
			status.text = "Appeals open   /   Your seal is on the theft" if fight.destination() == "bell" else "Order filed   /   The ward lost its right to appeal"
	elif opened:
		objective.text = "Get through the gate"
		prompt.text = ""
		if fight.destination() == "bell":
			objective.text = "Appeals open   /   Escape between tolls"
			prompt.text = "Through the gate!" if gate.position.y > 1.85 else "Next opening in %.1f s" % (0.64-toll_time if toll_time < 0.64 else INTERVAL+0.64-toll_time)
	elif placing:
		prompt.text = "Sounding the appeal" if delivering_to == BELL else "Filing the order"
		objective.text = ""
	elif fight.extracted():
		objective.text = "Bell on the left   /   Vault on the right"
		status.text = "Ring to warn the ward or file the order in silence."
		prompt.text = ""
		if _can_place():
			prompt.text = "E    Ring for appeals   /   Your theft goes on record" if _focused(BELL) else "E    Open quietly   /   The ward loses its appeal"
	elif not engaged:
		prompt.text = "Shelter behind a pillar when the chain swings"
	elif memory.active:
		objective.text = "The bailiff is striking your memory"
		var warning := "Leave the marked circle!" if memory.threatens(_flat()) else "Clear of the mark. Approach the glass."
		prompt.text = "%s     /     %.1f s" % [warning,Fight.WINDUP+Fight.SWEEP-_echo_time()]
		status.text = "Only your old position will be hit."
	elif fight.phase == "hit":
		prompt.text = "Hit!    Get out of the ring"
	elif fight.phase == "brace":
		if memory.pending:
			status.text = "It remembers that pillar. Move before the next blow."
		elif memory.last_pillar >= 0:
			status.text = "Hide here twice and it learns your steps."
		var hint := "Hold E    Draw the directive" if near_core else "Move in and aim at the glass"
		prompt.text = "%s     /     %.1f s" % [hint, Fight.RECOVERY-fight.t]
	elif exposed:
		prompt.text = "Behind a pillar or out of the ring!"
	else:
		prompt.text = "In cover" if dist <= RADIUS else "Clear of the strike"
		prompt.text += "     /     Wait for the swing"

func _finish(message: String):
	outcome = message
	clang.stop()
	foley.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _leave_vault():
	if closing: return
	closing = true
	get_tree().paused = true
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	clang.stop()
	foley.stop()
	# The audio thread must consume the stop request even when paused.
	await get_tree().create_timer(0.15,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	clang.stop()
	clang.stream = null
	foley.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
