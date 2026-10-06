extends TestCase
## LedgerService: the API scenes call. Uses temp log files, never the real save.

const Service := preload("res://autoload/ledger_service.gd")
const RULES := "res://content/npc_rules.json"
const DAHL := "npc.dahl_merchant"
const GRIEF := "grief.wife_death"


func service(log_path: String, dialogue_dir: String = "res://content/dialogue") -> Node:
	var svc: Node = track(Service.new())
	check_eq(svc.setup(RULES, log_path, dialogue_dir), "", "service starts")
	return svc


func changes_of(svc: Node) -> Array:
	var seen := []
	svc.npc_changed.connect(func(npc_id: String) -> void: seen.append(npc_id))
	return seen


func test_extract_then_buy_back_dahl() -> void:
	var svc := service(temp_path("svc_flow"))
	var changed := changes_of(svc)
	check_eq(svc.extract(DAHL, GRIEF, "core"), "", "extract")
	check_eq(svc.npc_state(DAHL).dialogue_state, "cold_efficient", "cold after extract")
	check_eq(svc.npc_state(DAHL).available_quests, PackedStringArray(), "errand gone")
	check_eq(svc.buy_back(DAHL, GRIEF), "", "buy back")
	check_eq(svc.npc_state(DAHL).dialogue_state, "restored_but_changed", "after buy-back")
	check_eq(changed, [DAHL, DAHL], "npc_changed once per accepted action")


func test_buy_back_links_the_extraction_on_disk() -> void:
	var path := temp_path("svc_link")
	var svc := service(path)
	svc.extract(DAHL, GRIEF, "core")
	svc.buy_back(DAHL, GRIEF)
	var lines := read_text(path).split("\n", false)
	check_eq(lines.size(), 2, "two events on disk")
	var extraction := MemoryEvent.from_json_line(lines[0])
	var buy_back := MemoryEvent.from_json_line(lines[1])
	check_eq(buy_back.related_event_id, extraction.event_id, "buy-back points at the extraction")
	check_eq(buy_back.weight_tier, "core", "tier copied from the extraction")
	check(extraction.event_id != buy_back.event_id, "distinct ids")


func test_refused_actions_change_nothing_and_emit_nothing() -> void:
	var path := temp_path("svc_refused")
	var svc := service(path)
	var changed := changes_of(svc)
	check_has(svc.buy_back(DAHL, GRIEF), "not currently extracted", "buy back before extract")
	svc.extract(DAHL, GRIEF, "core")
	check_has(svc.extract(DAHL, GRIEF, "core"), "already extracted", "extract twice")
	check_has(svc.extract(DAHL, GRIEF, "enormous"), "is a core memory, not enormous", "bad tier")
	check_eq(changed, [DAHL], "only the one accepted extraction emitted")
	check_eq(read_text(path).split("\n", false).size(), 1, "only one line written")


func test_state_survives_restart_and_ids_stay_unique() -> void:
	var path := temp_path("svc_restart")
	var first := service(path)
	first.extract(DAHL, GRIEF, "core")
	first.buy_back(DAHL, GRIEF)
	first.free() # a restart: the old instance releases the save lock
	var second := service(path)
	check_eq(second.npc_state(DAHL).dialogue_state, "restored_but_changed", "state after restart")
	check_has(second.extract(DAHL, GRIEF, "core"), "one extraction per memory", "rule holds after restart")
	second.free()
	var third := service(path)
	check_eq(third.startup_error, "", "log reloads cleanly")
	check_eq(third.npc_state(DAHL).dialogue_state, "restored_but_changed", "final state")
	check_eq(read_text(path).split("\n", false).size(), 2, "still two events")


func test_new_event_ids_continue_after_restart() -> void:
	var path := temp_path("svc_ids")
	var first := service(path)
	first.extract(DAHL, GRIEF, "core")
	first.free()
	check_eq(service(path).buy_back(DAHL, GRIEF), "", "second session's event gets a fresh id")
	var lines := read_text(path).split("\n", false)
	check(MemoryEvent.from_json_line(lines[0]).event_id != MemoryEvent.from_json_line(lines[1]).event_id, "ids differ")


# --- Memory tags (Aashu, 2026-10-03: declared per NPC, exact match) -----------

func test_undeclared_or_near_duplicate_tags_are_refused() -> void:
	var path := temp_path("svc_tags")
	var svc := service(path)
	var changed := changes_of(svc)
	for tag in ["grief.wife_death ", " grief.wife_death", "grief.Wife_death", "GRIEF.WIFE_DEATH",
			"grief/wife_death", "grief..wife_death", "grief.wife_death\n", "../x", "joy.first_sale",
			"grief", "", "t".repeat(5000)]:
		check_has(svc.extract(DAHL, tag, "core"), "holds no memory", "tag '%s'" % tag.left(25).c_escape())
	check_has(svc.extract(DAHL, GRIEF, "mundane"), "is a core memory, not mundane", "wrong tier")
	check_has(svc.extract(DAHL, GRIEF, "huge"), "is a core memory", "unknown tier")
	check_eq(changed, [], "nothing emitted")
	check_eq(read_text(path), "", "nothing written")
	check_eq(svc.extract(DAHL, GRIEF, "core"), "", "the declared memory still works")


# --- Single writer (Aashu, 2026-10-03) ----------------------------------------

func test_second_instance_on_the_same_save_is_read_only() -> void:
	var path := temp_path("svc_lock")
	var first := service(path)
	var second: Node = track(Service.new())
	check_has(second.setup(RULES, path, "res://content/dialogue"), "in use by another running copy", "second refused")
	check_has(second.extract(DAHL, GRIEF, "core"), "in use by another running copy", "second can't write")
	check_eq(read_text(path), "", "second wrote nothing")
	check_eq(first.extract(DAHL, GRIEF, "core"), "", "owner still writes")
	check_eq(second.npc_state(DAHL).dialogue_state, "personal", "read-only copy keeps the state it loaded")
	first.free() # the owner exits and releases the lock
	var third := service(path)
	check_eq(third.startup_error, "", "next instance takes the lock")
	check_eq(third.npc_state(DAHL).dialogue_state, "cold_efficient", "and sees the owner's write")


func test_stale_lock_is_taken_over() -> void:
	var cases := {
		"crashed owner (heartbeat 11 s old)": {"pid": 2147480, "token": "x",
			"heartbeat": Time.get_unix_time_from_system() - 11},
		"pid now reused by a live process, old heartbeat": {"pid": OS.get_process_id(), "token": "x",
			"heartbeat": Time.get_unix_time_from_system() - 3600},
	}
	for name: String in cases:
		var path := temp_path("svc_stale")
		var lock_dir := ProjectSettings.globalize_path(path + ".lock")
		DirAccess.make_dir_recursive_absolute(lock_dir)
		var f := FileAccess.open(lock_dir + "/owner.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(cases[name]))
		f.close()
		var svc := service(path)
		check_eq(svc.extract(DAHL, GRIEF, "core"), "", "%s: lock taken, write works" % name)
		svc.free()
		check(not DirAccess.dir_exists_absolute(lock_dir), "%s: lock released on exit" % name)


func test_fresh_lock_from_another_process_is_respected() -> void:
	# The pid is not ours and not one Godot started; only the heartbeat counts.
	var path := temp_path("svc_foreign")
	var lock_dir := ProjectSettings.globalize_path(path + ".lock")
	DirAccess.make_dir_recursive_absolute(lock_dir)
	var f := FileAccess.open(lock_dir + "/owner.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"pid": 2147480, "token": "other-game",
		"heartbeat": Time.get_unix_time_from_system() - 3}))
	f.close()
	var svc: Node = track(Service.new())
	check_has(svc.setup(RULES, path, "res://content/dialogue"), "in use", "live foreign owner respected")
	check_has(svc.extract(DAHL, GRIEF, "core"), "in use", "no write")
	check_eq(read_text(path), "", "nothing written")
	DirAccess.remove_absolute(lock_dir + "/owner.json")
	DirAccess.remove_absolute(lock_dir)


func test_live_lock_with_unreadable_owner_file_is_not_stolen() -> void:
	var path := temp_path("svc_garbled")
	var lock_dir := ProjectSettings.globalize_path(path + ".lock")
	DirAccess.make_dir_recursive_absolute(lock_dir)
	var f := FileAccess.open(lock_dir + "/owner.json", FileAccess.WRITE)
	f.store_string("{\"pid\": 12") # owner caught mid-heartbeat; file is fresh
	f.close()
	var svc: Node = track(Service.new())
	check_has(svc.setup(RULES, path, "res://content/dialogue"), "in use", "fresh but unreadable lock is respected")
	DirAccess.remove_absolute(lock_dir + "/owner.json")
	DirAccess.remove_absolute(lock_dir)


func test_lost_lock_stops_writing() -> void:
	var path := temp_path("svc_lost")
	var svc := service(path)
	var f := FileAccess.open(ProjectSettings.globalize_path(path + ".lock") + "/owner.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"pid": OS.get_process_id(), "token": "someone-else",
		"heartbeat": Time.get_unix_time_from_system()}))
	f.close()
	check_has(svc.extract(DAHL, GRIEF, "core"), "lost the save lock", "write refused")
	check_eq(read_text(path), "", "nothing written")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".lock") + "/owner.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".lock"))


func test_failed_write_turns_saving_off_and_emits_nothing() -> void:
	var path := temp_path("svc_fail")
	_temp_files.append(path + ".torn")
	var svc := service(path)
	var changed := changes_of(svc)
	svc._ledger._log.fault_write_bytes = 10
	check_has(svc.extract(DAHL, GRIEF, "core"), "saving is off until restart", "failure reported")
	check_eq(changed, [], "no npc_changed for an unconfirmed event")
	check_eq(svc.npc_state(DAHL).dialogue_state, "personal", "Dahl unchanged")
	check_has(svc.extract(DAHL, GRIEF, "core"), "saving is off", "still off")
	svc.free()
	var next := service(path)
	check_eq(next.npc_state(DAHL).dialogue_state, "personal", "restart: the failed event is not history")
	check_eq(next.extract(DAHL, GRIEF, "core"), "", "restart: saving works again")


func test_saved_despite_a_reported_error_counts_and_stops_saving() -> void:
	var path := temp_path("svc_saved_err")
	var svc := service(path)
	var changed := changes_of(svc)
	svc._ledger._log.fault_report_error = true
	check_eq(svc.extract(DAHL, GRIEF, "core"), "", "the extraction is on disk, so it counts")
	check_eq(changed, [DAHL], "scenes are told")
	check_eq(svc.npc_state(DAHL).dialogue_state, "cold_efficient", "Dahl goes cold")
	check_has(svc.buy_back(DAHL, GRIEF), "saving is off until restart", "but saving stops")
	svc.free()
	var next := service(path)
	check_eq(next.npc_state(DAHL).dialogue_state, "cold_efficient", "restart agrees with the running game")


func test_unknown_write_outcome_asks_for_a_restart() -> void:
	var path := temp_path("svc_unknown_outcome")
	var svc := service(path)
	var changed := changes_of(svc)
	svc._ledger._log.fault_unreadable = true
	check_has(svc.extract(DAHL, GRIEF, "core"), "restart required", "the player is told to restart")
	check_eq(changed, [], "no change announced while unknown")
	check_has(svc.buy_back(DAHL, GRIEF), "restart required", "every later write says the same")
	svc.free()
	var next := service(path)
	check_eq(next.npc_state(DAHL).dialogue_state, "cold_efficient", "after the restart the disk decides")


func test_unknown_npc_id_is_refused() -> void:
	var path := temp_path("svc_unknown")
	var svc := service(path)
	var changed := changes_of(svc)
	check_has(svc.extract("dahl_merchant", GRIEF, "core"), "unknown npc 'dahl_merchant'", "typo'd id")
	check_eq(changed, [], "nothing emitted")
	check_eq(read_text(path), "", "nothing written")


func test_dialogue_lookup_cannot_leave_the_dialogue_folder() -> void:
	# A JSON file one level above the dialogue dir, shaped like dialogue.
	var root := "user://test_tmp/traversal_%d" % Time.get_ticks_usec()
	var outside := root + "/secret.json"
	_temp_files.append(outside)
	write_text(outside, JSON.stringify({"personal": ["leaked"], "default": ["leaked"]}))
	var svc := service(temp_path("svc_traversal"), root + "/dialogue")
	check_eq(svc.dialogue_lines("../secret"), PackedStringArray(), "path traversal id returns nothing")
	check_eq(svc.dialogue_lines(""), PackedStringArray(), "empty id returns nothing")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(outside))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(root))


func test_broken_log_blocks_all_writes() -> void:
	var path := temp_path("svc_broken")
	write_text(path, "{not json\n")
	var svc: Node = track(Service.new())
	check_has(svc.setup(RULES, path, "res://content/dialogue"), "line 1: invalid JSON", "startup reports the log")
	check_has(svc.extract(DAHL, GRIEF, "core"), "invalid JSON", "extract refused")
	check_eq(read_text(path), "{not json\n", "broken log not appended to")


func test_broken_rules_block_all_writes() -> void:
	var svc: Node = track(Service.new())
	check_has(svc.setup("res://content/missing.json", temp_path("svc_norules"), "res://content/dialogue"),
		"not found", "startup reports the rules")
	check_has(svc.extract(DAHL, GRIEF, "core"), "not found", "extract refused")


func test_shipped_dahl_dialogue_covers_every_state() -> void:
	var path := "res://content/dialogue/%s.json" % DAHL
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check_eq(typeof(data), TYPE_DICTIONARY, "%s parses as an object" % path)
	if typeof(data) != TYPE_DICTIONARY:
		return
	var expected := ["cold_efficient", "personal", "restored_but_changed"]
	var keys: Array = data.keys()
	keys.sort()
	check_eq(keys, expected, "exactly the three Dahl states")
	var svc := service(temp_path("svc_real_dialogue"))
	var seen := {}
	for step in ["start", "extract", "buy_back"]:
		if step == "extract":
			svc.extract(DAHL, GRIEF, "core")
		elif step == "buy_back":
			svc.buy_back(DAHL, GRIEF)
		var state: String = svc.npc_state(DAHL).dialogue_state
		var lines: PackedStringArray = svc.dialogue_lines(DAHL)
		seen[state] = true
		check(lines.size() > 0, "real file has lines for '%s'" % state)
		for line in lines:
			check(not line.strip_edges().is_empty(), "no blank line in '%s'" % state)
	check_eq(seen.size(), 3, "walked through all three states")


func test_dialogue_lines_follow_dialogue_state() -> void:
	var dir := "user://test_tmp/dialogue_%d" % Time.get_ticks_usec()
	var file := dir + "/" + DAHL + ".json"
	_temp_files.append(file)
	write_text(file, JSON.stringify({
		"personal": ["She'd have liked you."],
		"cold_efficient": ["Price is the price."],
		"restored_but_changed": ["I remember her. It just sits differently now."],
	}))
	var svc := service(temp_path("svc_dialogue"), dir)
	check_eq(svc.dialogue_lines(DAHL), PackedStringArray(["She'd have liked you."]), "before")
	svc.extract(DAHL, GRIEF, "core")
	check_eq(svc.dialogue_lines(DAHL), PackedStringArray(["Price is the price."]), "extracted")
	svc.buy_back(DAHL, GRIEF)
	check_eq(svc.dialogue_lines(DAHL), PackedStringArray(["I remember her. It just sits differently now."]), "restored")
	check_eq(svc.dialogue_lines("npc.nobody"), PackedStringArray(), "no file means no lines")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
