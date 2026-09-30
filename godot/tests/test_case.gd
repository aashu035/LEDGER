class_name TestCase
extends RefCounted
## Assertion base for tests/run_tests.gd. Each test method gets a fresh instance.

var failures: PackedStringArray = []
var checks: int = 0
var _temp_files: PackedStringArray = []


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


func write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func cleanup() -> void:
	for path in _temp_files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
