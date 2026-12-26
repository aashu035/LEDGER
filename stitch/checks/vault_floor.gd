extends SceneTree
## Disposable render experiment. Freeze simulation, compare identical camera transforms.
## No scene/resource saves or player progression. Never use these views as gameplay proof.
const ROOM := "res://shift/field_trial.tscn"
const TILE := Vector3(1.204,0.026,1.204)
var tiles: Array[MeshInstance3D] = []
var batches: Array[MultiMeshInstance3D] = []
var chunks: Array[MultiMeshInstance3D] = []
var groups := {}
var failed := false

func _initialize():
	run.call_deferred()

func prepare(scene: Node3D):
	for part in scene.board.get_children():
		if part is MeshInstance3D and part.mesh is BoxMesh and part.mesh.size.is_equal_approx(TILE):
			tiles.append(part)
			var mat: Material = part.get_active_material(0)
			if not groups.has(mat): groups[mat] = []
			groups[mat].append(part)
	for mat in groups:
		var cells := {}
		for tile: MeshInstance3D in groups[mat]:
			# Five rows by three columns of cells, each covering three tiles per axis.
			var key := Vector2i(floori((tile.position.x/1.22+4.5)/3),floori((tile.position.z/1.22+8.5)/3))
			if not cells.has(key): cells[key] = []
			cells[key].append(tile)
		batches.append(make_batch(scene,mat,groups[mat]))
		for key in cells:
			chunks.append(make_batch(scene,mat,cells[key]))

func make_batch(scene: Node3D, mat: Material, group: Array) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.mesh = group[0].mesh
	data.instance_count = group.size()
	for i in group.size():
		data.set_instance_transform(i,group[i].transform)
	batch.multimesh = data
	batch.material_override = mat
	batch.hide()
	scene.board.add_child(batch)
	return batch

func draw_calls(kind: int) -> int:
	return root.get_render_info(kind,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)

func sample(view: String, variant: String, reference: Image = null) -> Image:
	# Wait for the next rendered frame and counter update.
	for i in 3: await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if picture == null or picture.is_empty():
		failed = true
		return null
	picture.convert(Image.FORMAT_RGB8)
	var draws := draw_calls(Viewport.RENDER_INFO_TYPE_VISIBLE)
	var stats := {"view":view,"variant":variant,"visible_draws":draws,
			"shadow_draws":draw_calls(Viewport.RENDER_INFO_TYPE_SHADOW),
			"visible_primitives":root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)}
	if draws == 0: failed = true
	if reference != null:
		if reference.get_size() != picture.get_size():
			failed = true
			return picture
		# Compare the lower 40 percent, where the floor occupies the view.
		var roi := Rect2i(0,int(picture.get_height()*0.6),picture.get_width(),int(picture.get_height()*0.4))
		var a := reference.get_region(roi).get_data()
		var b := picture.get_region(roi).get_data()
		var different := 0
		var total := 0
		for i in a.size():
			var error := absi(int(a[i])-int(b[i]))
			total += error
			if error > 2: different += 1
		stats["rgb_mae_8bit"] = float(total)/a.size()
		# A noisy reference or invisible fault invalidates the setup.
		# Never turn an experimental variant into a quality pass.
		if (variant == "missing" and different == 0) or (variant == "repeat" and different != 0):
			print("Unreliable control ",view," ",variant)
			failed = true
		stats["channels_over_2"] = different
		stats["channels_sampled"] = a.size()
	print("Floor sample ",JSON.stringify(stats))
	if OS.get_cmdline_user_args().has("--frames"):
		var target := "user://test_tmp/floor/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
		if picture.save_png(target+view+"-"+variant+".png") != OK: failed = true
	return picture

func compare(view: String):
	var baseline := await sample(view,"baseline")
	if baseline == null: return
	await sample(view,"repeat",baseline)
	var originals: Array[Mesh] = []
	for part in tiles:
		originals.append(part.mesh)
		part.mesh = groups[part.get_active_material(0)][0].mesh
	await sample(view,"shared",baseline)
	for i in tiles.size():
		tiles[i].mesh = originals[i]
		tiles[i].hide()
	for batch in batches: batch.show()
	await sample(view,"instanced",baseline)
	for batch in batches: batch.hide()
	for batch in chunks: batch.show()
	await sample(view,"chunked",baseline)
	for batch in chunks: batch.hide()
	# Intentional fault establishes whether the camera and metric see the tiles.
	await sample(view,"missing",baseline)
	for part in tiles: part.show()

func run():
	var service = root.get_node_or_null("LedgerService")
	var args := OS.get_cmdline_user_args()
	if not (args.has("--after-hours") and args.has("--ledger-test") and service and service.has_method("is_demo") and service.is_demo() and service.log_path.is_empty() and ResourceLoader.exists(ROOM) and DisplayServer.get_name() != "headless"):
		print("BLOCKED requires a graphical Field Trial run and both isolation flags")
		quit(2)
		return
	if change_scene_to_file(ROOM) != OK:
		quit(2)
		return
	await scene_changed
	var scene = current_scene
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0
	prepare(scene)
	if tiles.size() != 135 or groups.size() != 2 or chunks.size() != 30:
		print("BLOCKED different floor layout. Recheck before comparing.")
		quit(2)
		return
	print("Floor experiment ",RenderingServer.get_video_adapter_name()," ",root.size," ",tiles.size()," tiles")
	await compare("spawn")
	scene.lens.global_position = Vector3(-3.1,1.58,3.2)
	scene.lens.look_at(Vector3(2.0,0,-3.1))
	await compare("oblique")
	scene.lens.global_position = Vector3(0,1.58,-4.6)
	scene.lens.look_at(Vector3(0,0.4,-7.4))
	await compare("gate")
	Engine.time_scale = 1.0
	scene.foley.stop()
	await create_timer(0.2).timeout
	print("Floor controls valid ",not failed)
	quit(1 if failed else 0)
