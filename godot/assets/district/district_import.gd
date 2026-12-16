@tool
extends EditorScenePostImport
## Post-import step for the Assessor's Quarter GLB. Removes review/debug geometry,
## every camera (including new QA cameras), and gives every
## remaining mesh static trimesh collision. It never moves or reshapes anything:
## district edits happen in Higgsfield, not here.

## Name prefixes (text before the first "_") of review/debug groups to drop.
const EXCLUDED_GROUPS := ["ReviewLabel", "REV5", "LD"]
## Exact names to drop: a stray catalog lamp left at the origin, and review
## cameras outside the REV5 group (the first one would override the player's).
const EXCLUDED_NAMES := [
	"deco_street_lamp",
	"Camera_DistrictStreet", "Camera_EyeLevel_R4", "Camera_TopDown_LD",
	"Camera_TopDown_R4", "Camera_VerticalSlice",
	# Massing block from before Rev 35 that encloses Dahl's stall and the street in
	# front of it (invisible but solid). Aashu 2026-09-30; real fix in the tidy-up revision.
	"Block_5",
]
## Placeholder markers: kept for their positions, but you must be able to walk
## through them (the player spawns inside PlayerStart).
const NO_COLLISION := ["PlayerStart", "DahlMarker"]


static func is_excluded(node_name: String) -> bool:
	return EXCLUDED_GROUPS.has(node_name.get_slice("_", 0)) or EXCLUDED_NAMES.has(node_name)


func _post_import(scene: Node) -> Object:
	return process_import(scene)


static func process_import(scene: Node) -> Object:
	var doomed: Array[Node] = []
	for node in scene.find_children("*", "", true, false):
		if node is Camera3D or is_excluded(node.name):
			doomed.append(node)
	for node in doomed:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()

	for mesh_node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if NO_COLLISION.has(String(mesh_node.name)) or mesh_node.mesh == null:
			continue
		var body := StaticBody3D.new()
		body.name = "Collision"
		var shape := CollisionShape3D.new()
		shape.name = "Shape"
		shape.shape = mesh_node.mesh.create_trimesh_shape()
		body.add_child(shape)
		mesh_node.add_child(body)
		body.owner = scene
		shape.owner = scene
	return scene
