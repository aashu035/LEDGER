extends SceneTree
## Pose the disposable rig directly. This checks contact geometry, not player input.
func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var service = root.get_node_or_null("LedgerService")
	if not (args.has("--after-hours") and args.has("--ledger-test") and service and service.is_demo() and service.log_path.is_empty()):
		quit(2)
		return
	change_scene_to_file("res://shift/field_trial.tscn")
	await scene_changed
	var s = current_scene
	s.process_mode = Node.PROCESS_MODE_DISABLED
	var rig = s.sentinel
	var f = s.fight
	var mesh: ArrayMesh = rig.chain.get_child(-1).mesh
	var points := PackedVector3Array()
	for surface in mesh.get_surface_count():
		points.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	var floor_y := 0.021
	var failures := 0
	var samples := 0
	var durations := {"windup":f.WINDUP, "sweep":f.SWEEP, "brace":f.RECOVERY, "fall":1.95}
	for side in [-1,1]:
		f.side = side
		for phase in durations:
			f.phase = phase
			var min_y := INF
			var max_step := 0.0
			var last := Vector3.ZERO
			var frames := ceili(durations[phase]*120)
			for i in frames+1:
				f.t = durations[phase]*float(i)/frames
				rig.pose(f,0.0)
				var verts: PackedVector3Array = rig.chain.global_transform*points
				for v in verts: min_y = minf(min_y,v.y)
				var now: Vector3 = rig.chain.to_global(Vector3(0,-0.51,0))
				if i > 0: max_step = maxf(max_step,last.distance_to(now))
				last = now
				samples += 1
			print(side," ",phase," bottom ",min_y," m, largest step ",max_step," m")
			if min_y < floor_y or not is_finite(min_y) or max_step > 0.25: failures += 1
	s.foley.stop()
	print("Flail samples ",samples," failures ", failures)
	quit(1 if failures else 0)
