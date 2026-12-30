extends "res://shift/field_trial.gd"
## A live duel over the directive. Reuse the vault, its ledger and both exits.
const FX := preload("res://shift/duel_fx.gd")
const PARRY := 0.32
const GUARD_DELAY := 0.85
const STEP_DELAY := 1.05
const STEP_TIME := 0.17
const VOLLEY := 5
const WIND_RATE := 2.0
const SWEEP_RATE := 1.35
var glove := preload("res://shift/duel_hand.gd").new()
var flock := preload("res://shift/collectors.gd").new()
var effects := FX.new()
var guard_time := 0.0
var step_time := 0.0
var stride := Vector3.ZERO
var fire_time := 0.0
var volley := VOLLEY
var held := false
var tapped := false
var staggered := false
var invulnerable := 0.0
var flash := 0.0
var kickback := 0.0
var notice := ""
var notice_time := 0.0
var parries := 0
var evasions := 0

func _ready():
	sight.free()
	sight = preload("res://shift/duel_sight.gd").new()
	super._ready()
	if not LedgerService.is_demo(): return
	wound_limit = 3
	title.text = "R E C K O N I N G"
	add_child(effects)
	board.add_child(flock)
	flock.build(self,effects)
	lens.add_child(glove)
	glove.equip(hand)
	# Children added after the base room is ready must freeze with its props.
	effects.process_mode = Node.PROCESS_MODE_PAUSABLE

func _pause(value: bool):
	held = false
	tapped = false
	super._pause(value)

func _input(event):
	super._input(event)
	if closing or not is_inside_tree() or get_tree().paused or not outcome.is_empty(): return
	if fight.extracted(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		tapped = tapped or event.pressed
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var block: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if (block or (key and event.keycode == KEY_F)) and guard_time <= 0 and not _stepping():
		engaged = true
		guard_time = GUARD_DELAY
		glove.guard()
		foley.play("clink")
	if key and event.keycode == KEY_SPACE and step_time <= 0 and not _guarding():
		var raw := Input.get_vector("move_left","move_right","move_forward","move_back")
		if raw == Vector2.ZERO: raw = Vector2(0,-1)
		stride = player.basis*Vector3(raw.x,0,raw.y).normalized()
		step_time = STEP_DELAY
		effects.play("step")

func _guarding() -> bool:
	return guard_time > GUARD_DELAY-PARRY

func _stepping() -> bool:
	return step_time > STEP_DELAY-STEP_TIME

func _move(dt: float):
	if _stepping():
		player.velocity = stride*10.5
		player.move_and_slide()
		player.velocity = Vector3.ZERO
	else:
		super._move(dt)
	lens.fov = move_toward(lens.fov,74.0 if _stepping() else 68.0,dt*66)
	lens.position.z = 0.032*kickback

func _say(line: String, duration := 0.65):
	notice = line
	notice_time = duration

func _fire_bolt():
	glove.fire()
	volley -= 1
	fire_time = 0.26 if volley else 1.12
	var old := flock.remaining
	var connected := flock.fire(lens.global_position,-lens.global_basis.z,glove.muzzle())
	if connected:
		flash = 0.18
		if flock.remaining < old: _say("Seal broken")
	elif flock.remaining == 0: _say("Counter the chain to open the glass")

func _physics_process(dt):
	if get_tree().paused or not outcome.is_empty() or closing: return
	notice_time = maxf(0,notice_time-dt)
	flash = maxf(0,flash-dt)
	kickback = maxf(0,kickback-dt*5)
	invulnerable = maxf(0,invulnerable-dt)
	if not fight.extracted():
		glove.update_hand(dt,clampf(player.get_real_velocity().length()/4.0,0,1))
		if held or tapped: engaged = true
		flock.advance(dt,lens.global_position,engaged)
		fire_time = maxf(0,fire_time-dt)
		if fire_time == 0 and volley == 0: volley = VOLLEY
		if (held or tapped) and fire_time == 0 and not _guarding() and not _stepping() and flock.remaining > 0:
			_fire_bolt()
		tapped = false
		match flock.resolve(dt,lens.global_position,_guarding(),_stepping(),-lens.global_basis.z):
			"catch":
				volley = VOLLEY
				fire_time = 0.0
				flash = 0.26
				_say("Shot turned",0.8)
			"hit":
				if invulnerable <= 0:
					fight.wounds += 1
					_hurt()
					if fight.wounds >= wound_limit:
						_finish("The collectors took your memory")
						_feedback(0,false)
						return
	super._physics_process(dt)
	guard_time = maxf(0.0,guard_time-dt)
	step_time = maxf(0.0,step_time-dt)

func _hurt():
	hurt.color.a = 0.55
	invulnerable = 0.69
	kickback = 1.0
	glove.recoil()
	if fight.phase != "hit": foley.play("knock")

func _facing() -> bool:
	return -lens.global_basis.z.dot(lens.global_position.direction_to(sentinel.core.global_position)) > 0.58

func _impact() -> bool:
	var echo: bool = memory.active
	var in_danger := super._impact()
	if not in_danger: return false
	var counter := _guarding() and _facing() and not echo
	# A step only earns a stagger against the real shock, in its path.
	if counter or _stepping():
		if counter: parries += 1
		else: evasions += 1
		effects.play("catch")
		effects.sparks(sentinel.core.global_position,FX.COOL,true)
		flash = 0.26
		staggered = not echo and flock.remaining == 0
		if not staggered: _say("Deflected" if counter else "Evaded")
		return false
	return invulnerable <= 0

func _advance_cast(dt: float, near_core: bool) -> String:
	var rate := 1.0
	match fight.phase:
		"windup": rate = WIND_RATE
		"sweep": rate = SWEEP_RATE
		"brace": rate = 1.0 if staggered else 2.35
	var result: String = fight.tick(dt*rate,staggered and pulling and near_core,_impact)
	match result:
		"taken":
			held = false
			glove.stow()
		"chain": staggered = false
		"blood": _hurt()
	return result

func _feedback(dist: float, near_core: bool):
	if fight.extracted() or not outcome.is_empty():
		sight.active = false
		sight.queue_redraw()
		super._feedback(dist,near_core)
		return
	var warning: bool = fight.phase == "sweep"
	var opening: bool = fight.phase == "brace" and staggered
	var exposed := _exposed()
	var locked := flock.remaining > 0
	border.visible = not memory.active
	pulse_ring.visible = warning and not memory.active
	if pulse_ring.visible:
		pulse_ring.scale = Vector3.ONE*maxf(0.1,RADIUS*fight.t/Fight.SWEEP)
	alarm.albedo_color = Color("70e6ff") if opening else (Color("ff592a") if warning else Color("a3492e"))
	objective.text = "Break the three seals" if locked else "Counter the bailiff"
	status.text = "LMB   Fire       RMB   Face & reflect       Space   Dash"
	prompt.text = ""
	if not engaged:
		prompt.text = "Shoot the brass birds or turn their shots against them"
	elif opening:
		objective.text = "Take the directive"
		prompt.text = ("Hold E   ·   Draw the memory" if near_core else "Close in and aim at the glass") + "    %.1f s" % (Fight.RECOVERY-fight.t)
		status.text = ""
	elif fight.phase == "hit":
		prompt.text = "Hit   ·   Watch the next swing"
	elif memory.active:
		prompt.text = "Leave the marked circle!" if memory.threatens(_flat()) else "The blow will hit your old position"
	elif warning and exposed:
		prompt.text = "COUNTER    /    RMB or Space"
	elif flock.incoming(lens.global_position):
		prompt.text = "RMB    /    Reflect"
	elif notice_time > 0:
		prompt.text = notice
	elif memory.pending:
		prompt.text = "It remembers this pillar. Move!"
	elif not locked:
		prompt.text = "Face the bailiff inside the ring" if not exposed or not _facing() else "Counter when the wave flashes"
	elif volley == 0:
		prompt.text = "Cooling"
	if not locked and not opening:
		status.text = "RMB   Parry       Space   Dash through the wave       E   Extract while stunned"
	var aim := flock.target(lens.global_position,-lens.global_basis.z) if locked else -1
	sight.update_aim((opening and near_core) or aim >= 0,fight.charge/Fight.PULL if opening else 0.0,true)
	sight.read_duel(self,aim)

func _finish(message: String):
	super._finish(message)
	effects.silence()

func _leave_vault():
	effects.silence()
	super._leave_vault()

func _exit_tree():
	effects.silence()
	super._exit_tree()
