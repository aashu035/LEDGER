extends Control

const Story := preload("res://shift/case.gd")
const Stage := preload("res://shift/table.gd")
const Foley := preload("res://shift/foley.gd")
const TYPE := preload("res://shift/NotoSerif-Regular.ttf")
const GOLD := Color("e4b780")
const IVORY := Color("fff3e1")
const SIZE := Vector2(1280,720)
var game: Story
var stage := Stage.new()
var sound := Foley.new()
var theatre := SubViewportContainer.new()
var scene := SubViewport.new()
var still := TextureRect.new()
var ink := ShaderMaterial.new()
var panel := Control.new()
var chapter: Label
var title: Label
var text: Label
var timer: Label
var footer: Label
var buttons: Array[Button] = []
var pause_overlay := ColorRect.new()
var blackout := ColorRect.new()
var elapsed := 0.0
var guard := 0.0
var last_art := ""
var last_tick := 0
var running := false
var stain := ShaderMaterial.new()
var blood := ColorRect.new()
var combat_bar := Control.new()
var callout: Label
var pull_button: Button
var pull_key := false
var pulse := 0.0

func _ready():
	# Never let the playable study write to a normal project session.
	if not LedgerService.is_demo():
		push_error("Start this scene with -- --after-hours")
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(sound)
	_build()
	game = Story.new(LedgerService)
	running = true
	get_tree().auto_accept_quit = false
	_refresh()

func _place(parent: Node, item: Control, at: Vector2, dimensions: Vector2):
	parent.add_child(item)
	item.position = at
	item.size = dimensions
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(parent: Node, at: Vector2, width: float, pixels: int, color: Color, serif := false) -> Label:
	var l := Label.new()
	_place(parent,l,at,Vector2(width,0))
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.85))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_constant_override("line_spacing",3)
	if serif: l.add_theme_font_override("font",TYPE)
	return l

func _button(parent, at, width) -> Button:
	var b := Button.new()
	_place(parent,b,at,Vector2(width,49))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed"]:
		var box := StyleBoxFlat.new()
		box.content_margin_left = 15
		box.bg_color = Color("100f10aa") if state == "normal" else Color("623a27ec")
		box.border_width_left = 2
		box.border_color = Color("855636") if state == "normal" else GOLD
		b.add_theme_stylebox_override(state,box)
	b.add_theme_color_override("font_color",IVORY)
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	return b

func _build():
	_place(self,still,Vector2.ZERO,SIZE)
	still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ink.shader = preload("res://shift/vellum.gdshader")
	still.material = ink
	_place(self,theatre,Vector2.ZERO,SIZE)
	theatre.process_mode = Node.PROCESS_MODE_PAUSABLE
	theatre.add_child(scene)
	scene.size = SIZE
	scene.transparent_bg = true
	scene.own_world_3d = true
	scene.msaa_3d = Viewport.MSAA_2X
	scene.add_child(stage)
	stage.settled.connect(_settled,CONNECT_DEFERRED)
	stage.sound.connect(sound.play)
	var front := ColorRect.new()
	_place(theatre,front,Vector2.ZERO,SIZE)
	var veil := ShaderMaterial.new()
	veil.shader = Shader.new()
	veil.shader.code = """shader_type canvas_item;
	void fragment(){
		float a = 0.91*(1.0-smoothstep(0.12,0.435,UV.x));
		float b = 0.62*smoothstep(0.75,1.04,UV.y);
		COLOR=vec4(0.025,0.021,0.02,max(a,b));
	}"""
	front.material = veil
	_place(self,blood,Vector2.ZERO,SIZE)
	stain.shader = preload("res://shift/blood.gdshader")
	blood.material = stain
	blood.hide()
	_place(self,combat_bar,Vector2.ZERO,SIZE)
	callout = _label(combat_bar,Vector2(485,558),760,24,IVORY)
	callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 4:
		var b := _button(combat_bar,Vector2(65,417+i*54),390)
		b.text = ["A    Step left","D    Step right","Space    Hold to extract","R    Retreat"][i]
		if i == 2:
			pull_button = b
			b.button_up.connect(func():
				if not pull_key: _interrupt_pull())
		else:
			b.button_down.connect(_fight_action.bind(i))
	_place(self,panel,Vector2.ZERO,SIZE)
	var logo := _label(panel,Vector2(65,38),350,16,GOLD)
	logo.text = "L  E  D  G  E  R       /       I M A R A"
	chapter = _label(panel,Vector2(65,119),610,16,GOLD)
	title = _label(panel,Vector2(61,142),580,54,IVORY,true)
	text = _label(panel,Vector2(65,241),467,21,IVORY,true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 4:
		var b := _button(panel,Vector2.ZERO,460)
		b.pressed.connect(choose.bind(i))
		buttons.append(b)
	timer = _label(panel,Vector2(870,42),350,20,GOLD)
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer = _label(panel,Vector2(65,660),920,15,Color("c3b8a9"))
	_place(self,blackout,Vector2.ZERO,SIZE)
	blackout.color = Color.BLACK
	_place(self,pause_overlay,Vector2.ZERO,SIZE)
	pause_overlay.color = Color("090709e8")
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_label(pause_overlay,Vector2(220,136),840,48,IVORY,true).text = "The city can wait."
	_label(pause_overlay,Vector2(222,239),870,21,GOLD).text = "Short demo   /   Restarting or closing discards this night."
	var actions := ["Return to the game","Restart this night","Toggle sound","Leave the city"]
	for i in (3 if OS.has_feature("web") else 4):
		var b := _button(pause_overlay,Vector2(222,315+i*58),490)
		b.text = "%d     %s" % [i+1,actions[i]]
		b.pressed.connect(_menu.bind(i))
	pause_overlay.hide()

func _refresh():
	var art := game.picture
	if art != last_art:
		still.texture = load("res://shift/art/"+art+".png")
		ink.set_shader_parameter("rain",art in ["dahl","kiss","friday"])
		ink.set_shader_parameter("ending",art == "imara")
		last_art = art
		blackout.modulate.a = 1.0
		guard = 0.35
	combat_bar.visible = game.page == "fight"
	pull_key = false
	blood.visible = combat_bar.visible or game.page == "injured"
	theatre.visible = (art == "bench" and game.page not in ["error","bid","notes"]) or combat_bar.visible
	scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if theatre.visible else SubViewport.UPDATE_DISABLED
	if not theatre.visible and stage.mode != "": stage.clear()
	match game.page:
		"shuffle": stage.shuffle(game.deal)
		"reveal": stage.reveal(game.chosen,game.deal.answer())
		"weigh":
			if stage.mode == "scales": stage.set_scale_reading(game.test)
			else: stage.scales(game.test)
		"fight":
			stage.confront(game.fight)
			for control in combat_bar.get_children(): control.show()
			sound.play("clink")
		"extract": stage.take_memory()
		"deposit": stage.deposit()
	var narrow := theatre.visible or game.page == "end"
	var w := 408 if narrow else 476
	chapter.text = game.section.to_upper()
	title.text = game.title
	title.add_theme_font_size_override("font_size",44 if narrow or game.title.length()>14 else 54)
	text.size = Vector2(w,0)
	text.text = game.lines
	text.position.y = 207 if narrow else 222
	text.add_theme_font_size_override("font_size",19 if narrow else 21)
	if game.page == "end":
		text.size.x = 327
		text.add_theme_font_size_override("font_size",18)
	if game.page in ["weigh","bid"]:
		text.add_theme_font_size_override("font_size",18)
	if game.page == "end" and OS.has_feature("web"): game.choices.erase("quit")
	for i in buttons.size():
		var b := buttons[i]
		b.visible = i < game.choices.size()
		if not b.visible: continue
		b.position = Vector2(65,624-(game.choices.size()-i)*56)
		b.size.x = w
		b.text = "%d     %s" % [i+1,game.choices.values()[i]]
	timer.visible = game.page == "weigh" and game.test.private_visit
	footer.text = "Click or press a number     /     Esc   Pause     /     M   "+("Unmute" if AudioServer.is_bus_mute(0) else "Mute")
	if game.page == "club": footer.text += "     /     Mature themes"
	if game.page == "fight": footer.text = "A / D    Dodge       Space    Extract       R    Retreat       Esc    Pause"
	guard = maxf(guard,0.22)
	if game.page in ["summon","terms","mirror","patron","raid"]: guard = 0.52

func _settled():
	if not running: return
	game.complete()
	_refresh()

func _process(delta):
	if not running or get_tree().paused: return
	guard = maxf(guard-delta,0)
	elapsed += delta
	ink.set_shader_parameter("seconds",elapsed)
	blackout.modulate.a = maxf(0.0,blackout.modulate.a-3.0*delta)
	if combat_bar.visible: _combat(delta)
	if game.tick(delta):
		sound.play("knock")
		_refresh()
	if timer.visible:
		var sec := ceili(game.test.remaining)
		timer.text = "WATCH RETURNS     /     %02d s" % sec
		timer.add_theme_color_override("font_color",GOLD if sec>4 else Color("ff876b"))
		if sec <= 4 and sec != last_tick: sound.play("knock")
		last_tick = sec

func choose(index: int):
	if guard > 0 or get_tree().paused or index < 0 or index >= game.choices.size(): return
	var action: String = game.choices.keys()[index]
	if action == "again":
		_restart()
	elif action == "quit":
		_leave()
	elif game.act(action):
		sound.play("slide")
		_refresh()

func _restart():
	get_tree().paused = false
	pause_overlay.hide()
	pulse = 0.0
	stage.clear()
	LedgerService.start_demo()
	game = Story.new(LedgerService)
	_refresh()

func _interrupt_pull():
	if game and game.page == "fight" and game.fight.phase == "brace":
		game.fight.charge = 0.0

func _pause(paused: bool):
	pull_key = false
	_interrupt_pull()
	get_tree().paused = paused
	pause_overlay.visible = paused
	guard = maxf(guard,0.22)

func _menu(index: int):
	match index:
		0: _pause(false)
		1: _restart()
		2: _mute()
		3:
			if not OS.has_feature("web"): _leave()

func _mute():
	AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
	footer.text = footer.text.replace("Unmute","Mute")
	if AudioServer.is_bus_mute(0): footer.text = footer.text.replace("Mute","Unmute")

func _leave():
	if not running: return
	running = false
	stage.clear()
	get_tree().paused = false
	pause_overlay.hide()
	blackout.modulate.a = 1
	blackout.mouse_filter = Control.MOUSE_FILTER_STOP
	sound.stop()
	# Allow the audio thread to drop its mix buffers before engine shutdown.
	await get_tree().create_timer(0.18,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	get_tree().auto_accept_quit = true

func _notification(what):
	if running and what == NOTIFICATION_WM_CLOSE_REQUEST:
		_leave()
	if running and what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause(true)

func _input(event):
	if not running: return
	if combat_bar.visible and not get_tree().paused and event is InputEventKey and not event.echo:
		if event.keycode == KEY_SPACE:
			pull_key = event.pressed
			if not pull_key and not pull_button.button_pressed: _interrupt_pull()
		if event.pressed:
			match event.keycode:
				KEY_A, KEY_LEFT: _fight_action(0)
				KEY_D, KEY_RIGHT: _fight_action(1)
				KEY_R: _fight_action(3)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: _pause(not get_tree().paused)
			KEY_M: _mute()
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_1, KEY_2, KEY_3, KEY_4:
				var i: int = event.keycode-KEY_1
				if get_tree().paused: _menu(i)
				else: choose(i)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if game.page == "guess" and event.position.x > 490:
			choose(stage.cup_at(event.position))

func _fight_action(index: int):
	if get_tree().paused or game.page != "fight": return
	if index == 3:
		game.withdraw()
		if game.page != "fight": _refresh()
	else:
		game.fight.step(-1 if index == 0 else 1)

func _combat(delta: float):
	var f := game.fight
	var cue := game.combat(delta,pull_key or pull_button.button_pressed)
	pulse = maxf(0,pulse-1.7*delta)
	match cue:
		"chain","brace": sound.play("clink")
		"swing": sound.play("slide")
		"blood":
			sound.play("knock")
			stage.impact = 1
			pulse = 1
		"taken":
			sound.play("knock")
			stage.unmake()
	stain.set_shader_parameter("pulse",pulse)
	stain.set_shader_parameter("injury",float(f.wounds))
	if game.page != "fight":
		_refresh()
		return
	var lane := "LEFT" if f.side == -1 else "RIGHT"
	match f.phase:
		"windup","sweep":
			title.text = "Chain on the "+lane.to_lower()
			text.text = "Step to the opposite side. If you clear the swing, pull the gold memory from its chest."
			var position_name := ["LEFT","CENTRE","RIGHT"][f.dodge+1] as String
			callout.text = "SWING   /   "+lane+"         YOU   /   "+position_name
		"brace":
			title.text = "Pull it free"
			text.text = "Hold Space or the extract button until the order comes loose."
			callout.text = "DIRECTIVE    /    %d%%" % int(f.charge*100/f.PULL)
		"hit":
			callout.text = "HIT"
			title.text = "Too late"
		"fall":
			for control in combat_bar.get_children():
				if control is Button: control.hide()
			title.text = "Unmade"
			text.text = "A vault door. A voice. Guard this until you die."
			callout.text = "DIRECTIVE EXTRACTED"
