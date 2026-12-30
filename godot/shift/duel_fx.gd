extends Node3D
## Transient effects. Impact points come from the same queries as damage.
const COOL := Color("8de9ff")
const HOT := Color("ff6134")
const GOLD := Color("ffcd7c")
var clock := RandomNumberGenerator.new()
var voices := {}
var finishes := {}

func _ready():
	clock.seed = 349
	for kind in ["snap","catch","shatter","step","launch"]:
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = _sample(kind)
		player.max_polyphony = 3
		voices[kind] = player

func play(kind: String):
	if DisplayServer.get_name() != "headless": voices[kind].play()

func silence():
	for voice in voices.values():
		voice.stop()
		voice.stream = null

func _sample(kind: String) -> AudioStreamWAV:
	# Dry ratchet, breaking glass and short air transients. No external samples.
	const RATE := 22050
	var data := PackedByteArray()
	var length := int(RATE*(0.68 if kind == "shatter" else 0.34))
	data.resize(2*length)
	var low := 0.0
	var mid := 0.0
	for i in length:
		var t := float(i)/RATE
		var noise := clock.randf_range(-1.0,1.0)
		low = lerpf(low,noise,0.045)
		mid = lerpf(mid,noise,0.35)
		var s := 0.0
		match kind:
			"snap":
				s = 0.54*noise*exp(-94*t)+(low*1.6+0.39*sin(TAU*t*(162-512*t)))*exp(-23*t)
				s += 0.18*(noise-mid)*exp(-125*absf(t-0.078))
			"catch":
				s = 0.23*(sin(TAU*t*971)+sin(TAU*t*1527))*exp(-15*t)+0.4*mid*exp(-28*t)
			"step":
				s = (low*1.4+mid*0.16)*exp(-18*absf(t-0.07))
			"launch":
				s = 0.26*sin(TAU*t*(688-1170*t))*exp(-15*t)+mid*0.47*exp(-31*t)
			"shatter":
				s = (low*2.1+0.4*sin(TAU*t*74))*exp(-13*t)
				for j in 4:
					var u := t-j*0.046
					if u > 0.0: s += (0.08*sin(TAU*u*(1380+j*j*135))+0.19*noise)*exp(-19*u)
		var fade := clampf(mini(i,length-1-i)/32.0,0,1)
		data.encode_s16(i*2,int(clampf(s,-1,1)*fade*25100))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = data
	return wav

func _finish_for(tint: Color) -> StandardMaterial3D:
	if not finishes.has(tint):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = tint
		if tint.a < 1:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		finishes[tint] = m
	return finishes[tint]

func _piece(parent: Node3D, shape: Mesh, tint: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.material_override = _finish_for(tint)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func line(tint: Color, width: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 6
	mesh.top_radius = width
	mesh.bottom_radius = width
	mesh.height = 1
	return _piece(self,mesh,tint)

func stretch(rod: MeshInstance3D, a: Vector3, b: Vector3):
	rod.position = a.lerp(b,0.5)
	var axis := b-a
	if axis.length_squared() < 0.000001:
		rod.hide()
		return
	rod.show()
	rod.quaternion = Quaternion(Vector3.UP,axis.normalized())
	rod.scale.y = axis.length()

func beam(a: Vector3, b: Vector3, tint: Color, duration := 0.10):
	for i in 2:
		var rod := line(tint if i == 0 else Color(tint,0.22),0.012 if i == 0 else 0.046)
		stretch(rod,a,b)
		var tween := rod.create_tween()
		tween.tween_property(rod,"scale",Vector3(0.01,rod.scale.y,0.01),duration)
		tween.tween_callback(rod.queue_free)

func missile() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for i in 3:
		var ball := SphereMesh.new()
		ball.radial_segments = 12
		ball.rings = 6
		var p := _piece(root,ball,Color("fff5d1") if i == 0 else Color(HOT,0.55/i))
		p.scale = Vector3(0.13,0.13,0.33)*(1+i*0.8)
		p.position.z = 0.13*i
	var light := OmniLight3D.new()
	light.light_color = HOT
	light.light_energy = 2.8
	light.omni_range = 2
	root.add_child(light)
	return root

func sparks(point: Vector3, tint: Color, burst := false):
	var flash := OmniLight3D.new()
	flash.position = point
	flash.omni_range = 3.2 if burst else 1.4
	flash.light_color = tint
	flash.light_energy = 6.0 if burst else 2.0
	add_child(flash)
	var decay := flash.create_tween()
	decay.tween_property(flash,"light_energy",0.0,0.28 if burst else 0.12)
	decay.tween_callback(flash.queue_free)
	# One instanced draw per burst. Thin shards follow ballistic arcs.
	var shards := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var piece := BoxMesh.new()
	piece.size = Vector3(0.019,0.095,0.019)
	batch.mesh = piece
	batch.instance_count = 44 if burst else 10
	shards.multimesh = batch
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.material_override = _finish_for(tint)
	shards.position = point
	add_child(shards)
	var velocities := PackedVector3Array()
	for i in batch.instance_count:
		var speed := clock.randf_range(1.2,4.8)
		var angle := clock.randf_range(0,TAU)
		velocities.append(Vector3(cos(angle),clock.randf_range(-0.6,1.25),sin(angle))*speed)
	var life := 0.62 if burst else 0.24
	var anim := shards.create_tween()
	anim.tween_method(func(t: float):
		for i in batch.instance_count:
			var v := velocities[i]
			var offset := v*t+Vector3.DOWN*4.9*t*t
			var size := maxf(0.001,1.0-t/life) if offset.y+point.y>0 else 0.001
			var spin := Quaternion(Vector3.UP,(v+Vector3.DOWN*9.8*t).normalized())
			batch.set_instance_transform(i,Transform3D(Basis(spin).scaled(Vector3.ONE*size),offset))
	,0.0,life,life)
	anim.tween_callback(shards.queue_free)
