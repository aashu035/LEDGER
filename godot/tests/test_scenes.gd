extends TestCase
## Headless checks on the playable scenes, for problems an agent can't see
## without a window: wrong active camera, Dahl with no interaction shape,
## Dahl buried in geometry, or unreachable from where a player can stand.
## Pure structure/geometry: no physics frames, no LedgerService calls.

const ROOM := "res://scenes/room.tscn"
const DISTRICT := "res://scenes/district.tscn"
## Where a player stands to talk to Dahl in the district: on the street,
## 1.5 m in front of his counter (counter front edge is z -6.8).
const DISTRICT_TALK_SPOT := Vector3(-58, 0, -5.3)
## Geometry lower than this counts as ground you stand on, not an obstacle.
const GROUND_TOP := 0.4


func scene(path: String) -> Node3D:
	var packed := load(path) as PackedScene
	check(packed != null, "%s loads" % path)
	return track(packed.instantiate()) if packed else null


## Node transform relative to the scene root (works outside the tree).
func world(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func mesh_box(m: MeshInstance3D) -> AABB:
	return world(m) * m.get_aabb()


## Bounds of every solid mesh (one with collision) outside `skip`.
func solid_boxes(root: Node, skip: Node) -> Dictionary:
	var out := {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if skip.is_ancestor_of(m) or m.get_node_or_null("Collision/Shape") == null:
			continue
		out[m.name] = mesh_box(m)
	return out


func check_player_camera_is_used(root: Node, path: String) -> void:
	var cameras := root.find_children("*", "Camera3D", true, false)
	var player_cam := root.get_node_or_null("Player/Camera3D") as Camera3D
	check(player_cam != null, "%s: player has a Camera3D" % path)
	var wins := cameras.size() == 1 or (player_cam != null and player_cam.current)
	check(wins, "%s: player camera is the active view (cameras: %s)" % [path, cameras.map(func(c): return c.name)])


func check_dahl_can_be_talked_to(root: Node, path: String) -> void:
	var shape := root.get_node_or_null("Dahl/InteractArea/Collision") as CollisionShape3D
	check(shape != null and shape.shape is SphereShape3D, "%s: Dahl/InteractArea has a sphere shape" % path)
	var script := root.get_node("Dahl").get_script() as Script
	check(script != null, "%s: Dahl has a script" % path)


func test_f5_opens_the_district() -> void:
	check_eq(ProjectSettings.get_setting("application/run/main_scene"), DISTRICT, "main scene")


## Drives dahl.gd itself (not the service) through extract -> buy-back -> E again,
## on a temp save, and checks what the HUD shows at each step.
func test_dahl_prompt_follows_the_ledger_and_hides_after_buy_back() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var svc := tree.root.get_node("LedgerService")
	var original_log: String = svc.log_path
	check(original_log != svc.DEFAULT_LOG, "tests run on a temp save, not the real one (got %s)" % original_log)
	var log_path := temp_path("scene_prompt")
	check_eq(svc.setup("res://content/npc_rules.json", log_path, "res://content/dialogue"), "", "service on temp save")
	var room := scene(ROOM)
	tree.root.add_child(room)
	var dahl := room.get_node("Dahl")
	var prompt := room.get_node("HUD/InteractPrompt") as Label
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true

	dahl.set("player_in_range", true)
	dahl.call("_update_hud_prompt")
	check(prompt.visible and prompt.text == "Press E to extract", "fresh: '%s' visible=%s" % [prompt.text, prompt.visible])
	dahl.call("_input", press)
	check_eq(svc.npc_state("npc.dahl_merchant").dialogue_state, "cold_efficient", "E extracts")
	check(prompt.visible and prompt.text == "Press E to buy back", "extracted: '%s'" % prompt.text)
	dahl.call("_input", press)
	check_eq(svc.npc_state("npc.dahl_merchant").dialogue_state, "restored_but_changed", "E buys back")
	check(not prompt.visible, "restored: no prompt")
	dahl.call("_input", press)
	check(not prompt.visible, "E after buy-back: still no prompt")
	check_eq(read_text(log_path).split("\n", false).size(), 2, "E after buy-back writes nothing")

	tree.root.remove_child(room)
	svc.setup(svc.DEFAULT_RULES, original_log, svc.DEFAULT_DIALOGUE_DIR) # never the real save


func test_room_camera_and_dahl() -> void:
	var room := scene(ROOM)
	if room == null:
		return
	check_player_camera_is_used(room, ROOM)
	check_dahl_can_be_talked_to(room, ROOM)


func test_district_camera_and_dahl() -> void:
	var district := scene(DISTRICT)
	if district == null:
		return
	check_player_camera_is_used(district, DISTRICT)
	check_dahl_can_be_talked_to(district, DISTRICT)


func test_district_dahl_is_not_buried() -> void:
	var district := scene(DISTRICT)
	if district == null:
		return
	var dahl := district.get_node("Dahl") as Node3D
	var body := mesh_box(dahl.get_node("Mesh") as MeshInstance3D).grow(-0.05)
	var hits := PackedStringArray()
	var solids := solid_boxes(district, dahl)
	for name: String in solids:
		if (solids[name] as AABB).intersects(body):
			hits.append(name)
	check_eq(hits, PackedStringArray(), "Dahl's body overlaps solid geometry at %s" % body.position)


func test_district_dahl_reachable_from_the_street() -> void:
	var district := scene(DISTRICT)
	if district == null:
		return
	var player_shape := (load("res://scenes/player.tscn") as PackedScene).instantiate()
	track(player_shape)
	var capsule_node := player_shape.get_node("Collision") as CollisionShape3D
	var capsule := capsule_node.shape as CapsuleShape3D
	var centre := DISTRICT_TALK_SPOT + capsule_node.position
	var half := capsule.height / 2.0 - capsule.radius
	var seg_a := centre + Vector3.DOWN * half
	var seg_b := centre + Vector3.UP * half

	# The spot itself must be open: nothing solid where the player stands.
	var standing := AABB(centre - Vector3(capsule.radius, capsule.height / 2.0, capsule.radius),
		Vector3(capsule.radius * 2, capsule.height, capsule.radius * 2))
	var blockers := PackedStringArray()
	var solids := solid_boxes(district, district.get_node("Dahl"))
	for name: String in solids:
		var box: AABB = solids[name]
		if box.end.y > GROUND_TOP and box.intersects(standing):
			blockers.append(name)
	check_eq(blockers, PackedStringArray(), "talk spot %s is blocked" % DISTRICT_TALK_SPOT)

	# From there, the player's capsule must overlap Dahl's interaction sphere.
	var area_shape := district.get_node("Dahl/InteractArea/Collision") as CollisionShape3D
	var sphere := area_shape.shape as SphereShape3D
	var sphere_centre := world(area_shape).origin
	var closest := Geometry3D.get_closest_point_to_segment(sphere_centre, seg_a, seg_b)
	var gap := closest.distance_to(sphere_centre) - capsule.radius
	check(gap < sphere.radius, "talk spot is %.2f m from Dahl's interaction centre, radius is %.2f" % [gap, sphere.radius])
