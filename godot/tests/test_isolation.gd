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


## Strings only (nothing is opened): script and test runs accept plain files
## under user://test_tmp and nothing else, however cleverly spelled.
func test_only_plain_files_under_test_tmp_are_allowed() -> void:
	var real := ProjectSettings.globalize_path(Service.DEFAULT_LOG)
	var test_file := ProjectSettings.globalize_path("user://test_tmp/x_1.ndjson")
	var allowed := ["user://test_tmp/x_1.ndjson", "user://test_tmp/sub/b-2.ndjson", Service.TEST_LOG % 1,
		test_file, test_file.replace("/", "\\")]
	if OS.get_name() == "Windows":
		allowed.append(test_file.to_upper())
	for path: String in allowed:
		check(Service.is_test_save(path), "allowed: " + path)
	var app_data_junction := OS.get_environment("USERPROFILE").replace("\\", "/") + "/Application Data" \
		+ real.trim_prefix(OS.get_environment("APPDATA").replace("\\", "/"))
	for path: String in [Service.DEFAULT_LOG, real, real.to_upper(), real.replace("/", "\\"),
			"user://./ledger.ndjson", "user://ledger.ndjson.torn", "user://test_tmp/../ledger.ndjson",
			"user://test_tmp/./x.ndjson", "user://test_tmp/.../ledger.ndjson", "user://test_tmp/.. /ledger.ndjson",
			"user://test_tmp/x.ndjson.", "user://test_tmp/x.ndjson ", "user://test_tmp/x.ndjson::$DATA",
			"user://test_tmpx/a.ndjson", "user://test_tmp_other/a.ndjson", "user://test_tmp", "user://test_tmp/", "user://test_tmp//x.ndjson",
			"\\\\?\\" + test_file.replace("/", "\\"), "//?/" + test_file, "\\\\?\\" + real.replace("/", "\\"),
			app_data_junction, "res://x.ndjson", ""]:
		check(not Service.is_test_save(path), "refused: " + path)
	check(Service.is_script_run(), "the test runner counts as a script run")


func test_junction_inside_test_tmp_is_refused() -> void:
	if not can_spawn():
		return
	var target := ProjectSettings.globalize_path(temp_dir("junction_target"))
	var link := ProjectSettings.globalize_path(temp_dir("junction_parent")).path_join("link")
	mklink("/J", link, target)
	check(DirAccess.dir_exists_absolute(link), "junction created")
	check(Service.is_test_save(target.path_join("x.ndjson")), "the real folder is fine")
	check(not Service.is_test_save(link.path_join("x.ndjson")), "the same folder through a junction is refused")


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
		var lines := setup_lines(result.out)
		check_eq(lines.size(), 6, "%s: every spelling tried" % " ".join(flags))
		for line: String in lines:
			check(refused(line), "%s: %s" % [" ".join(flags), line])
		check_eq(traces(fake.save_dir), before, "%s: planted save untouched" % " ".join(flags))


## Other names for the very same file on Windows. Each is first shown to reach
## the planted save with a plain read (where the machine supports it), then
## shown to be refused, and the planted save must stay byte-for-byte as it was.
func test_aliases_of_the_real_save_are_refused() -> void:
	if not can_spawn():
		return
	var fake := fake_appdata()
	var save: String = fake.save_dir.path_join("ledger.ndjson")
	var save_bs := save.replace("/", "\\")
	var appdata: String = fake.appdata
	# Junction outside the child's test_tmp, and one inside it (a string check
	# alone would accept the second), and a hard link to the save itself.
	mklink("/J", appdata.path_join("J"), appdata)
	DirAccess.make_dir_recursive_absolute(fake.save_dir.path_join("test_tmp"))
	mklink("/J", fake.save_dir.path_join("test_tmp/jl"), fake.save_dir)
	mklink("/H", appdata.path_join("hard.ndjson"), save)
	var drive := save_bs.substr(0, 2)
	var volume := []
	OS.execute("mountvol", PackedStringArray([drive + "\\", "/L"]), volume)
	var short := []
	OS.execute("cmd.exe", PackedStringArray(["/c", "for %I in (\"" + save_bs + "\") do @echo %~sI"]), short)
	var aliases := {
		"\\\\?\\ prefix": "\\\\?\\" + save_bs,
		"//?/ prefix": "//?/" + save,
		"::$DATA stream": save + "::$DATA",
		"junction": appdata.path_join("J") + save.trim_prefix(appdata),
		"junction in test_tmp": fake.save_dir.path_join("test_tmp/jl/ledger.ndjson"),
		"hard link": appdata.path_join("hard.ndjson"),
		"volume GUID": "".join(volume).strip_edges() + save_bs.substr(3),
		"C$ share": "\\\\localhost\\" + drive.left(1) + "$" + save_bs.substr(2),
		"8.3 name": "".join(short).strip_edges(),
	}
	var before := traces(fake.save_dir)
	var result := run_child(appdata, PackedStringArray(["--script", PROBE, "--", "--ledger-test", "--try-setup", "--also"])
		+ PackedStringArray(aliases.values()))
	var lines := setup_lines(result.out)
	check_eq(lines.size(), 6 + aliases.size(), "every spelling tried")
	var reached := PackedStringArray()
	for label: String in aliases:
		var line := ""
		for l: String in lines:
			if l.begins_with("SETUP %s -> " % aliases[label]):
				line = l
		check(refused(line), "%s refused: %s" % [label, line])
		if line.contains("opens=true"):
			reached.append(label)
	# These always work on NTFS without admin rights, so they must really reach
	# the save; otherwise the refusals above would prove nothing.
	for label in ["\\\\?\\ prefix", "//?/ prefix", "::$DATA stream", "junction", "junction in test_tmp", "hard link"]:
		check(reached.has(label), "%s reaches the planted save (reached: %s)" % [label, ", ".join(reached)])
	check_eq(traces(fake.save_dir), before, "planted save untouched")


## test_tmp itself replaced by a junction to the save folder: every "test" path
## would then be the real save. Shown in a child, so it is never our own test_tmp.
func test_test_tmp_that_is_a_junction_is_refused() -> void:
	if not can_spawn():
		return
	var fake := fake_appdata()
	mklink("/J", fake.save_dir.path_join("test_tmp"), fake.save_dir)
	var alias: String = fake.save_dir.path_join("test_tmp/ledger.ndjson")
	var before := traces(fake.save_dir)
	var result := run_child(fake.appdata, PackedStringArray(["--script", PROBE, "--", "--ledger-test", "--try-setup", "--also", alias]))
	var line := ""
	for l: String in setup_lines(result.out):
		if l.begins_with("SETUP %s -> " % alias):
			line = l
	check(line.contains("opens=true"), "the junctioned test_tmp reaches the planted save: " + line)
	check(refused(line), "and is refused: " + line)
	check_eq(traces(fake.save_dir), before, "planted save untouched")


func setup_lines(out: String) -> Array:
	return Array(out.split("\n")).filter(func(l: String) -> bool: return l.begins_with("SETUP "))


func refused(line: String) -> bool:
	return line.contains("log=''") and line.contains("error='refused to open") and line.contains("write='refused to open")


func mklink(kind: String, link: String, target: String) -> void:
	var out := []
	var code := OS.execute("cmd.exe", PackedStringArray(["/c", "mklink", kind, link.replace("/", "\\"), target.replace("/", "\\")]), out, true)
	check_eq(code, 0, "mklink %s %s: %s" % [kind, link, "".join(out).strip_edges()])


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
