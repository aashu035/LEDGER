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
			var reach := 0.0
			var last := Vector3.ZERO
			var frames := ceili(durations[phase]*120)
			for i in frames+1:
				f.t = durations[phase]*float(i)/frames
				rig.pose(f,0.0)
				var verts: PackedVector3Array = rig.chain.global_transform*points
				for v in verts:
					min_y = minf(min_y,v.y)
					reach = maxf(reach,Vector2(v.x,v.z).length())
				var now: Vector3 = rig.chain.to_global(Vector3(0,-0.51,0))
				if i > 0: max_step = maxf(max_step,last.distance_to(now))
				last = now
				samples += 1
			print(side," ",phase," bottom ",min_y," m, largest step ",max_step," m, reach ",reach," m")
			# Sweep the entire head about the mount, including every facing.
			# The closest rim is hypot(1.72,1.87) - 0.60 = 1.94 m.
			if reach > 1.92: failures += 1
			if min_y < floor_y or not is_finite(min_y) or max_step > 0.25: failures += 1
	# Carry the previous sample through real transitions. A reset at each clip
	# missed a 2.546 m teleport when the next cast changed sides.
	for hz in [30,60,120]:
		for first in [-1,1]:
			for second in [-1,1]:
				for finish in ["brace","hit","take"]:
					var result := trace(s,hz,first,second,finish)
					samples += result.x
					failures += result.y
	s.foley.stop()
	print("Flail samples ",samples," failures ", failures)
	quit(1 if failures else 0)

func trace(s, hz: int, first: int, second: int, finish: String) -> Vector2i:
	var rig = s.sentinel
	var f = s.Fight.new(RandomNumberGenerator.new())
	var dt := 1.0/hz
	f.side = first
	rig.pose(f,0.0)
	var last: Vector3 = rig.chain.to_global(Vector3(0,-0.51,0))
	var mount: Vector3 = rig.shoulder.position
	var worst := 0.0
	var edge := 0.0
	var failed := false
	var completed := false
	var count := 0
	for i in 8*hz:
		var phase: String = f.phase
		var result: String = f.tick(dt,finish == "take",func(): return finish == "hit")
		if result == "injured":
			f._next()
		if result == "chain" or result == "injured":
			f.side = second
		rig.pose(f,dt)
		var now: Vector3 = rig.chain.to_global(Vector3(0,-0.51,0))
		var step := now.distance_to(last)
		last = now
		count += 1
		worst = maxf(worst,step)
		if phase != f.phase: edge = maxf(edge,step)
		if not now.is_finite() or not rig.shoulder.position.is_equal_approx(mount):
			failed = true
		if result == "down" or (i > 3*hz and result == "swing"):
			completed = true
			break
	# World-space metres, with a speed limit for the whole sweep and a
	# tighter bound for easing into each clip. The vault rig is scaled 1.83×.
	if not completed or worst*hz > 14.0 or edge*hz > 3.0: failed = true
	print("motion ",hz," ",first," -> ",second," ",finish," peak ",worst," boundary ",edge)
	return Vector2i(count,int(failed))
