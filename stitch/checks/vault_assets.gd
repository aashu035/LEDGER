extends SceneTree
## Inspect the instantiated practice room and the CPU-side hand buffers.
## This never measures GPU draws, performance, pixels or artistic quality.
const ROOM := "res://shift/field_trial.tscn"
const HAND := "res://shift/hand.res"
const WEIGHT_EPSILON := 0.001
var failures: Array[String] = []

func _initialize():
	run.call_deferred()

func require(ok: bool, message: String):
	if not ok: failures.append(message)

func invalid_vertices(weights: PackedFloat32Array, bones: PackedInt32Array, slots: int, binds: int) -> int:
	if weights.size() != bones.size() or weights.is_empty() or weights.size() % slots != 0:
		return -1
	var invalid := 0
	for start in range(0,weights.size(),slots):
		var total := 0.0
		var bad := false
		for j in range(start,start+slots):
			var w := weights[j]
			if not is_finite(w) or w < 0 or w > 1: bad = true
			if w > 0 and (bones[j] < 0 or bones[j] >= binds): bad = true
			total += w
		if bad or absf(total-1.0) > WEIGHT_EPSILON: invalid += 1
	return invalid

func check_oracle():
	# Known good, underweighted, missing bind and nonfinite cases in scratch arrays.
	var weights := PackedFloat32Array([0.5,0.5,0.0,0.0])
	var bones := PackedInt32Array([0,1,0,0])
	require(invalid_vertices(weights,bones,4,2) == 0,"valid control")
	require(invalid_vertices(weights,bones,4,1) == 1,"unbound influence missed")
	weights[0] = 0.3
	require(invalid_vertices(weights,bones,4,2) == 1,"weight deficit missed")
	weights[0] = NAN
	require(invalid_vertices(weights,bones,4,2) == 1,"NaN missed")

func inspect_hand(node: MeshInstance3D) -> Dictionary:
	var rig := node.get_node_or_null(node.skeleton) as Skeleton3D
	var skin := node.skin
	if rig == null or skin == null:
		failures.append("hand rig or skin missing")
		return {}
	var chains := 0
	for bone in rig.get_bone_count():
		if rig.get_bone_parent(bone) == 0: chains += 1
	var binds := skin.get_bind_count()
	var count := 0
	var bad := 0
	for i in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var slots := 8 if node.mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		if arrays[Mesh.ARRAY_WEIGHTS] == null or arrays[Mesh.ARRAY_BONES] == null:
			failures.append("missing influences on hand surface %d" % i)
			continue
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		require(weights.size() == vertices.size()*slots,"influence stride on surface %d" % i)
		var errors := invalid_vertices(weights,bones,slots,binds)
		require(errors >= 0,"malformed skin buffers on surface %d" % i)
		bad += maxi(0,errors)
		count += vertices.size()
	require(count > 0 and bad == 0,"hand has %d invalid weighted vertices" % bad)
	return {"bones":rig.get_bone_count(),"wrist_children":chains,"binds":binds,
			"vertices":count,"invalid_weights_or_binds":bad,"sum_tolerance":WEIGHT_EPSILON}

func inventory(scene: Node) -> Dictionary:
	var meshes := scene.find_children("*","MeshInstance3D",true,false)
	var resources := {}
	var boxes := {}
	var hand := {}
	var visible := 0
	var multimeshes := scene.find_children("*","MultiMeshInstance3D",true,false)
	for node: MeshInstance3D in meshes:
		var mesh := node.mesh
		if mesh == null: continue
		resources[mesh.get_instance_id()] = true
		if node.is_visible_in_tree(): visible += 1
		if mesh.resource_path == HAND: hand = inspect_hand(node)
		if mesh is BoxMesh and node.is_visible_in_tree():
			# Group by local dimensions, separately count resources and finishes.
			if not boxes.has(mesh.size):
				boxes[mesh.size] = {"instances":0,"resources":{},"materials":{}}
			var group: Dictionary = boxes[mesh.size]
			group.instances += 1
			group.resources[mesh.get_instance_id()] = true
			group.materials[node.get_active_material(0)] = true
	var repeat := {"instances":0}
	for size in boxes:
		var group: Dictionary = boxes[size]
		if group.instances > repeat.instances:
			repeat = {"dimensions_m":[size.x,size.y,size.z],"instances":group.instances,
					"mesh_resources":group.resources.size(),"materials":group.materials.size()}
	require(not hand.is_empty(),"missing skinned extraction hand")
	var lights := scene.find_children("*","Light3D",true,false)
	var shadow_lights := 0
	for light: Light3D in lights:
		if light.shadow_enabled: shadow_lights += 1
	return {"mesh_nodes":meshes.size(),"visible_in_tree":visible,"mesh_resources":resources.size(),
			"multimesh_nodes":multimeshes.size(),"largest_box_group":repeat,
			"lights":lights.size(),"shadow_lights":shadow_lights,"hand":hand}

func run():
	var args := OS.get_cmdline_user_args()
	var service = root.get_node_or_null("LedgerService")
	if not (args.has("--after-hours") and args.has("--ledger-test") and service and service.has_method("is_demo") and service.is_demo() and service.log_path.is_empty() and ResourceLoader.exists(ROOM)):
		print("BLOCKED Field Trial and both isolation flags required")
		quit(2)
		return
	check_oracle()
	if change_scene_to_file(ROOM) != OK:
		quit(2)
		return
	await scene_changed
	await physics_frame
	print("Vault inventory ",JSON.stringify(inventory(current_scene)))
	require(service.log_path.is_empty(),"unexpected save path")
	for problem in failures: print("FAIL ",problem)
	print("Vault asset failures ",failures.size())
	quit(1 if failures else 0)
