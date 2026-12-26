extends SceneTree
## Disposable art inspection. Locks the pose and opens the grate for one view.
## Before is always on the left. Never present these frames as play evidence.
const VIEWS := {
	"spawn": [],
	"oblique": [Vector3(-3.1,1.58,3.2), Vector3(2.0,0,-3.1)],
	"gate": [Vector3(0,1.58,-4.6), Vector3(0,0.4,-7.4)],
	"close": [Vector3(0.15,1.55,2.55), Vector3(0,1.46,0)],
	"flank": [Vector3(2.8,1.58,0.65), Vector3(0,1.56,0)],
	"entry": [Vector3(1.2,1.58,2.9), Vector3(0,2.05,7.2)],
	"exit": [Vector3(0,1.58,-5.9), Vector3(0,1.6,-10.8)]
}
const DIR := "user://test_tmp/views/"
var failed := false

func _initialize():
	run.call_deferred()

func store(frame: Image, name: String, baseline: bool):
	var file := DIR + name + ".png"
	if baseline:
		if FileAccess.file_exists(file) or frame.save_png(file) != OK:
			push_error("Cannot write baseline. Use a fresh scratch directory.")
			failed = true
		return
	var old := Image.load_from_file(file)
	if old == null or old.get_size() != frame.get_size():
		push_error("Missing or mismatched baseline for " + name)
		failed = true
		return
	old.convert(Image.FORMAT_RGB8)
	frame.convert(Image.FORMAT_RGB8)
	var size := frame.get_size()
	var pair := Image.create_empty(size.x*2,size.y,false,Image.FORMAT_RGB8)
	var area := Rect2i(Vector2i.ZERO,size)
	pair.blit_rect(old,area,Vector2i.ZERO)
	pair.blit_rect(frame,area,Vector2i(size.x,0))
	if pair.save_png(DIR + name + "-pair.png") != OK:
		failed = true

func run():
	var service = root.get_node_or_null("LedgerService")
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("--before")
	if not (args.has("--after-hours") and args.has("--ledger-test") and service and service.is_demo() and service.log_path.is_empty() and DisplayServer.get_name() != "headless" and baseline != args.has("--after")):
		print("BLOCKED requires graphics, both isolation flags and either --before or --after")
		quit(2)
		return
	var target := ProjectSettings.globalize_path(DIR)
	if DirAccess.make_dir_recursive_absolute(target) != OK or change_scene_to_file("res://shift/field_trial.tscn") != OK:
		quit(2)
		return
	await scene_changed
	var scene = current_scene
	if not is_instance_valid(scene) or scene.get("fight") == null:
		quit(2)
		return
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0
	scene.fight.side = 1
	scene.sentinel.pose(scene.fight,0.0)
	print(target, " ", RenderingServer.get_video_adapter_name(), " ", root.size, " ", scene.lens.fov)
	for view in VIEWS:
		if view == "exit": scene.gate.position.y = 3.1
		if not VIEWS[view].is_empty():
			scene.lens.global_position = VIEWS[view][0]
			scene.lens.look_at(VIEWS[view][1])
		for i in 3: await RenderingServer.frame_post_draw
		var draws := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var frame := root.get_texture().get_image()
		if frame == null or frame.is_empty() or draws == 0:
			failed = true
			break
		print(view, " visible draws ", draws)
		store(frame,view,baseline)
		if failed: break
	Engine.time_scale = 1.0
	scene.foley.stop()
	await create_timer(0.2).timeout
	quit(1 if failed else 0)
