extends TestCase
## The imported Assessor's Quarter (Rev 35) is exactly the approved content:
## debug groups and the stray lamp removed, everything else intact and solid.

const DISTRICT := "res://assets/district/assessors_quarter_rev35.glb"
const Importer := preload("res://assets/district/district_import.gd")
const MESHES_IN_REV35 := 287 # counted from the GLB file itself
const MESHES_DROPPED := 21 # ReviewLabel 8, LD 3, deco_street_lamp 1, REV5 meshes 8, Block_5 1

var district: Node3D


func _init() -> void:
	var scene := load(DISTRICT) as PackedScene
	if scene != null:
		district = track(scene.instantiate())


func node(node_name: String) -> Node3D:
	return district.find_child(node_name, true, false) as Node3D


## World-space bounds of a mesh node, measured the same way the GLB diff did.
func bounds(node_name: String) -> AABB:
	var mesh_node := node(node_name) as MeshInstance3D
	return _world_transform(mesh_node) * mesh_node.get_aabb()


## global_transform needs the node in a tree; walk the parents instead.
func _world_transform(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func test_district_loads() -> void:
	check(district != null, "%s imports and instantiates" % DISTRICT)


func test_debug_groups_and_stray_lamp_are_gone() -> void:
	var leftovers := PackedStringArray()
	for n in district.find_children("*", "", true, false):
		if Importer.is_excluded(n.name):
			leftovers.append(n.name)
	check_eq(leftovers, PackedStringArray(), "no ReviewLabel / REV5 / LD / deco_street_lamp nodes")


func test_district_has_no_cameras() -> void:
	var cameras := PackedStringArray()
	for c in district.find_children("*", "Camera3D", true, false):
		cameras.append(c.name)
	check_eq(cameras, PackedStringArray(), "review cameras left in the district (they steal the player's view)")


func test_nothing_else_was_dropped() -> void:
	var meshes := district.find_children("*", "MeshInstance3D", true, false).size()
	check_eq(meshes, MESHES_IN_REV35 - MESHES_DROPPED, "mesh count after import")
	for required in ["Road_WestCorridor", "LedgerRow_Frontage", "Block_0", "WestCorridor_SouthGuideR",
			"AssessmentChamber_ExtractionPlinth", "AssessmentChamber_Floor", "Dahl_StallCounter",
			"DahlMarker", "PlayerStart"]:
		check(node(required) != null, "%s present" % required)


func test_rev35_placements_match_the_approved_diff() -> void:
	var dahl := bounds("DahlMarker").get_center()
	check(Vector2(dahl.x, dahl.z).is_equal_approx(Vector2(-58, -9)), "Dahl marker at (-58, -9), got %s" % dahl)
	var plinth := bounds("AssessmentChamber_ExtractionPlinth").get_center()
	check(Vector2(plinth.x, plinth.z).is_equal_approx(Vector2(0, -56.5)), "extraction plinth at (0, -56.5), got %s" % plinth)
	var hall := AABB(Vector3(-43, 0, -73), Vector3(86, 40, 40))
	check(hall.has_point(plinth), "Assessment Chamber is inside Assessor Hall (Beat A)")


func test_frontage_no_longer_blocks_the_west_road() -> void:
	var road := bounds("Road_WestCorridor")
	var frontage := bounds("LedgerRow_Frontage")
	check(not road.intersects(frontage), "frontage %s clear of road %s" % [frontage, road])


func test_every_mesh_is_solid_except_markers() -> void:
	var missing := PackedStringArray()
	for mesh_node: MeshInstance3D in district.find_children("*", "MeshInstance3D", true, false):
		var body := mesh_node.get_node_or_null("Collision/Shape") as CollisionShape3D
		var is_marker := Importer.NO_COLLISION.has(String(mesh_node.name))
		if is_marker:
			check(body == null, "%s is walk-through" % mesh_node.name)
		elif body == null or body.shape == null:
			missing.append(mesh_node.name)
	check_eq(missing, PackedStringArray(), "meshes without collision")


func test_post_import_drops_new_camera_names_and_keeps_walkable_mesh_collision() -> void:
	var sample := Node3D.new()
	track(sample)
	var preview_camera := Camera3D.new()
	preview_camera.name = "CAM_CITY_STREET"
	sample.add_child(preview_camera)
	var unknown_camera := Camera3D.new()
	unknown_camera.name = "QA_Orbit_Camera_02"
	sample.add_child(unknown_camera)
	var road := MeshInstance3D.new()
	road.name = "CITY_Boulevard_30m"
	road.mesh = BoxMesh.new()
	sample.add_child(road)

	var importer := Importer.new()
	track(importer)
	importer.call("_post_import", sample)

	check_eq(sample.find_children("*", "Camera3D", true, false).size(), 0, "all camera nodes are removed by type, not by a fixed name list")
	var shape := road.get_node_or_null("Collision/Shape") as CollisionShape3D
	check(shape != null and shape.shape != null, "new road geometry receives static trimesh collision")
