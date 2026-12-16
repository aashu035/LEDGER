class_name FearEnvironment
extends RefCounted

## Procedural 3D horror environment for LEDGER: The Open Account.
## Builds an enclosed 24x32m damp cobblestone archive hall with Dahl's stall,
## three stealth alcoves, a raised north dais, Assessor Seal, Exit Gate, and Auditor.

const ROOM_WIDTH := 24.0
const ROOM_LENGTH := 32.0
const CEILING_HEIGHT := 6.4
const DAIS_HEIGHT := 0.45
const RAMP_Z_START := -7.2
const RAMP_Z_END := -9.0

const MAX_ROOM_LIGHTS := 7

const DAHL_TEX_PATH := "res://assets/dahl_cutout.png"
const AUDITOR_TEX_PATH := "res://assets/auditor_cutout.png"

var _mats: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func build(host: Node3D) -> Dictionary:
	if host == null or not is_instance_valid(host):
		push_error("FearEnvironment.build requires a valid host Node3D.")
		return {}

	_rng.seed = 20261216
	_build_materials()

	var root := Node3D.new()
	root.name = "FearEnvironmentRoot"
	host.add_child(root)

	var lights: Array[Light3D] = []
	var world_env := _build_world_environment(root)

	_build_shell(root)
	_build_south_sanctuary(root, lights)
	_build_columns_and_banners(root, lights)

	var dahl_refs := _build_dahl_stall(root, lights)
	var hiding_west := _build_west_awning_nook(root)
	var hiding_east := _build_east_archive_bay(root)
	var north_refs := _build_north_dais_landmarks(root, lights)
	var auditor_refs := _build_auditor(root, lights)

	var spawn := Vector3(0.0, 0.05, 13.4)
	var player_spawn := Marker3D.new()
	player_spawn.name = "PlayerSpawn"
	player_spawn.position = spawn
	root.add_child(player_spawn)

	var safe_threshold := _add_trigger_area(
		root,
		"SafeThreshold",
		Vector3(0.0, 1.4, 13.6),
		Vector3(6.0, 2.8, 3.6)
	)

	var hiding_spots: Array[Area3D] = [
		hiding_west,
		hiding_east,
		north_refs["hiding_nw"] as Area3D,
	]

	var patrol_points: Array[Vector3] = [
		auditor_refs["spawn"] as Vector3,
		Vector3(1.6, DAIS_HEIGHT, -10.8),
		Vector3(-0.2, DAIS_HEIGHT, -13.8),
		Vector3(-5.2, DAIS_HEIGHT, -13.6),
		Vector3(-5.4, 0.0, -5.8),
		Vector3(-5.3, 0.0, 4.6),
		Vector3(-1.4, 0.0, 4.6),
		Vector3(0.0, 0.0, 9.4),
		Vector3(5.8, 0.0, 9.4),
		Vector3(8.25, 0.0, 6.2),
		Vector3(8.25, 0.0, -3.2),
	]
	var patrol_waypoints := PackedVector3Array(patrol_points)

	if lights.size() > MAX_ROOM_LIGHTS:
		push_warning("FearEnvironment light count (%d) exceeds gl_compatibility budget (%d)." % [lights.size(), MAX_ROOM_LIGHTS])

	return {
		"root": root,
		"spawn": spawn,
		"player_spawn": player_spawn,
		"dahl": dahl_refs["dahl"],
		"dahl_sprite": dahl_refs["dahl_sprite"],
		"auditor": auditor_refs["auditor"],
		"auditor_sprite": auditor_refs["auditor_sprite"],
		"auditor_spawn": auditor_refs["spawn"],
		"patrol_points": patrol_points,
		"patrol_waypoints": patrol_waypoints,
		"memory": dahl_refs["memory"],
		"memory_capsule": dahl_refs["memory"],
		"memory_light": dahl_refs["memory_light"],
		"seal": north_refs["seal"],
		"seal_light": north_refs["seal_light"],
		"exit": north_refs["exit"],
		"exit_door": north_refs["exit"],
		"exit_collider": north_refs["exit_collider"],
		"exit_area": north_refs["exit_area"],
		"safe_threshold": safe_threshold,
		"safe_threshold_pos": spawn,
		"hiding_spots": hiding_spots,
		"world_environment": world_env,
		"lights": lights,
	}


func _build_materials() -> void:
	var cobble_tex := _build_wet_cobble_textures()
	var stone_tex := _build_stone_noise_texture()

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.14, 0.15, 0.17)
	floor_mat.albedo_texture = cobble_tex["albedo"]
	floor_mat.roughness = 0.40
	floor_mat.roughness_texture = cobble_tex["roughness"]
	floor_mat.normal_enabled = true
	floor_mat.normal_scale = 0.65
	floor_mat.normal_texture = cobble_tex["normal"]
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(0.42, 0.42, 0.42)
	floor_mat.texture_repeat = true
	floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.28, 0.28, 0.27)
	stone_mat.albedo_texture = stone_tex
	stone_mat.roughness = 0.88
	stone_mat.uv1_triplanar = true
	stone_mat.uv1_world_triplanar = true
	stone_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	stone_mat.texture_repeat = true
	stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var dark_stone_mat := StandardMaterial3D.new()
	dark_stone_mat.albedo_color = Color(0.17, 0.175, 0.19)
	dark_stone_mat.albedo_texture = stone_tex
	dark_stone_mat.roughness = 0.78
	dark_stone_mat.uv1_triplanar = true
	dark_stone_mat.uv1_world_triplanar = true
	dark_stone_mat.uv1_scale = Vector3(0.3, 0.3, 0.3)
	dark_stone_mat.texture_repeat = true

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.11, 0.12, 0.13)
	iron_mat.metallic = 0.35
	iron_mat.roughness = 0.56

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.18, 0.13, 0.10)
	wood_mat.roughness = 0.84

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.32, 0.22, 0.08)
	brass_mat.metallic = 0.72
	brass_mat.roughness = 0.42

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.06, 0.09, 0.10, 0.58)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.16
	glass_mat.metallic = 0.15

	var parchment_mat := StandardMaterial3D.new()
	parchment_mat.albedo_color = Color(0.56, 0.50, 0.40)
	parchment_mat.roughness = 0.92
	parchment_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var book_mat := StandardMaterial3D.new()
	book_mat.albedo_color = Color(0.26, 0.20, 0.16)
	book_mat.roughness = 0.86

	var cloth_mat := StandardMaterial3D.new()
	cloth_mat.albedo_color = Color(0.22, 0.20, 0.18)
	cloth_mat.roughness = 0.94
	cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.62, 0.16)
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.45, 0.08)
	gold_mat.emission_energy_multiplier = 2.4
	gold_mat.roughness = 0.22

	var gold_inlay_mat := StandardMaterial3D.new()
	gold_inlay_mat.albedo_color = Color(0.86, 0.52, 0.14)
	gold_inlay_mat.metallic = 0.65
	gold_inlay_mat.roughness = 0.32
	gold_inlay_mat.emission_enabled = true
	gold_inlay_mat.emission = Color(0.95, 0.46, 0.09)
	gold_inlay_mat.emission_energy_multiplier = 0.95

	var lantern_glow_mat := StandardMaterial3D.new()
	lantern_glow_mat.albedo_color = Color(1.0, 0.72, 0.34)
	lantern_glow_mat.emission_enabled = true
	lantern_glow_mat.emission = Color(1.0, 0.58, 0.18)
	lantern_glow_mat.emission_energy_multiplier = 2.1

	_mats = {
		"floor": floor_mat,
		"stone": stone_mat,
		"dark_stone": dark_stone_mat,
		"iron": iron_mat,
		"wood": wood_mat,
		"brass": brass_mat,
		"glass": glass_mat,
		"parchment": parchment_mat,
		"book": book_mat,
		"cloth": cloth_mat,
		"gold": gold_mat,
		"gold_inlay": gold_inlay_mat,
		"lantern_glow": lantern_glow_mat,
	}


func _build_wet_cobble_textures() -> Dictionary:
	var cobble_noise := FastNoiseLite.new()
	cobble_noise.seed = 419
	cobble_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	cobble_noise.frequency = 0.065
	cobble_noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	cobble_noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cobble_noise.cellular_jitter = 0.72

	var puddle_noise := FastNoiseLite.new()
	puddle_noise.seed = 907
	puddle_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	puddle_noise.frequency = 0.028
	puddle_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	puddle_noise.fractal_octaves = 3

	var bump_img := cobble_noise.get_seamless_image(256, 256, false, false, 0.15, true)
	var puddle_img := puddle_noise.get_seamless_image(256, 256, false, false, 0.15, true)

	var norm_img := bump_img.duplicate() as Image
	norm_img.bump_map_to_normal_map(2.2)
	norm_img.generate_mipmaps()

	bump_img.generate_mipmaps()
	puddle_img.generate_mipmaps()

	return {
		"albedo": ImageTexture.create_from_image(bump_img),
		"roughness": ImageTexture.create_from_image(puddle_img),
		"normal": ImageTexture.create_from_image(norm_img),
	}


func _build_stone_noise_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 1337
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4

	var img := noise.get_seamless_image(192, 192, false, false, 0.15, true)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_world_environment(root: Node3D) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.028, 0.033, 0.042)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.125, 0.15)
	env.ambient_light_energy = 0.50
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.tonemap_white = 1.25

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.11, 0.13, 0.16)
	env.fog_light_energy = 0.85
	env.fog_density = 0.022

	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.85
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 0.96

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	root.add_child(world_env)
	return world_env


func _build_shell(root: Node3D) -> void:
	var shell := Node3D.new()
	shell.name = "HallShell"
	root.add_child(shell)

	# Main wet slate cobblestone floor (Y = 0.0 top)
	_add_box(shell, Vector3(0.0, -0.2, 0.0), Vector3(24.8, 0.4, 32.8), _mats["floor"], true, "MainFloor")

	# Perimeter walls (X in [-12, 12], Z in [-16, 16], ceiling Y = 6.4)
	_add_box(shell, Vector3(-12.4, 3.2, 0.0), Vector3(0.8, 6.8, 32.8), _mats["stone"], true, "WestWall")
	_add_box(shell, Vector3(12.4, 3.2, 0.0), Vector3(0.8, 6.8, 32.8), _mats["stone"], true, "EastWall")
	_add_box(shell, Vector3(0.0, 3.2, 16.4), Vector3(24.8, 6.8, 0.8), _mats["stone"], true, "SouthWall")

	# North wall split around the 3.2m Exit Gate portal (X in [-1.6, 1.6])
	_add_box(shell, Vector3(-7.0, 3.2, -16.4), Vector3(10.8, 6.8, 0.8), _mats["stone"], true, "NorthWallWest")
	_add_box(shell, Vector3(7.0, 3.2, -16.4), Vector3(10.8, 6.8, 0.8), _mats["stone"], true, "NorthWallEast")
	_add_box(shell, Vector3(0.0, 5.425, -16.4), Vector3(3.6, 2.35, 0.8), _mats["stone"], true, "NorthWallLintel")

	# North Vault dark vestibule backing behind the Exit Gate
	_add_box(shell, Vector3(0.0, 0.225, -16.6), Vector3(4.8, 0.45, 2.4), _mats["floor"], true, "ExitVestibuleFloor")
	_add_box(shell, Vector3(0.0, 3.2, -17.6), Vector3(5.2, 6.8, 0.6), _mats["dark_stone"], true, "ExitVestibuleBackWall")

	# Ceiling & overhead vault ribs
	_add_box(shell, Vector3(0.0, CEILING_HEIGHT + 0.2, 0.0), Vector3(24.8, 0.4, 33.2), _mats["dark_stone"], true, "Ceiling")
	for rib_z: float in [10.5, 4.5, -1.5, -7.5, -13.5]:
		_add_box(shell, Vector3(0.0, CEILING_HEIGHT - 0.25, rib_z), Vector3(24.0, 0.5, 0.55), _mats["dark_stone"], false, "VaultRib")
		_add_box(shell, Vector3(0.0, CEILING_HEIGHT - 0.52, rib_z), Vector3(0.55, 0.14, 0.65), _mats["brass"], false, "RibKeystone")

	# Wainscot dado molding along east and west walls for architectural depth
	_add_box(shell, Vector3(-11.92, 0.55, 0.0), Vector3(0.18, 1.1, 31.8), _mats["dark_stone"], false, "WestDado")
	_add_box(shell, Vector3(11.92, 0.55, 0.0), Vector3(0.18, 1.1, 31.8), _mats["dark_stone"], false, "EastDado")

	# Raised North Assessment Dais (Z in [-16.0, -9.0], top Y = 0.45) + full-width 14-deg walkable ramp
	_add_box(shell, Vector3(0.0, DAIS_HEIGHT * 0.5, -12.5), Vector3(24.0, DAIS_HEIGHT, 7.0), _mats["floor"], true, "NorthDaisFloor")
	_add_ramp(shell, Vector3(0.0, 0.0, (RAMP_Z_START + RAMP_Z_END) * 0.5), Vector3(24.0, DAIS_HEIGHT, absf(RAMP_Z_END - RAMP_Z_START)), _mats["floor"], "NorthDaisRamp")

	# Stepped-look decorative stone tread ribs embedded flush along central ramp slope
	var ramp_run := absf(RAMP_Z_END - RAMP_Z_START)
	for step_i in range(1, 5):
		var frac := float(step_i) / 5.0
		var z_pos := lerpf(RAMP_Z_START, RAMP_Z_END, frac)
		var y_pos := DAIS_HEIGHT * frac
		_add_box(shell, Vector3(0.0, y_pos - 0.04, z_pos), Vector3(6.6, 0.06, 0.14), _mats["dark_stone"], false, "RampTread_%d" % step_i)

	# Flanking low stone balustrade dividers atop the dais rim
	for side: float in [-1.0, 1.0]:
		_add_box(shell, Vector3(side * 4.3, DAIS_HEIGHT + 0.48, -9.05), Vector3(0.55, 0.96, 0.7), _mats["dark_stone"], true, "DaisBalustrade")
		_add_box(shell, Vector3(side * 4.3, DAIS_HEIGHT + 1.0, -9.05), Vector3(0.65, 0.10, 0.8), _mats["brass"], false, "DaisBalustradeCap")

	# Memory-gold guide floor inlay strips leading along the nave and up toward the North Dais & Seal
	_build_gold_floor_inlays(shell)


func _build_gold_floor_inlays(parent: Node3D) -> void:
	var inlays := Node3D.new()
	inlays.name = "GoldFloorInlays"
	parent.add_child(inlays)

	# Central nave strip (broken into architectural bars)
	for z_seg: float in [8.5, 4.0, -0.5, -4.8]:
		_add_box(inlays, Vector3(-0.9, 0.008, z_seg), Vector3(0.055, 0.016, 3.2), _mats["gold_inlay"], false)
		_add_box(inlays, Vector3(0.9, 0.008, z_seg), Vector3(0.055, 0.016, 3.2), _mats["gold_inlay"], false)

	# Ramp inclined inlay strips matching the 14.036-deg ramp slope
	var ramp_len := Vector2(absf(RAMP_Z_END - RAMP_Z_START), DAIS_HEIGHT).length()
	var ramp_angle := atan2(DAIS_HEIGHT, absf(RAMP_Z_END - RAMP_Z_START))
	for x_off: float in [-0.9, 0.9]:
		var strip := _add_box(inlays, Vector3(x_off, DAIS_HEIGHT * 0.5 + 0.008, (RAMP_Z_START + RAMP_Z_END) * 0.5), Vector3(0.055, 0.016, ramp_len), _mats["gold_inlay"], false)
		strip.rotation.x = ramp_angle

	# Dais strips guiding to Exit Gate & branching to the Assessor Seal
	_add_box(inlays, Vector3(-0.9, DAIS_HEIGHT + 0.008, -11.9), Vector3(0.055, 0.016, 5.2), _mats["gold_inlay"], false)
	_add_box(inlays, Vector3(0.9, DAIS_HEIGHT + 0.008, -11.9), Vector3(0.055, 0.016, 5.2), _mats["gold_inlay"], false)
	_add_box(inlays, Vector3(-1.65, DAIS_HEIGHT + 0.008, -12.6), Vector3(1.4, 0.016, 0.055), _mats["gold_inlay"], false)


func _build_south_sanctuary(root: Node3D, lights: Array[Light3D]) -> void:
	var sanctuary := Node3D.new()
	sanctuary.name = "SouthSanctuaryThreshold"
	root.add_child(sanctuary)

	var z_line := 11.4
	# Central archway piers leaving a 2.8m clear doorway (X in [-1.4, 1.4])
	for side: float in [-1.0, 1.0]:
		var px: float = float(side) * 1.8
		_add_box(sanctuary, Vector3(px, 1.9, z_line), Vector3(0.8, 3.8, 0.8), _mats["stone"], true, "ThresholdPier")
		_add_box(sanctuary, Vector3(px, 0.16, z_line), Vector3(0.96, 0.32, 0.96), _mats["dark_stone"], false)
		_add_box(sanctuary, Vector3(px, 3.86, z_line), Vector3(0.94, 0.18, 0.94), _mats["brass"], false)

	# Portal lintel above the doorway (Y in [3.45, 4.45] leaving 3.45m clearance)
	_add_box(sanctuary, Vector3(0.0, 4.05, z_line), Vector3(4.4, 1.2, 0.82), _mats["stone"], true, "ThresholdLintel")
	_add_box(sanctuary, Vector3(0.0, 4.9, z_line), Vector3(4.6, 0.5, 0.9), _mats["dark_stone"], false)

	# Flanking stone dwarf walls + wrought-iron security grilles (X from 2.2 out to 12.0)
	for side: float in [-1.0, 1.0]:
		var span_center: float = float(side) * 7.1
		var span_width := 9.8
		_add_box(sanctuary, Vector3(span_center, 0.42, z_line), Vector3(span_width, 0.84, 0.46), _mats["dark_stone"], true, "ThresholdDwarfWall")
		_add_box(sanctuary, Vector3(span_center, 3.55, z_line), Vector3(span_width, 0.22, 0.32), _mats["iron"], true, "ThresholdGrilleTop")
		_add_box(sanctuary, Vector3(span_center, 2.2, z_line), Vector3(span_width, 2.6, 0.18), _mats["glass"], true, "ThresholdGrilleBarrier")
		for idx in range(13):
			var bar_x: float = float(side) * (2.55 + float(idx) * 0.74)
			_add_cylinder(sanctuary, Vector3(bar_x, 2.18, z_line), 0.025, 0.025, 2.7, _mats["iron"], false)

	# Warm Threshold lantern overhead inside the sanctuary alcove
	_add_lantern(sanctuary, Vector3(0.0, 3.25, 12.7), true, lights, "ThresholdLanternLight", 2.0, 8.6, Color(1.0, 0.66, 0.28))


func _build_columns_and_banners(root: Node3D, lights: Array[Light3D]) -> void:
	var nave := Node3D.new()
	nave.name = "NaveColumns"
	root.add_child(nave)

	var col_zs: Array[float] = [7.5, 1.5, -4.5]
	for z_pos: float in col_zs:
		for side: float in [-1.0, 1.0]:
			var x_pos: float = float(side) * 3.9
			# Solid 5.95m column blocks both movement and Auditor sight-rays
			_add_box(nave, Vector3(x_pos, 2.975, z_pos), Vector3(0.90, 5.95, 0.90), _mats["stone"], true, "NavePillar")
			_add_box(nave, Vector3(x_pos, 0.22, z_pos), Vector3(1.16, 0.44, 1.16), _mats["dark_stone"], false)
			_add_box(nave, Vector3(x_pos, 5.65, z_pos), Vector3(1.12, 0.22, 1.12), _mats["brass"], false)
			_add_box(nave, Vector3(x_pos, 5.84, z_pos), Vector3(1.24, 0.16, 1.24), _mats["dark_stone"], false)

			# Street-style hanging iron lantern on nave-facing side
			var bracket_x: float = x_pos - float(side) * 0.62
			_add_box(nave, Vector3(x_pos - side * 0.45, 3.72, z_pos), Vector3(0.60, 0.06, 0.06), _mats["iron"], false)
			var use_light: bool = (side < 0.0 and is_equal_approx(z_pos, 7.5)) or (side > 0.0 and is_equal_approx(z_pos, 1.5))
			var light_name := "NaveLanternWestLight" if side < 0.0 else "NaveLanternEastLight"
			_add_lantern(
				nave,
				Vector3(bracket_x, 3.38, z_pos),
				use_light,
				lights,
				light_name,
				2.25,
				10.0,
				Color(1.0, 0.58, 0.20)
			)

			# Drooping ledger-paper banners hung high overhead
			_add_box(nave, Vector3(x_pos + side * 0.68, 4.65, z_pos), Vector3(0.85, 0.04, 0.04), _mats["iron"], false)
			_add_parchment_strip(nave, Vector3(x_pos + side * 0.82, 4.10, z_pos - 0.14), 0.24, 1.15, 0.08 * side, 0.05)
			_add_parchment_strip(nave, Vector3(x_pos + side * 0.62, 4.22, z_pos + 0.15), 0.20, 0.92, -0.12 * side, -0.04)


func _build_dahl_stall(root: Node3D, lights: Array[Light3D]) -> Dictionary:
	var stall := Node3D.new()
	stall.name = "DahlAssessmentStall"
	root.add_child(stall)

	# Heavy dark-timber counter (top Y = 1.05, open aisle on east X > -6.35, open behind X = -7.15..-9.4)
	_add_box(stall, Vector3(-6.75, 0.99, 1.5), Vector3(0.84, 0.12, 3.84), _mats["wood"], false, "Dahl_StallCounterTop")
	_add_box(stall, Vector3(-6.75, 0.465, 1.5), Vector3(0.74, 0.93, 3.72), _mats["wood"], true, "Dahl_StallCounter")
	_add_box(stall, Vector3(-6.34, 0.12, 1.5), Vector3(0.08, 0.24, 3.76), _mats["iron"], false, "Dahl_StallBase")

	# Tattered ledger parchment strips draped over counter front
	_add_parchment_strip(stall, Vector3(-6.32, 0.82, 0.52), 0.34, 0.44, PI * 0.5, 0.06)
	_add_parchment_strip(stall, Vector3(-6.32, 0.78, 1.72), 0.28, 0.50, PI * 0.5, -0.05)
	_add_parchment_strip(stall, Vector3(-6.32, 0.84, 2.75), 0.24, 0.38, PI * 0.5, 0.04)

	# Countertop ledger bundles & brass-strapped lockbox
	_add_ledger_stack(stall, Vector3(-6.72, 1.05, 0.45), 0.18, 3)
	_add_ledger_stack(stall, Vector3(-6.78, 1.05, 2.85), -0.24, 2)
	_add_box(stall, Vector3(-6.74, 1.19, 2.22), Vector3(0.36, 0.28, 0.52), _mats["wood"], false, "CounterLockbox")
	_add_box(stall, Vector3(-6.74, 1.19, 2.22), Vector3(0.375, 0.06, 0.535), _mats["brass"], false)
	_add_box(stall, Vector3(-6.55, 1.24, 2.22), Vector3(0.04, 0.09, 0.12), _mats["brass"], false)

	# 4 corner brass canopy pillars positioned strictly outside nave-to-Dahl sightline
	for px: float in [-6.62, -9.45]:
		for pz: float in [-0.28, 3.28]:
			_add_cylinder(stall, Vector3(px, 1.38, pz), 0.055, 0.065, 2.76, _mats["brass"], true, "DahlCanopyPillar")

	# Overhead sloped timber canopy & dangling tattered parchment trim
	var roof := _add_box(stall, Vector3(-8.05, 2.78, 1.5), Vector3(3.35, 0.12, 4.10), _mats["wood"], true, "DahlCanopyRoof")
	roof.rotation.z = -0.10
	_add_box(stall, Vector3(-6.45, 2.52, 1.5), Vector3(0.08, 0.16, 4.02), _mats["iron"], false)
	for strip_z: float in [-0.15, 0.65, 1.45, 2.25, 3.05]:
		_add_parchment_strip(stall, Vector3(-6.43, 2.26, strip_z), 0.22, 0.46, PI * 0.5, 0.12)

	# Tall archive backboard & shelves behind Dahl (X = -9.85..-11.6)
	_add_box(stall, Vector3(-10.15, 2.0, 1.5), Vector3(0.35, 4.0, 4.4), _mats["dark_stone"], true, "DahlBackboard")
	_add_box(stall, Vector3(-11.0, 1.8, -0.55), Vector3(1.8, 3.6, 0.35), _mats["stone"], true, "DahlSideWallNorth")
	_add_box(stall, Vector3(-11.0, 1.8, 3.55), Vector3(1.8, 3.6, 0.35), _mats["stone"], true, "DahlSideWallSouth")

	for shelf_y: float in [0.85, 1.65, 2.45, 3.20]:
		_add_box(stall, Vector3(-9.75, shelf_y, 1.5), Vector3(0.56, 0.06, 4.05), _mats["wood"], true, "DahlShelf")
		_add_ledger_stack(stall, Vector3(-9.72, shelf_y + 0.03, -0.05), 0.06, 3)
		_add_ledger_stack(stall, Vector3(-9.72, shelf_y + 0.03, 0.85), -0.12, 2)
		_add_ledger_stack(stall, Vector3(-9.72, shelf_y + 0.03, 2.15), 0.14, 3)
		_add_ledger_stack(stall, Vector3(-9.72, shelf_y + 0.03, 3.02), -0.08, 2)

	# 3 smoked-glass display cases on Dahl's backboard
	for i in range(3):
		var cz := 0.25 + float(i) * 1.25
		_add_box(stall, Vector3(-9.52, 2.02, cz), Vector3(0.28, 0.66, 0.62), _mats["glass"], false, "Dahl_MemoryCase_%d" % i)
		_add_box(stall, Vector3(-9.52, 1.67, cz), Vector3(0.32, 0.05, 0.66), _mats["brass"], false)
		_add_box(stall, Vector3(-9.52, 2.37, cz), Vector3(0.32, 0.05, 0.66), _mats["brass"], false)
		_add_cylinder(stall, Vector3(-9.54, 1.98, cz), 0.035, 0.035, 0.26, _mats["gold_inlay"], false, "Dahl_MemoryGlow_%d" % i)

	# Dahl NPC behind counter on open stone floor (Y = 0.0)
	var dahl := Node3D.new()
	dahl.name = "Dahl"
	dahl.position = Vector3(-7.8, 0.0, 1.5)
	root.add_child(dahl)

	var dahl_sprite := _add_cutout_sprite(dahl, DAHL_TEX_PATH, 1.80, 0.90, "DahlSprite")

	var dahl_body := StaticBody3D.new()
	dahl_body.name = "DahlColliderBody"
	dahl.add_child(dahl_body)
	var dahl_col := CollisionShape3D.new()
	var dahl_shape := CapsuleShape3D.new()
	dahl_shape.radius = 0.34
	dahl_shape.height = 1.75
	dahl_col.shape = dahl_shape
	dahl_col.position = Vector3(0.0, 0.875, 0.0)
	dahl_body.add_child(dahl_col)

	# Memory Capsule on Dahl's countertop + helical filament + golden tether thread to Dahl's chest
	var memory_data := _build_memory_capsule(root, Vector3(-6.75, 1.05, 1.25), Vector3(-7.70, 1.32, 1.48), lights)

	return {
		"dahl": dahl,
		"dahl_sprite": dahl_sprite,
		"memory": memory_data["memory"],
		"memory_light": memory_data["light"],
	}


func _build_memory_capsule(root: Node3D, world_pos: Vector3, dahl_chest_world: Vector3, lights: Array[Light3D]) -> Dictionary:
	var memory := Node3D.new()
	memory.name = "MemoryCapsule"
	memory.position = world_pos
	root.add_child(memory)

	# Brass pedestal & top cap
	_add_cylinder(memory, Vector3(0.0, 0.03, 0.0), 0.125, 0.145, 0.06, _mats["brass"], false, "CapsuleBase")
	_add_cylinder(memory, Vector3(0.0, 0.36, 0.0), 0.11, 0.13, 0.05, _mats["brass"], false, "CapsuleCap")
	_add_cylinder(memory, Vector3(0.0, 0.41, 0.0), 0.025, 0.04, 0.06, _mats["brass"], false, "CapsuleFinial")

	# Smoked glass chamber + 4 thin brass cage ribs
	_add_cylinder(memory, Vector3(0.0, 0.195, 0.0), 0.105, 0.105, 0.27, _mats["glass"], false, "CapsuleGlass")
	for idx in range(4):
		var ang := float(idx) * PI * 0.5 + PI * 0.25
		_add_cylinder(memory, Vector3(cos(ang) * 0.112, 0.195, sin(ang) * 0.112), 0.008, 0.008, 0.29, _mats["brass"], false)

	# Coiled golden helical filament mesh inside the glass
	var coil_points := PackedVector3Array()
	var coil_steps := 36
	for s in range(coil_steps + 1):
		var t := float(s) / float(coil_steps)
		var theta := t * TAU * 2.5
		var rad := lerpf(0.052, 0.024, t)
		coil_points.append(Vector3(cos(theta) * rad, 0.08 + t * 0.22, sin(theta) * rad))

	var coil_mesh := MeshInstance3D.new()
	coil_mesh.name = "MemoryFilamentCoil"
	coil_mesh.mesh = _build_tube_along_points(coil_points, 0.0085, 7)
	coil_mesh.material_override = _mats["gold"]
	memory.add_child(coil_mesh)

	# Glowing central ember core
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.024
	sphere.height = 0.048
	core.mesh = sphere
	core.material_override = _mats["gold"]
	core.position = Vector3(0.0, 0.30, 0.0)
	memory.add_child(core)

	# Luminous tether thread curving from capsule toward Dahl's chest
	var chest_local := dahl_chest_world - world_pos
	var tether_points := PackedVector3Array()
	var tether_steps := 20
	for s in range(tether_steps + 1):
		var t := float(s) / float(tether_steps)
		var p0 := Vector3(-0.04, 0.18, 0.0)
		var p1 := Vector3(chest_local.x * 0.42, 0.03, chest_local.z * 0.35)
		var p2 := chest_local
		var q := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		tether_points.append(q)

	var tether_mesh := MeshInstance3D.new()
	tether_mesh.name = "MemoryTetherThread"
	tether_mesh.mesh = _build_tube_along_points(tether_points, 0.006, 6)
	tether_mesh.material_override = _mats["gold"]
	memory.add_child(tether_mesh)

	var light := OmniLight3D.new()
	light.name = "MemoryLight"
	light.position = Vector3(0.0, 0.24, 0.0)
	light.light_color = Color(1.0, 0.62, 0.16)
	light.light_energy = 1.85
	light.omni_range = 4.8
	light.omni_attenuation = 1.3
	memory.add_child(light)
	lights.append(light)

	return {"memory": memory, "light": light}


func _build_west_awning_nook(root: Node3D) -> Area3D:
	var nook := Node3D.new()
	nook.name = "WestAwningNook"
	root.add_child(nook)

	# Timber posts & sloped tattered awning roof (X = -8.3..-12.0, Z = 5.9..8.9)
	_add_cylinder(nook, Vector3(-8.35, 1.24, 6.0), 0.08, 0.09, 2.48, _mats["wood"], true, "AwningPostNorth")
	_add_cylinder(nook, Vector3(-8.35, 1.24, 8.8), 0.08, 0.09, 2.48, _mats["wood"], true, "AwningPostSouth")
	var awning := _add_box(nook, Vector3(-10.1, 2.48, 7.4), Vector3(3.8, 0.10, 3.3), _mats["cloth"], true, "AwningRoof")
	awning.rotation.z = -0.16
	for z_flap: float in [6.3, 7.1, 7.9, 8.6]:
		_add_parchment_strip(nook, Vector3(-8.3, 2.04, z_flap), 0.28, 0.44, PI * 0.5, 0.14)

	# >= 2.0m tall solid sightline-blocking crate stacks & side baffle panels
	_add_box(nook, Vector3(-10.1, 1.125, 5.9), Vector3(3.6, 2.25, 0.28), _mats["wood"], true, "AwningNorthBaffle")
	_add_box(nook, Vector3(-8.4, 0.55, 8.65), Vector3(1.15, 1.1, 1.15), _mats["wood"], true, "CrateBaseSouth")
	_add_box(nook, Vector3(-8.45, 1.55, 8.68), Vector3(0.95, 0.92, 0.95), _mats["wood"], true, "CrateTopSouth")
	_add_cylinder(nook, Vector3(-9.7, 0.48, 9.05), 0.36, 0.38, 0.96, _mats["wood"], true, "NookBarrel")
	_add_cylinder(nook, Vector3(-9.7, 0.72, 9.05), 0.39, 0.39, 0.06, _mats["iron"], false)

	return _add_trigger_area(
		nook,
		"HidingSpot_WestCanopy",
		Vector3(-9.9, 1.3, 7.4),
		Vector3(2.4, 2.6, 2.2)
	)


func _build_east_archive_bay(root: Node3D) -> Area3D:
	var bay := Node3D.new()
	bay.name = "EastLedgerArchiveBay"
	root.add_child(bay)

	# Two parallel open-aisle tall ledger racks (all passages >= 2.0m wide)
	_build_archive_rack(bay, Vector3(6.85, 0.0, 1.7), 7.0, "ArchiveRackWest")
	_build_archive_rack(bay, Vector3(9.65, 0.0, 2.7), 5.0, "ArchiveRackEast")

	# East hiding recess baffles (>= 2.2m tall solid cover blocking nave & north sightlines)
	_add_box(bay, Vector3(10.85, 1.3, -2.55), Vector3(2.3, 2.6, 0.28), _mats["iron"], true, "EastRecessNorthBaffle")
	_add_box(bay, Vector3(9.85, 1.3, -2.05), Vector3(0.24, 2.6, 1.15), _mats["glass"], true, "EastRecessWestLip")
	_add_box(bay, Vector3(10.85, 1.3, -0.25), Vector3(2.3, 2.6, 0.26), _mats["wood"], true, "EastRecessSouthBaffle")

	return _add_trigger_area(
		bay,
		"HidingSpot_EastArchive",
		Vector3(10.85, 1.3, -1.4),
		Vector3(1.9, 2.6, 1.9)
	)


func _build_archive_rack(parent: Node3D, base_pos: Vector3, length_z: float, rack_name: String) -> void:
	var rack := Node3D.new()
	rack.name = rack_name
	rack.position = base_pos
	parent.add_child(rack)

	# Solid central collider (>= 1.9m tall so stealth behind racks genuinely blocks Auditor sight)
	_add_box(rack, Vector3(0.0, 1.5, 0.0), Vector3(0.68, 3.0, length_z), _mats["wood"], true, "%sBody" % rack_name)
	_add_box(rack, Vector3(0.0, 3.04, 0.0), Vector3(0.76, 0.08, length_z + 0.08), _mats["iron"], false)

	var post_count := maxi(2, int(round(length_z / 1.7)) + 1)
	for i in range(post_count):
		var pz := lerpf(-length_z * 0.48, length_z * 0.48, float(i) / float(post_count - 1))
		for sx: float in [-0.35, 0.35]:
			_add_box(rack, Vector3(sx, 1.52, pz), Vector3(0.08, 3.04, 0.08), _mats["iron"], false)

	for shelf_y: float in [0.75, 1.50, 2.25]:
		_add_box(rack, Vector3(0.0, shelf_y, 0.0), Vector3(0.76, 0.06, length_z + 0.04), _mats["iron"], false)
		var stack_count := int(length_z / 1.1)
		for s in range(stack_count):
			var sz := lerpf(-length_z * 0.40, length_z * 0.40, float(s) / maxf(1.0, float(stack_count - 1)))
			_add_ledger_stack(rack, Vector3(-0.08, shelf_y + 0.03, sz), _rng.randf_range(-0.22, 0.22), 2 + (s % 2))
			if (s + int(shelf_y * 10.0)) % 3 == 0:
				_add_parchment_strip(rack, Vector3(-0.39, shelf_y - 0.25, sz + 0.14), 0.18, 0.48, PI * 0.5, 0.06)


func _build_north_dais_landmarks(root: Node3D, lights: Array[Light3D]) -> Dictionary:
	var north := Node3D.new()
	north.name = "NorthDaisLandmarks"
	root.add_child(north)

	# Grand Stone Archway framing the North Vault & Auditor silhouette (X = 0, Z = -10.8)
	_build_grand_arch(north, Vector3(0.0, DAIS_HEIGHT, -10.8))

	# North-West smoked-glass & brass rail L-baffle (hiding spot #3, >= 2.2m tall solid blocker)
	_add_box(north, Vector3(-6.35, DAIS_HEIGHT + 1.15, -10.4), Vector3(0.22, 2.3, 2.3), _mats["glass"], true, "NWBaffleEast")
	_add_box(north, Vector3(-6.35, DAIS_HEIGHT + 0.48, -10.4), Vector3(0.25, 0.96, 2.32), _mats["iron"], false)
	_add_box(north, Vector3(-6.35, DAIS_HEIGHT + 2.32, -10.4), Vector3(0.28, 0.08, 2.38), _mats["brass"], false)
	_add_box(north, Vector3(-7.65, DAIS_HEIGHT + 1.15, -9.25), Vector3(2.4, 2.3, 0.22), _mats["glass"], true, "NWBaffleSouth")
	_add_box(north, Vector3(-7.65, DAIS_HEIGHT + 0.48, -9.25), Vector3(2.42, 0.96, 0.25), _mats["iron"], false)
	_add_box(north, Vector3(-7.65, DAIS_HEIGHT + 2.32, -9.25), Vector3(2.48, 0.08, 0.28), _mats["brass"], false)

	var hiding_nw := _add_trigger_area(
		north,
		"HidingSpot_NorthWestBaffle",
		Vector3(-7.8, DAIS_HEIGHT + 1.3, -10.5),
		Vector3(2.4, 2.6, 2.0)
	)

	# Assessor Seal Pedestal (-2.4, DAIS_HEIGHT, -12.6)
	var seal_data := _build_assessor_seal(north, Vector3(-2.4, DAIS_HEIGHT, -12.6), lights)

	# Heavy double-leaf iron/charred-oak Exit Gate (0.0, DAIS_HEIGHT, -15.0)
	var exit_data := _build_exit_gate(north, Vector3(0.0, DAIS_HEIGHT, -15.0))

	# Cold vault spotlight from above the north portal casting crisp dread shadows south across the dais
	var vault_spot := SpotLight3D.new()
	vault_spot.name = "NorthVaultColdLight"
	vault_spot.position = Vector3(0.0, 5.5, -14.1)
	vault_spot.light_color = Color(0.58, 0.68, 0.78)
	vault_spot.light_energy = 3.2
	vault_spot.spot_range = 19.0
	vault_spot.spot_angle = 52.0
	vault_spot.spot_attenuation = 1.05
	vault_spot.shadow_enabled = true
	north.add_child(vault_spot)
	vault_spot.look_at(Vector3(0.0, DAIS_HEIGHT, -8.0), Vector3.UP)
	lights.append(vault_spot)

	return {
		"seal": seal_data["seal"],
		"seal_light": seal_data["light"],
		"exit": exit_data["exit"],
		"exit_collider": exit_data["collider"],
		"exit_area": exit_data["area"],
		"hiding_nw": hiding_nw,
	}


func _build_grand_arch(parent: Node3D, base_pos: Vector3) -> void:
	var arch := Node3D.new()
	arch.name = "GrandStoneArch"
	arch.position = base_pos
	parent.add_child(arch)

	for side: float in [-1.0, 1.0]:
		var px: float = float(side) * 3.6
		_add_box(arch, Vector3(px, 2.8, 0.0), Vector3(1.1, 5.6, 1.1), _mats["stone"], true, "ArchPier")
		_add_box(arch, Vector3(px, 0.22, 0.0), Vector3(1.36, 0.44, 1.36), _mats["dark_stone"], false)
		_add_box(arch, Vector3(px, 3.32, 0.0), Vector3(1.26, 0.16, 1.26), _mats["brass"], false)

	# Segmented stone arch ring spanning 6.1m clear central opening
	var radius := 3.15
	var segments := 9
	for i in range(segments):
		var frac := float(i) / float(segments - 1)
		var theta := lerpf(0.08, PI - 0.08, frac)
		var ax := cos(theta) * radius
		var ay := 3.35 + sin(theta) * 1.95
		var voussoir := _add_box(arch, Vector3(ax, ay, 0.0), Vector3(0.95, 0.72, 1.14), _mats["dark_stone"], false, "ArchVoussoir_%d" % i)
		voussoir.rotation.z = theta - PI * 0.5

	# Overhead solid spandrel beam above the arch crown
	_add_box(arch, Vector3(0.0, 5.55, 0.0), Vector3(8.3, 0.9, 1.05), _mats["stone"], true, "ArchCrownSpandrel")


func _build_assessor_seal(parent: Node3D, world_pos: Vector3, lights: Array[Light3D]) -> Dictionary:
	var seal := Node3D.new()
	seal.name = "AssessorSeal"
	seal.position = world_pos
	parent.add_child(seal)

	_add_box(seal, Vector3(0.0, 0.62, 0.0), Vector3(0.76, 1.24, 0.76), _mats["dark_stone"], true, "SealPedestal")
	_add_box(seal, Vector3(0.0, 0.12, 0.0), Vector3(0.94, 0.24, 0.94), _mats["stone"], false)
	_add_box(seal, Vector3(0.0, 1.28, 0.0), Vector3(0.84, 0.10, 0.84), _mats["brass"], false)

	# Vertical seal lock housing & aged brass bezel ring
	_add_box(seal, Vector3(0.0, 1.56, 0.0), Vector3(0.56, 0.56, 0.24), _mats["iron"], true, "SealHousing")

	var bezel := MeshInstance3D.new()
	bezel.name = "SealBrassBezel"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.23
	torus.rings = 24
	torus.ring_segments = 12
	bezel.mesh = torus
	bezel.material_override = _mats["brass"]
	bezel.position = Vector3(0.0, 1.56, 0.13)
	bezel.rotation.x = PI * 0.5
	seal.add_child(bezel)

	# Glowing memory-gold slit & horizontal lock bar
	_add_box(seal, Vector3(0.0, 1.56, 0.145), Vector3(0.048, 0.34, 0.045), _mats["gold"], false, "Hall_SealMemorySlit")
	_add_box(seal, Vector3(0.0, 1.42, 0.16), Vector3(0.66, 0.07, 0.08), _mats["iron"], false, "LockBar")
	_add_cylinder(seal, Vector3(0.28, 1.42, 0.18), 0.045, 0.045, 0.12, _mats["brass"], false)

	var seal_light := OmniLight3D.new()
	seal_light.name = "SealLight"
	seal_light.position = Vector3(0.0, 1.56, 0.36)
	seal_light.light_color = Color(1.0, 0.56, 0.14)
	seal_light.light_energy = 1.25
	seal_light.omni_range = 3.5
	seal_light.omni_attenuation = 1.4
	seal.add_child(seal_light)
	lights.append(seal_light)

	return {"seal": seal, "light": seal_light}


func _build_exit_gate(parent: Node3D, world_pos: Vector3) -> Dictionary:
	var exit_node := Node3D.new()
	exit_node.name = "ExitGate"
	exit_node.position = world_pos
	parent.add_child(exit_node)

	# Gate stone jambs & heavy lintel
	for side: float in [-1.0, 1.0]:
		_add_box(exit_node, Vector3(side * 1.82, 1.9, 0.0), Vector3(0.46, 3.8, 0.65), _mats["dark_stone"], true, "ExitJamb")
	_add_box(exit_node, Vector3(0.0, 3.98, 0.0), Vector3(4.15, 0.44, 0.70), _mats["dark_stone"], true, "ExitLintel")

	# Double-leaf heavy charred-oak & iron doors pivoted at outer jamb hinges
	for side: float in [-1.0, 1.0]:
		var leaf_name := "LeftLeaf" if side < 0.0 else "RightLeaf"
		var leaf := Node3D.new()
		leaf.name = leaf_name
		leaf.position = Vector3(side * 1.56, 0.0, 0.0)
		exit_node.add_child(leaf)

		var leaf_offset_x := -side * 0.78
		_add_box(leaf, Vector3(leaf_offset_x, 1.88, 0.0), Vector3(1.54, 3.74, 0.22), _mats["wood"], false)
		for strap_y: float in [0.55, 1.85, 3.15]:
			_add_box(leaf, Vector3(leaf_offset_x, strap_y, 0.0), Vector3(1.56, 0.14, 0.25), _mats["iron"], false)
		_add_cylinder(leaf, Vector3(-side * 1.33, 1.38, 0.14), 0.075, 0.075, 0.04, _mats["brass"], false)

	# Single StaticBody3D + CollisionShape3D so main.gd can disable exit_collider on unlock
	var door_body := StaticBody3D.new()
	door_body.name = "ExitDoorBody"
	exit_node.add_child(door_body)

	var exit_collider := CollisionShape3D.new()
	exit_collider.name = "ExitCollider"
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(3.2, 3.8, 0.36)
	exit_collider.shape = box_shape
	exit_collider.position = Vector3(0.0, 1.9, 0.0)
	door_body.add_child(exit_collider)

	var exit_area := _add_trigger_area(
		parent,
		"ExitTriggerArea",
		Vector3(0.0, DAIS_HEIGHT + 1.4, -15.2),
		Vector3(3.0, 2.8, 0.8)
	)

	return {
		"exit": exit_node,
		"collider": exit_collider,
		"area": exit_area,
	}


func _build_auditor(root: Node3D, lights: Array[Light3D]) -> Dictionary:
	var auditor_spawn := Vector3(5.8, 0.0, -4.0)

	var auditor := CharacterBody3D.new()
	auditor.name = "Auditor"
	auditor.position = auditor_spawn
	auditor.collision_layer = 4
	auditor.collision_mask = 1
	auditor.floor_max_angle = deg_to_rad(46.0)
	auditor.floor_snap_length = 0.22
	root.add_child(auditor)

	var col := CollisionShape3D.new()
	col.name = "AuditorCollider"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 2.45
	col.shape = cap
	col.position = Vector3(0.0, 1.225, 0.0)
	auditor.add_child(col)

	var sprite := _add_cutout_sprite(auditor, AUDITOR_TEX_PATH, 2.68, 1.33, "AuditorSprite")

	var rim := OmniLight3D.new()
	rim.name = "AuditorRimLight"
	rim.position = Vector3(0.0, 1.65, 0.0)
	rim.light_color = Color(0.62, 0.70, 0.78)
	rim.light_energy = 0.75
	rim.omni_range = 4.2
	rim.omni_attenuation = 1.6
	auditor.add_child(rim)
	lights.append(rim)

	return {
		"auditor": auditor,
		"auditor_sprite": sprite,
		"spawn": auditor_spawn,
	}


func _add_cutout_sprite(parent: Node3D, res_path: String, target_height: float, center_y: float, node_name: String) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = node_name
	sprite.texture = _load_texture(res_path)
	sprite.centered = true
	sprite.pixel_size = target_height / 1536.0
	sprite.position = Vector3(0.0, center_y, 0.0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.4
	sprite.double_sided = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sprite)
	return sprite


func _load_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	push_warning("FearEnvironment: could not load texture '%s'." % res_path)
	return null


func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = true, node_name: String = "") -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	if not node_name.is_empty():
		mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

	if with_collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		mesh_inst.add_child(body)

	return mesh_inst


func _add_cylinder(parent: Node3D, pos: Vector3, top_r: float, bottom_r: float, height: float, mat: Material, with_collision: bool = false, node_name: String = "") -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	if not node_name.is_empty():
		mesh_inst.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = 14
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

	if with_collision:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bottom_r)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		mesh_inst.add_child(body)

	return mesh_inst


func _add_ramp(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, node_name: String = "") -> StaticBody3D:
	var hw := size.x * 0.5
	var hd := size.z * 0.5
	var h := size.y
	var b := -0.4

	# Wedge prism sloping cleanly upward toward -Z
	var sbl := Vector3(-hw, b, hd)
	var sbr := Vector3(hw, b, hd)
	var stl := Vector3(-hw, 0.0, hd)
	var str_v := Vector3(hw, 0.0, hd)
	var nbl := Vector3(-hw, b, -hd)
	var nbr := Vector3(hw, b, -hd)
	var ntl := Vector3(-hw, h, -hd)
	var ntr := Vector3(hw, h, -hd)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_quad := func(a: Vector3, b_v: Vector3, c: Vector3, d: Vector3) -> void:
		st.add_vertex(a)
		st.add_vertex(b_v)
		st.add_vertex(c)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(d)

	# Clockwise outward faces in Godot 4
	add_quad.call(stl, str_v, ntr, ntl)   # Top ramp slope
	add_quad.call(sbr, sbl, nbl, nbr)     # Bottom
	add_quad.call(sbl, sbr, str_v, stl)   # South face
	add_quad.call(nbr, nbl, ntl, ntr)     # North face
	add_quad.call(nbl, sbl, stl, ntl)     # West face
	add_quad.call(sbr, nbr, ntr, str_v)   # East face
	st.generate_normals()

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name if not node_name.is_empty() else "RampMesh"
	mesh_inst.mesh = st.commit()
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

	var body := StaticBody3D.new()
	body.name = "%sBody" % mesh_inst.name
	var col := CollisionShape3D.new()
	var convex := ConvexPolygonShape3D.new()
	convex.set_points(PackedVector3Array([sbl, sbr, stl, str_v, nbl, nbr, ntl, ntr]))
	col.shape = convex
	body.add_child(col)
	mesh_inst.add_child(body)
	return body


func _add_trigger_area(parent: Node3D, node_name: String, pos: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.name = node_name
	area.position = pos
	area.monitoring = true
	area.monitorable = true
	parent.add_child(area)

	var col := CollisionShape3D.new()
	col.name = "%sCollider" % node_name
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	return area


func _add_lantern(parent: Node3D, pos: Vector3, with_light: bool, lights: Array[Light3D], light_name: String, energy: float, light_range: float, color: Color) -> void:
	var lantern := Node3D.new()
	lantern.position = pos
	parent.add_child(lantern)

	_add_cylinder(lantern, Vector3(0.0, 0.25, 0.0), 0.015, 0.015, 0.26, _mats["iron"], false)
	_add_cylinder(lantern, Vector3(0.0, 0.13, 0.0), 0.04, 0.15, 0.07, _mats["iron"], false)
	_add_cylinder(lantern, Vector3(0.0, -0.02, 0.0), 0.105, 0.085, 0.22, _mats["lantern_glow"], false)
	_add_cylinder(lantern, Vector3(0.0, -0.15, 0.0), 0.11, 0.06, 0.06, _mats["iron"], false)

	if with_light:
		var light := OmniLight3D.new()
		light.name = light_name
		light.position = Vector3(0.0, -0.04, 0.0)
		light.light_color = color
		light.light_energy = energy
		light.omni_range = light_range
		light.omni_attenuation = 1.25
		lantern.add_child(light)
		lights.append(light)


func _add_ledger_stack(parent: Node3D, base_pos: Vector3, yaw: float, levels: int) -> void:
	var stack := Node3D.new()
	stack.position = base_pos
	stack.rotation.y = yaw
	parent.add_child(stack)

	var cur_y := 0.0
	for i in range(levels):
		var thickness := 0.055 + float(i % 2) * 0.015
		var bw := 0.30 - float(i) * 0.02
		var bd := 0.38 - float(i) * 0.025
		var book := _add_box(stack, Vector3(0.0, cur_y + thickness * 0.5, 0.0), Vector3(bw, thickness, bd), _mats["book"], false)
		book.rotation.y = float(i) * 0.14 - 0.10
		_add_box(stack, Vector3(0.0, cur_y + thickness * 0.5, 0.0), Vector3(bw * 0.92, thickness * 0.72, bd * 0.94), _mats["parchment"], false)
		cur_y += thickness


func _add_parchment_strip(parent: Node3D, pos: Vector3, width: float, length: float, yaw: float, tilt_x: float) -> void:
	var strip := _add_box(parent, pos, Vector3(width, length, 0.008), _mats["parchment"], false)
	strip.rotation = Vector3(tilt_x, yaw, 0.0)


func _build_tube_along_points(points: PackedVector3Array, radius: float, radial_steps: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if points.size() < 2:
		return st.commit()

	var rings: Array[PackedVector3Array] = []
	for i in range(points.size()):
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP
		var ref := Vector3.UP if absf(tangent.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
		var normal := tangent.cross(ref).normalized()
		var binormal := tangent.cross(normal).normalized()

		var ring := PackedVector3Array()
		for j in range(radial_steps):
			var angle := (float(j) / float(radial_steps)) * TAU
			var offset := (normal * cos(angle) + binormal * sin(angle)) * radius
			ring.append(points[i] + offset)
		rings.append(ring)

	for i in range(rings.size() - 1):
		var r0 := rings[i]
		var r1 := rings[i + 1]
		for j in range(radial_steps):
			var j_next := (j + 1) % radial_steps
			var a := r0[j]
			var b := r0[j_next]
			var c := r1[j_next]
			var d := r1[j]
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)

	st.generate_normals()
	return st.commit()
