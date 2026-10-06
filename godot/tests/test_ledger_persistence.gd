extends TestCase
## The persistence contract (Aashu, 2026-10-03):
## - an event joins history only after its write is confirmed;
## - a failed or unconfirmed write turns saving off for the rest of the session;
## - a last line without "\n" is never history: it goes to .torn as raw bytes;
## - complete lines are checked before any repair, and are never rewritten;
## - recovery is idempotent.

const DAHL := "npc.dahl_merchant"
const GRIEF := "grief.wife_death"

var rules := NpcRules.from_file("res://content/npc_rules.json")


func event(id: String, action: String, related := "", tag := GRIEF) -> MemoryEvent:
	return MemoryEvent.from_dict({"event_id": id, "timestamp": "0", "actor": "player",
		"target_id": DAHL, "memory_tag": tag, "weight_tier": "core", "action": action,
		"district": "assessors_quarter", "related_event_id": null if related.is_empty() else related})


func put_bytes(path: String, data: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(data)
	f.close()


func get_bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func line_bytes(e: MemoryEvent) -> PackedByteArray:
	return (e.to_json_line() + "\n").to_utf8_buffer()


func loaded(path: String) -> Ledger:
	var l := Ledger.new(rules, LedgerLog.new(path))
	check_eq(l.load_from_log(), "", "%s loads" % path.get_file())
	return l


func test_failed_write_at_every_point_never_becomes_history() -> void:
	var e2 := event("e2", "bought_back", "e1")
	var full := line_bytes(e2).size()
	for written in [0, 1, full / 2, full - 2, full - 1]: # full - 1 = whole line except "\n"
		var path := temp_path("fail_%d" % written)
		_temp_files.append(path + ".torn")
		var ledger := Ledger.new(rules, LedgerLog.new(path))
		ledger.load_from_log()
		check_eq(ledger.record(event("e1", "extracted")), "", "e1 saved")
		var good := get_bytes(path)
		var state_before := ledger.states_snapshot()

		ledger._log.fault_write_bytes = written
		var problem := ledger.record(e2)
		var where := "[%d of %d bytes written]" % [written, full]
		check_has(problem, "saving is off until restart", "%s write reported as failed" % where)
		check_eq(ledger.event_count(), 1, "%s e2 not in memory" % where)
		check_eq(ledger.states_snapshot(), state_before, "%s state unchanged" % where)
		check_has(ledger.record(event("e3", "extracted", "", "joy.first_sale")), "saving is off", "%s next write refused" % where)
		check_eq(get_bytes(path), good + line_bytes(e2).slice(0, written), "%s nothing more written" % where)

		# Next start: only the confirmed history, byte for byte.
		var restarted := loaded(path)
		check_eq(restarted.event_count(), 1, "%s restart keeps exactly e1" % where)
		check_eq(get_bytes(path), good, "%s save cut back to confirmed bytes" % where)
		var torn := get_bytes(path + ".torn")
		if written > 0:
			check_eq(torn, line_bytes(e2).slice(0, written) + PackedByteArray([10]), "%s raw fragment in .torn" % where)
		else:
			check(torn.is_empty(), "%s nothing to quarantine" % where)
		# Idempotent: a second recovery changes nothing.
		var again := loaded(path)
		check_eq(again.events().map(func(x): return x.to_dict()), restarted.events().map(func(x): return x.to_dict()), "%s same history" % where)
		check_eq(get_bytes(path), good, "%s save unchanged by second load" % where)
		check_eq(get_bytes(path + ".torn"), torn, "%s .torn unchanged by second load" % where)
		check_eq(again.record(event("e2b", "bought_back", "e1")), "", "%s writing works after restart" % where)


## Aashu, 2026-10-06: the same event must never be absent for the running game
## and present for the next load (or the other way round). Each case breaks one
## write differently; "saved" null means the outcome can't be known, so the game
## must say so and ask for a restart instead of guessing.
func test_running_game_and_next_load_agree_on_every_write_outcome() -> void:
	var e2 := event("e2", "bought_back", "e1")
	var full := line_bytes(e2).size()
	var cases := [
		{"name": "clean write", "fault": {}, "saved": true, "off": false},
		{"name": "every byte landed but a write error was reported", "fault": {"fault_report_error": true}, "saved": true, "off": true},
		{"name": "nothing landed", "fault": {"fault_write_bytes": 0}, "saved": false, "off": true},
		{"name": "all but the newline landed", "fault": {"fault_write_bytes": full - 1}, "saved": false, "off": true},
		{"name": "half landed and an error was reported", "fault": {"fault_write_bytes": full / 2, "fault_report_error": true}, "saved": false, "off": true},
		{"name": "the file can't be read back", "fault": {"fault_unreadable": true}, "saved": null, "off": true},
		{"name": "other bytes appeared after the line", "fault": {"fault_extra_bytes": '{"x":1'.to_utf8_buffer()}, "saved": null, "off": true},
	]
	for c: Dictionary in cases:
		var path := temp_path("agree")
		_temp_files.append(path + ".torn")
		var ledger := loaded(path)
		check_eq(ledger.record(event("e1", "extracted")), "", "%s: e1 saved" % c.name)
		for key: String in c.fault:
			ledger._log.set(key, c.fault[key])
		var problem := ledger.record(e2)
		var in_game := ledger.event_count() == 2
		var next := Ledger.new(rules, LedgerLog.new(path))
		var on_disk := next.load_from_log().is_empty() and next.event_count() == 2
		if c.saved == null:
			check_has(problem, "restart required", "%s: says it can't tell" % c.name)
			check(not in_game, "%s: not shown as saved before the restart" % c.name)
		else:
			check_eq(in_game, c.saved, "%s: running game has e2" % c.name)
			check_eq(on_disk, c.saved, "%s: next load has e2" % c.name)
			check_eq(problem.is_empty(), c.saved, "%s: record() returned '%s'" % [c.name, problem])
		check_eq(not ledger.write_error.is_empty(), c.off, "%s: saving off" % c.name)
		if c.off:
			check(not ledger.record(event("e3", "extracted", "", "joy.first_sale")).is_empty(), "%s: next write refused" % c.name)


func test_write_refused_if_someone_else_changed_the_save() -> void:
	var path := temp_path("external")
	var ledger := loaded(path)
	ledger.record(event("e1", "extracted"))
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_buffer(line_bytes(event("x1", "deposited", "", "joy.first_sale")))
	f.close()
	var before := get_bytes(path)
	check_has(ledger.record(event("e2", "bought_back", "e1")), "saving is off", "size mismatch detected")
	check_eq(get_bytes(path), before, "nothing appended")
	check_eq(ledger.event_count(), 1, "state unchanged")


func test_bad_complete_line_blocks_repair_and_file_is_untouched() -> void:
	var path := temp_path("dup_and_torn")
	var e1 := line_bytes(event("e1", "extracted"))
	var data := e1 + e1 + line_bytes(event("e2", "bought_back", "e1")).slice(0, 20)
	put_bytes(path, data)
	var ledger := Ledger.new(rules, LedgerLog.new(path))
	check_has(ledger.load_from_log(), "line 2: duplicate event_id", "refused")
	check_eq(get_bytes(path), data, "file byte-identical")
	check(not FileAccess.file_exists(path + ".torn"), "no .torn written")
	check_has(ledger.record(event("e9", "extracted", "", "joy.first_sale")), "duplicate event_id", "writes blocked")


func test_invalid_utf8_line_is_refused_without_touching_bytes() -> void:
	var path := temp_path("utf8_mid")
	var data := line_bytes(event("e1", "extracted")) + PackedByteArray([0xFF, 0xFE, 10]) \
		+ line_bytes(event("e2", "bought_back", "e1")).slice(0, 15)
	put_bytes(path, data)
	var ledger := Ledger.new(rules, LedgerLog.new(path))
	check_has(ledger.load_from_log(), "line 2: line is not valid UTF-8", "refused")
	check_eq(get_bytes(path), data, "file byte-identical, nothing re-encoded")


func test_torn_inside_a_multibyte_character_keeps_raw_bytes() -> void:
	var path := temp_path("utf8_tail")
	_temp_files.append(path + ".torn")
	var e1 := line_bytes(event("e1", "extracted"))
	var accented := line_bytes(event("e2", "extracted", "", "joy.café"))
	var cut := accented.find(0xC3) + 1 # first byte of "é" only
	put_bytes(path, e1 + accented.slice(0, cut))
	var ledger := loaded(path)
	check_eq(ledger.event_count(), 1, "e1 kept")
	check_eq(get_bytes(path), e1, "save is exactly e1")
	check_eq(get_bytes(path + ".torn"), accented.slice(0, cut) + PackedByteArray([10]), ".torn holds the raw bytes")


func test_repair_that_cannot_write_tmp_leaves_save_untouched() -> void:
	var path := temp_path("tmp_blocked")
	_temp_files.append(path + ".torn")
	var data := line_bytes(event("e1", "extracted")) + "{\"event_id\":\"e2".to_utf8_buffer()
	put_bytes(path, data)
	var blocker := ProjectSettings.globalize_path(path + ".tmp")
	DirAccess.make_dir_absolute(blocker) # a folder where .tmp should go
	var ledger := Ledger.new(rules, LedgerLog.new(path))
	check_has(ledger.load_from_log(), "could not open", "load refused")
	check_eq(get_bytes(path), data, "save untouched")
	check_has(ledger.record(event("e9", "extracted", "", "joy.first_sale")), "could not open", "writes blocked")
	DirAccess.remove_absolute(blocker)


func test_repair_that_cannot_write_torn_leaves_save_untouched() -> void:
	var path := temp_path("torn_blocked")
	var data := line_bytes(event("e1", "extracted")) + "{\"event_id\":\"e2".to_utf8_buffer()
	put_bytes(path, data)
	var blocker := ProjectSettings.globalize_path(path + ".torn")
	DirAccess.make_dir_absolute(blocker)
	var ledger := Ledger.new(rules, LedgerLog.new(path))
	check_has(ledger.load_from_log(), "could not open", "load refused")
	check_eq(get_bytes(path), data, "save untouched")
	DirAccess.remove_absolute(blocker)


func test_line_endings_and_blank_lines_still_load() -> void:
	var path := temp_path("endings")
	var e1 := event("e1", "extracted").to_json_line()
	var e2 := event("e2", "bought_back", "e1").to_json_line()
	put_bytes(path, (e1 + "\r\n\n" + e2 + "  \n\n").to_utf8_buffer())
	var before := get_bytes(path)
	var ledger := loaded(path)
	check_eq(ledger.event_count(), 2, "both events")
	check_eq(get_bytes(path), before, "nothing rewritten")


func test_nul_byte_line_is_refused() -> void:
	var path := temp_path("nul")
	var data := line_bytes(event("e1", "extracted")) + PackedByteArray([0x7B, 0x00, 0x7D, 10])
	put_bytes(path, data)
	check_has(Ledger.new(rules, LedgerLog.new(path)).load_from_log(), "line 2: line is not valid UTF-8", "refused")
	check_eq(get_bytes(path), data, "untouched")
