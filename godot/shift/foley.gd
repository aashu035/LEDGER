extends Node
## Small synthetic effects, no music or imported samples.
const RATE := 22050
var voices := {}
var rng := RandomNumberGenerator.new()

func _ready():
	rng.seed = 1820
	for key in ["slide", "glass", "clink", "knock", "rain", "bell"]:
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = _make(key)
		voices[key] = player
	if DisplayServer.get_name() != "headless":
		voices.rain.play()

func play(effect: String):
	if DisplayServer.get_name() == "headless": return
	voices[effect].pitch_scale = rng.randf_range(0.95,1.04)
	voices[effect].play()

func _make(kind: String) -> AudioStreamWAV:
	var seconds: float = {"glass":1.6,"clink":0.55,"knock":0.52,"slide":0.22,"rain":4.0,"bell":3.8}[kind]
	var count := int(RATE*seconds)
	var pcm := PackedByteArray()
	pcm.resize(2*count)
	var low := 0.0
	var drip := 0.0
	var freq := 0.0
	for i in count:
		var t := float(i)/RATE
		var a := TAU*t
		var noise := rng.randf_range(-1.0,1.0)
		low = lerpf(low, noise, 0.13)
		var sample := 0.0
		match kind:
			"bell":
				# Inharmonic partials with different ring-down times, plus the clapper impact.
				sample = noise*0.28*exp(-120*t) + 0.31*exp(-1.5*t)*sin(a*164.7)
				sample += 0.22*exp(-2.4*t)*sin(a*333.6) + 0.13*exp(-2.7*t)*sin(a*389.5)
				sample += 0.09*exp(-5.8*t)*sin(a*875.2) + 0.07*exp(-8.6*t)*sin(a*1268.4)
			"rain":
				if rng.randf() < 0.0018:
					drip = 0.021
					freq = rng.randf_range(410,2400)
				drip *= 0.995
				sample = noise*0.013 + low*0.107 + drip*sin(a*freq)
			"slide":
				sample = sin(PI*t/seconds)*(low*0.31+noise*0.025)
			"clink":
				sample = exp(-t*14)*(0.12*sin(a*762)+0.065*sin(a*1610)+0.082*sin(a*2237))+low*exp(-t*48)
			"glass":
				sample = exp(-t*3)*(0.13*sin(a*576)+0.083*sin(a*582)+0.043*sin(a*1291)+0.036*sin(a*2403))
			"knock":
				sample = exp(-t*11)*(0.5*sin(a*(98-70*t))+0.1*sin(a*201)+low*0.67)
		pcm.encode_s16(2*i,int(clampf(sample,-1,1)*32760*minf(1,i/36.0)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	if kind == "rain":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream

func stop():
	for player in voices.values():
		player.stop()
		player.stream = null
	voices.clear()
