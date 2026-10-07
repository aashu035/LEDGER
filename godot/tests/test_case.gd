class_name TestCase
extends RefCounted
## Assertion base for tests/run_tests.gd. Each test method gets a fresh instance.

var failures: PackedStringArray = []
var checks: int = 0
var _temp_files: PackedStringArray = []
var _temp_dirs: PackedStringArray = []
var _nodes: Array[Node] = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [message, var_to_str(expected), var_to_str(actual)])


func check_has(text: String, fragment: String, message: String) -> void:
	checks += 1
	if not text.contains(fragment):
		failures.append("%s: expected text containing '%s', got '%s'" % [message, fragment, text])


## A unique user:// path that is deleted after the test.
func temp_path(stem: String, extension: String = "ndjson") -> String:
	var path := "user://test_tmp/%s_%d.%s" % [stem, Time.get_ticks_usec(), extension]
	_temp_files.append(path)
	return path


## A unique folder under user://test_tmp, deleted with its contents after the test.
func temp_dir(stem: String) -> String:
	var path := "user://test_tmp/%s_%d" % [stem, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


func write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Frees the node after the test (nodes are not reference counted).
func track(node: Node) -> Node:
	_nodes.append(node)
	return node


func cleanup() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.free()
	for path in _temp_files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for path in _temp_dirs:
		_remove_tree(ProjectSettings.globalize_path(path))


static func _remove_tree(dir: String) -> void:
	# Only ever below user://test_tmp, whatever a test passed in.
	if not dir.begins_with(ProjectSettings.globalize_path("user://test_tmp/")) or dir.contains(".."):
		return
	var here := DirAccess.open(dir)
	for sub in DirAccess.get_directories_at(dir):
		if here != null and here.is_link(sub):
			# A junction or symlink: remove the link only, never what it points to.
			DirAccess.remove_absolute(dir.path_join(sub))
		else:
			_remove_tree(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
