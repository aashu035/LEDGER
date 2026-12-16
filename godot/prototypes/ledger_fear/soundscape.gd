extends Node
## Runtime-only horror audio: a low pressure bed plus positional, synthesized cues.
## This module owns no files, autoloads, or external audio assets.

const SAMPLE_RATE := 22050.0
const AMBIENCE_BUFFER_SECONDS := 0.32
const CUE_POOL_SIZE := 6

var _initialized := false
var _rng := RandomNumberGenerator.new()
var _ambience_player: AudioStreamPlayer
var _ambience_playback: AudioStreamGeneratorPlayback
var _cue_players: Array[AudioStreamPlayer3D] = []
var _cue_streams: Dictionary = {}

var _time := 0.0
var _pressure_target := 0.0
var _pressure := 0.0
var _duck_remaining := 0.0
var _duck_gain := 1.0


func setup() -> void:
	if _initialized:
		return

	_rng.randomize()

	var ambience_stream := AudioStreamGenerator.new()
	ambience_stream.mix_rate = SAMPLE_RATE
	ambience_stream.buffer_length = AMBIENCE_BUFFER_SECONDS
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "FearAmbience"
	_ambience_player.stream = ambience_stream
	add_child(_ambience_player)
	_ambience_player.play()
	_ambience_playback = _ambience_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_cue_streams = {
		"extraction": _build_cue("extraction"),
		"pulse": _build_cue("pulse"),
		"attack": _build_cue("attack"),
	}
	for index in range(CUE_POOL_SIZE):
		var player := AudioStreamPlayer3D.new()
		player.name = "FearCue%d" % index
		player.max_distance = 32.0
		player.unit_size = 6.0
		player.attenuation_filter_cutoff_hz = 13500.0
		player.volume_db = -2.0
		add_child(player)
		_cue_players.append(player)

	_initialized = true


func set_threat_pressure(value: float) -> void:
	_pressure_target = clampf(value, 0.0, 1.0)


func play_cue(cue: String, at: Vector3) -> void:
	if not _initialized:
		setup()

	var normalized := cue.strip_edges().to_lower()
	match normalized:
		"extract":
			normalized = "extraction"
		"memory_pulse":
			normalized = "pulse"
		"auditor_attack":
			normalized = "attack"
	if not _cue_streams.has(normalized):
		return

	var player := _get_cue_player()
	player.stream = _cue_streams[normalized] as AudioStream
	player.global_position = at
	player.pitch_scale = _rng.randf_range(0.97, 1.03)
	match normalized:
		"extraction":
			player.volume_db = -1.0
		"pulse":
			player.volume_db = 0.0
			duck_for(0.22)
		"attack":
			player.volume_db = 1.0
			duck_for(0.34)
	player.play()


func duck_for(seconds: float) -> void:
	_duck_remaining = maxf(_duck_remaining, maxf(seconds, 0.0))


func _process(delta: float) -> void:
	if not _initialized:
		return

	_pressure = move_toward(_pressure, _pressure_target, delta * 0.82)
	_duck_remaining = maxf(0.0, _duck_remaining - delta)
	var duck_target := 0.34 if _duck_remaining > 0.0 else 1.0
	_duck_gain = move_toward(_duck_gain, duck_target, delta * (8.0 if duck_target < _duck_gain else 2.1))
	_fill_ambience()


func _fill_ambience() -> void:
	if _ambience_playback == null:
		return

	var frames := _ambience_playback.get_frames_available()
	for _frame in range(frames):
		var pressure := _pressure
		var breath := 0.5 + 0.5 * sin(TAU * (0.085 + pressure * 0.14) * _time)
		var low := sin(TAU * (37.0 - pressure * 2.4) * _time)
		var beating := sin(TAU * (39.1 + pressure * 5.3) * _time + 0.42)
		var hollow := sin(TAU * 24.0 * _time + 1.1)
		var heartbeat_phase := maxf(0.0, sin(TAU * (0.42 + pressure * 0.34) * _time))
		var heartbeat := pow(heartbeat_phase, 10.0) * pressure
		var grit := _rng.randf_range(-1.0, 1.0) * (0.001 + pressure * 0.005)
		var swell := 0.048 + breath * 0.012 + pressure * 0.018
		var sample := (low * 0.42 + beating * (0.10 + pressure * 0.30) + hollow * 0.10) * swell
		sample += heartbeat * sin(TAU * 41.0 * _time) * 0.055
		sample += grit
		sample *= _duck_gain
		sample = clampf(sample, -0.16, 0.16)
		_ambience_playback.push_frame(Vector2(sample, sample * 0.985))
		_time += 1.0 / SAMPLE_RATE


func _get_cue_player() -> AudioStreamPlayer3D:
	for player in _cue_players:
		if not player.playing:
			return player
	var oldest := _cue_players[0]
	oldest.stop()
	return oldest


func _build_cue(kind: String) -> AudioStreamWAV:
	var duration := 0.72
	match kind:
		"pulse":
			duration = 0.54
		"attack":
			duration = 0.40

	var frame_count := int(SAMPLE_RATE * duration)
	var samples := PackedByteArray()
	samples.resize(frame_count * 2)
	var phase_a := 0.0
	var phase_b := 0.0

	for frame in range(frame_count):
		var t := float(frame) / SAMPLE_RATE
		var progress := float(frame) / float(frame_count)
		var envelope := 0.0
		var sample := 0.0

		match kind:
			"extraction":
				envelope = sin(PI * progress)
				var frequency_a := lerpf(280.0, 1480.0, progress)
				var frequency_b := lerpf(620.0, 1040.0, progress)
				phase_a += TAU * frequency_a / SAMPLE_RATE
				phase_b += TAU * frequency_b / SAMPLE_RATE
				var tail := exp(-progress * 5.2)
				sample = (sin(phase_a) * 0.34 + sin(phase_b) * 0.16) * envelope
				sample += sin(phase_a * 0.5) * tail * (0.18 + progress * 0.10)
			"pulse":
				envelope = pow(maxf(0.0, 1.0 - progress), 1.8)
				var frequency_a := lerpf(116.0, 38.0, progress)
				var frequency_b := lerpf(1040.0, 180.0, progress)
				phase_a += TAU * frequency_a / SAMPLE_RATE
				phase_b += TAU * frequency_b / SAMPLE_RATE
				var transient := exp(-progress * 32.0)
				sample = (sin(phase_a) * 0.48 + sin(phase_b) * 0.19) * envelope
				sample += _rng.randf_range(-1.0, 1.0) * transient * 0.17
			"attack":
				envelope = pow(maxf(0.0, 1.0 - progress), 2.4)
				var frequency_a := lerpf(420.0, 54.0, progress)
				var frequency_b := lerpf(1600.0, 210.0, progress)
				phase_a += TAU * frequency_a / SAMPLE_RATE
				phase_b += TAU * frequency_b / SAMPLE_RATE
				var snap := exp(-progress * 24.0)
				var rough := _rng.randf_range(-1.0, 1.0)
				sample = (sin(phase_a) * 0.36 + sin(phase_b) * 0.12 + rough * 0.34) * envelope
				sample += sin(phase_b * 0.23) * snap * 0.12

		var pcm := int(clampf(sample * 0.72, -0.98, 0.98) * 32767.0)
		samples.encode_s16(frame * 2, pcm)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(SAMPLE_RATE)
	stream.stereo = false
	stream.data = samples
	return stream
