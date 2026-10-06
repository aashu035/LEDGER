extends TestCase
## Tests and tools never reach the real save (Aashu, 2026-10-06). Anything that
## could open a save runs in a child Godot process whose APPDATA points at a
## scratch folder holding a planted "real" save with an unconfirmed last line.
## The game repairs such a line on startup, so any process that opens the
## planted save leaves a trace, and the developer's real save is never at risk,
## even if the guard under test is broken.

const Service := preload("res://autoload/ledger_service.gd")
const PROBE := "res://tests/helpers/service_probe.gd"
## Set in children, so a broken runner guard can't make them spawn more children.
const CHILD_ENV := "LEDGER_ISOLATION_CHILD"
const PLANTED_LINE := '{"action":"extracted","actor":"player","district":"assessors_quarter","event_id":"evt-000001","memory_tag":"grief.wife_death","related_event_id":null,"target_id":"npc.dahl_merchant","timestamp":"1","weight_tier":"core"}'
const PLANTED := PLANTED_LINE + "\n" + '{"action":"bou'


## Creates a scratch APPDATA holding the planted save; returns the planted
## save's folder (where the real save would be).
func fake_appdata() -> Dictionary:
	var appdata := ProjectSettings.globalize_path(temp_dir("appdata"))
	var real_dir := OS.get_user_data_dir().replace("\\", "/")
	var rel := real_dir.trim_prefix(OS.get_environment("APPDATA").replace("\\", "/"))
	var save_dir := appdata + rel
	DirAccess.make_dir_recursive_absolute(save_dir)
	var f := FileAccess.open(save_dir + "/ledger.ndjson", FileAccess.WRITE)
	f.store_string(PLANTED)
	f.close()
	return {"appdata": appdata, "save_dir": save_dir}


## What exists next to the planted save: its bytes and any .torn/.tmp/.lock.
func traces(save_dir: String) -> String:
	var found := PackedStringArray()
	for name in DirAccess.get_files_at(save_dir) + DirAccess.get_directories_at(save_dir):
		if name.begins_with("ledger.ndjson"):
			found.append(name)
	found.sort()
	return "%s | %s" % [", ".join(found), FileAccess.get_file_as_string(save_dir + "/ledger.ndjson").c_escape()]


func run_child(appdata: String, args: PackedStringArray) -> Dictionary:
	var old := OS.get_environment("APPDATA")
	OS.set_environment("APPDATA", appdata)
	OS.set_environment(CHILD_ENV, "1")
	var output := []
	var code := OS.execute(OS.get_executable_path(),
		PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://")]) + args, output, true)
	OS.set_environment("APPDATA", old)
	OS.unset_environment(CHILD_ENV)
	return {"code": code, "out": "\n".join(output)}


## Children (and non-Windows, where APPDATA isn't the data folder) skip.
func can_spawn() -> bool:
	if OS.has_environment(CHILD_ENV) or OS.get_name() != "Windows":
		check(true, "skipped: nested run or not Windows")
		return false
	return true


func test_real_save_is_recognised_however_it_is_spelled() -> void:
	var real := ProjectSettings.globalize_path(Service.DEFAULT_LOG)
	for spelling in [Service.DEFAULT_LOG, real, real.to_upper(), real.replace("/", "\\"),
			"user://./ledger.ndjson", "user://test_tmp/../ledger.ndjson"]:
		check(Service.is_real_save(spelling), "real save: " + spelling)
	for other in ["user://test_tmp/ledger.ndjson", "user://ledger.ndjson.torn", Service.TEST_LOG % 1]:
		check(not Service.is_real_save(other), "not the real save: " + other)
	check(Service.is_script_run(), "the test runner counts as a script run")


## Control: the game itself opens the planted save and repairs its last line.
## Without this, a probe that sees nothing could just be looking in the wrong place.
func test_control_the_game_does_open_the_planted_save() -> void:
	if not can_spawn():
		return
	var fake := fake_appdata()
	var result := run_child(fake.appdata, PackedStringArray(["res://scenes/room.tscn", "--quit-after", "5"]))
	check_eq(traces(fake.save_dir), "ledger.ndjson, ledger.ndjson.torn | " + (PLANTED_LINE + "\n").c_escape(),
		"game run repaired the planted save (exit %d)" % result.code)


func test_script_run_without_test_flag_opens_no_save() -> void:
	if not can_spawn():
		return
	var fake := fake_appdata()
	var before := traces(fake.save_dir)
	var result := run_child(fake.appdata, PackedStringArray(["--script", PROBE]))
	check_has(result.out, "AUTOLOAD log='' error='started with --script but without", "autoload opened nothing")
	check_eq(traces(fake.save_dir), before, "planted save untouched")


func test_setup_refuses_the_real_save_in_script_and_test_runs() -> void:
	if not can_spawn():
		return
	for flags: PackedStringArray in [PackedStringArray(["--", "--try-setup"]),
			PackedStringArray(["--", "--ledger-test", "--try-setup"])]:
		var fake := fake_appdata()
		var before := traces(fake.save_dir)
		var result := run_child(fake.appdata, PackedStringArray(["--script", PROBE]) + flags)
		var lines := Array(result.out.split("\n")).filter(func(l: String) -> bool: return l.begins_with("SETUP "))
		check_eq(lines.size(), 6, "%s: every spelling tried" % " ".join(flags))
		for line: String in lines:
			check(line.contains("log=''") and line.contains("error='refused to open the real save"),
				"%s: %s" % [" ".join(flags), line])
		check_eq(traces(fake.save_dir), before, "%s: planted save untouched" % " ".join(flags))


func test_test_runner_refuses_to_start_without_test_flag() -> void:
	if not can_spawn():
		return
	var fake := fake_appdata()
	var before := traces(fake.save_dir)
	var result := run_child(fake.appdata, PackedStringArray(["--script", "res://tests/run_tests.gd"]))
	check_eq(result.code, 2, "runner exit code")
	check_has(result.out, "REFUSED", "runner says why")
	check(not result.out.contains("PASS"), "no test ran")
	check_eq(traces(fake.save_dir), before, "planted save untouched")
