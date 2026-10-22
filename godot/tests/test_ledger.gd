extends TestCase
## Ledger rules from the brief, TDD §3/§7 and Level Design §13, anchored on Dahl.

const DAHL := "npc.dahl_merchant"
const GRIEF := "grief.wife_death"

var rules := NpcRules.from_file("res://content/npc_rules.json")


func event(id: String, action: String, related: String = "", tag: String = GRIEF,
		target: String = DAHL, tier: String = "core") -> MemoryEvent:
	return MemoryEvent.from_dict({
		"event_id": id, "timestamp": id, "actor": "player", "target_id": target,
		"memory_tag": tag, "weight_tier": tier, "action": action,
		"district": "assessors_quarter", "related_event_id": null if related.is_empty() else related,
	})


func disk_ledger(path: String) -> Ledger:
	return Ledger.new(rules, LedgerLog.new(path))


## A new game on a path with no save yet, loaded like the game does before any write.
func new_game(path: String) -> Ledger:
	var ledger := disk_ledger(path)
	check_eq(ledger.load_from_log(), "", "new game starts")
	return ledger


func log_lines(path: String) -> PackedStringArray:
	return read_text(path).split("\n", false)


# --- The Dahl example -------------------------------------------------------

func test_dahl_before_any_event() -> void:
	var state := Ledger.new(rules).npc_state(DAHL)
	check_eq(state.dialogue_state, "personal", "baseline dialogue (Level Design §13)")
	check_eq(state.available_quests, PackedStringArray(["grief_errand"]), "grief errand on offer")
	check_eq(state.active_extracted_tags, PackedStringArray(), "nothing extracted")
	check_eq(state.mood_modifier, 0.0, "mood")


func test_dahl_extraction_goes_cold_and_errand_disappears() -> void:
	var ledger := Ledger.new(rules)
	check_eq(ledger.record(event("evt-001", "extracted")), "", "extraction accepted")
	var state := ledger.npc_state(DAHL)
	check_eq(state.dialogue_state, "cold_efficient", "dialogue_state")
	check_eq(state.active_extracted_tags, PackedStringArray([GRIEF]), "active_extracted_tags")
	check_eq(state.available_quests, PackedStringArray(), "grief_errand gone")
	check(is_equal_approx(state.mood_modifier, -0.4), "mood_modifier -0.4, got %s" % state.mood_modifier)
	check_eq(state.restored_tags, PackedStringArray(), "nothing restored")
	# The quest vanishes through the projection alone: no quest-failed event exists.
	check_eq(ledger.event_count(), 1, "the extraction is the only event")


func test_dahl_buy_back_is_restored_but_changed() -> void:
	var ledger := Ledger.new(rules)
	ledger.record(event("evt-001", "extracted"))
	check_eq(ledger.record(event("evt-002", "bought_back", "evt-001")), "", "buy-back accepted")
	var state := ledger.npc_state(DAHL)
	check_eq(state.dialogue_state, "restored_but_changed", "dialogue_state")
	check_eq(state.active_extracted_tags, PackedStringArray(), "no longer extracted")
	check_eq(state.restored_tags, PackedStringArray([GRIEF]), "restored_tags")
	check_eq(state.available_quests, PackedStringArray(), "errand stays lost (GDD: permanently)")


func test_buy_back_appends_and_never_rewrites_history() -> void:
	var path := temp_path("history")
	var ledger := new_game(path)
	var extraction := event("evt-001", "extracted")
	ledger.record(extraction)
	var first_line := log_lines(path)[0]
	ledger.record(event("evt-002", "bought_back", "evt-001"))
	var lines := log_lines(path)
	check_eq(lines.size(), 2, "two lines on disk")
	check_eq(lines[0], first_line, "extraction line untouched by the buy-back")
	check_eq(lines[0], extraction.to_json_line(), "extraction line is the event as recorded")
	var buy_back := MemoryEvent.from_json_line(lines[1])
	check_eq(buy_back.action, "bought_back", "second line is the buy-back")
	check_eq(buy_back.related_event_id, "evt-001", "buy-back links to the extraction")


# --- Rebuild ----------------------------------------------------------------

func test_projection_rebuilt_from_disk_matches_live_state() -> void:
	var path := temp_path("rebuild")
	var ledger := new_game(path)
	ledger.record(event("evt-001", "extracted"))
	check_eq(ledger.rebuild_states(), ledger.states_snapshot(), "rebuild == live after extraction")
	ledger.record(event("evt-002", "extracted", "", "violence.first_kill", "npc.rees", "significant"))
	ledger.record(event("evt-003", "bought_back", "evt-001"))
	var live := ledger.states_snapshot()
	check_eq(ledger.rebuild_states(), live, "rebuild == live after buy-back")

	var reloaded := disk_ledger(path)
	check_eq(reloaded.load_from_log(), "", "log reloads cleanly")
	check_eq(reloaded.event_count(), 3, "all events reloaded")
	check_eq(reloaded.states_snapshot(), live, "state from disk == live state")
	check_eq(reloaded.npc_state(DAHL).dialogue_state, "restored_but_changed", "Dahl after reload")


# --- Validation -------------------------------------------------------------

func test_duplicate_event_id_is_rejected_and_nothing_is_written() -> void:
	var path := temp_path("duplicate")
	var ledger := new_game(path)
	ledger.record(event("evt-001", "extracted"))
	var before := read_text(path)
	var problem := ledger.record(event("evt-001", "extracted", "", "joy.first_sale"))
	check_has(problem, "duplicate event_id 'evt-001'", "rejection reason")
	check_eq(read_text(path), before, "log file unchanged")
	check_eq(ledger.event_count(), 1, "event count unchanged")
	check_eq(ledger.npc_state(DAHL).active_extracted_tags, PackedStringArray([GRIEF]), "state unchanged")


func test_buy_back_must_reference_a_real_matching_extraction() -> void:
	var cases := [
		["no link", event("bb", "bought_back"), "must reference the extraction"],
		["unknown link", event("bb", "bought_back", "evt-999"), "unknown event 'evt-999'"],
		["links a deposit", event("bb", "bought_back", "dep-1"), "must reference an extraction, not 'deposited'"],
		["wrong tag", event("bb", "bought_back", "evt-001", "joy.first_sale"), "does not match extraction 'evt-001'"],
		["wrong target", event("bb", "bought_back", "evt-001", GRIEF, "npc.rees"), "does not match extraction 'evt-001'"],
		["wrong tier", event("bb", "bought_back", "evt-001", GRIEF, DAHL, "mundane"), "weight_tier does not match"],
	]
	for case: Array in cases:
		var ledger := Ledger.new(rules)
		ledger.record(event("evt-001", "extracted"))
		ledger.record(event("dep-1", "deposited", "", "joy.first_sale"))
		var before := ledger.states_snapshot()
		check_has(ledger.record(case[1]), case[2], case[0])
		check_eq(ledger.event_count(), 2, "%s: nothing recorded" % case[0])
		check_eq(ledger.states_snapshot(), before, "%s: state unchanged" % case[0])


func test_second_buy_back_of_same_extraction_is_rejected() -> void:
	var ledger := Ledger.new(rules)
	ledger.record(event("evt-001", "extracted"))
	var buy_back := event("evt-002", "bought_back", "evt-001")
	ledger.record(buy_back)
	check_has(ledger.record(buy_back), "duplicate event_id 'evt-002'", "exact replay")
	check_has(ledger.record(event("evt-003", "bought_back", "evt-001")), "already bought back", "new id, same extraction")
	check_eq(ledger.event_count(), 2, "no second mutation")


func test_cannot_extract_a_memory_that_is_already_gone() -> void:
	var ledger := Ledger.new(rules)
	ledger.record(event("evt-001", "extracted"))
	check_has(ledger.record(event("evt-002", "extracted")), "already extracted", "double extraction")
	check_eq(ledger.event_count(), 1, "nothing recorded")


func test_one_extraction_per_memory() -> void:
	var path := temp_path("once")
	var ledger := new_game(path)
	ledger.record(event("evt-001", "extracted"))
	ledger.record(event("evt-002", "bought_back", "evt-001"))
	var before := read_text(path)
	check_has(ledger.record(event("evt-003", "extracted")), "one extraction per memory", "re-extraction refused")
	check_eq(read_text(path), before, "nothing written")
	check_eq(ledger.npc_state(DAHL).dialogue_state, "restored_but_changed", "Dahl stays restored")
	check_eq(ledger.record(event("evt-003", "extracted", "", "joy.first_sale")), "", "a different memory is fine")


func test_log_with_re_extraction_refuses_to_load() -> void:
	var path := temp_path("reextract_log")
	var lines := [
		event("evt-001", "extracted").to_json_line(),
		event("evt-002", "bought_back", "evt-001").to_json_line(),
		event("evt-003", "extracted").to_json_line(),
	]
	write_text(path, "\n".join(lines) + "\n")
	var ledger := disk_ledger(path)
	check_has(ledger.load_from_log(), "line 3:", "load names the offending line")
	check_eq(ledger.event_count(), 0, "nothing loaded")


func test_projection_still_replays_extract_buy_back_extract() -> void:
	# Validation forbids this sequence, but the reducer must stay correct if the
	# rule is ever relaxed (e.g. a story beat that re-takes a memory).
	var events: Array[MemoryEvent] = [
		event("evt-001", "extracted"),
		event("evt-002", "bought_back", "evt-001"),
		event("evt-003", "extracted"),
	]
	var state: Dictionary = NpcProjection.rebuild(events, rules)[DAHL].to_dict()
	check_eq(state["active_extracted_tags"], PackedStringArray([GRIEF]), "extracted again")
	check_eq(state["restored_tags"], PackedStringArray(), "no longer counts as restored")
	check_eq(state["dialogue_state"], "cold_efficient", "cold again")
	check(is_equal_approx(state["mood_modifier"], -0.8), "mood applied twice, got %s" % state["mood_modifier"])
	events.append(event("evt-004", "bought_back", "evt-003"))
	state = NpcProjection.rebuild(events, rules)[DAHL].to_dict()
	check_eq(state["dialogue_state"], "restored_but_changed", "restored again")
	check_eq(state["restored_tags"], PackedStringArray([GRIEF]), "restored_tags again")


func test_malformed_event_is_rejected() -> void:
	var ledger := Ledger.new(rules)
	var bad_action := event("evt-001", "forgot")
	var bad_tier := event("evt-002", "extracted", "", GRIEF, DAHL, "huge")
	var no_target := event("evt-003", "extracted", "", GRIEF, "")
	check_has(ledger.record(bad_action), "unknown action", "action")
	check_has(ledger.record(bad_tier), "unknown weight_tier", "tier")
	check_has(ledger.record(no_target), "field 'target_id' is empty", "target")
	check_eq(ledger.event_count(), 0, "nothing recorded")


# --- Loading a log that breaks the rules --------------------------------------

func test_load_rejects_a_hand_edited_log() -> void:
	var path := temp_path("tampered")
	var line := event("evt-001", "extracted").to_json_line()
	write_text(path, line + "\n" + line + "\n")
	var ledger := disk_ledger(path)
	var problem := ledger.load_from_log()
	check_has(problem, "line 2: duplicate event_id 'evt-001'", "reason names the line")
	check_eq(ledger.event_count(), 0, "nothing loaded")
	check_eq(ledger.npc_state(DAHL).dialogue_state, "personal", "Dahl untouched")


func test_load_rejects_a_malformed_line() -> void:
	var path := temp_path("malformed")
	write_text(path, event("evt-001", "extracted").to_json_line() + "\n{not json\n")
	var ledger := disk_ledger(path)
	check_has(ledger.load_from_log(), "line 2: invalid JSON", "reason names the line")
	check_eq(ledger.event_count(), 0, "nothing loaded")


# --- Crash during a write -----------------------------------------------------

func test_torn_last_line_is_set_aside_and_save_still_loads() -> void:
	var path := temp_path("torn")
	_temp_files.append(path + ".torn")
	var first := event("evt-001", "extracted").to_json_line()
	var second := event("evt-002", "bought_back", "evt-001").to_json_line()
	write_text(path, first + "\n" + second.substr(0, 40)) # crash mid-write, no newline
	var ledger := disk_ledger(path)
	check_eq(ledger.load_from_log(), "", "save loads")
	check_has(ledger.recovery_note, "moved an unconfirmed final line", "repair reported")
	check_eq(ledger.event_count(), 1, "complete event kept, torn one dropped")
	check_eq(read_text(path), first + "\n", "file cut back to the last complete line")
	check_eq(read_text(path + ".torn"), second.substr(0, 40) + "\n", "fragment kept in .torn, not deleted")
	check_eq(ledger.record(event("evt-002", "bought_back", "evt-001")), "", "can write again")
	var reloaded := disk_ledger(path)
	check_eq(reloaded.load_from_log(), "", "reloads after the repair")
	check_eq(reloaded.npc_state(DAHL).dialogue_state, "restored_but_changed", "state after repair and write")
	check_eq(reloaded.recovery_note, "", "nothing to repair the second time")


func test_complete_event_without_newline_is_quarantined_not_kept() -> void:
	# Aashu 2026-10-03: a line without "\n" was never confirmed, even if it is a
	# whole valid event, so it must not become history.
	var path := temp_path("no_newline")
	_temp_files.append(path + ".torn")
	var first := event("evt-001", "extracted").to_json_line()
	write_text(path, first) # crash between the line and its "\n"
	var ledger := disk_ledger(path)
	check_eq(ledger.load_from_log(), "", "save loads")
	check_has(ledger.recovery_note, "moved an unconfirmed final line", "repair reported")
	check_eq(ledger.event_count(), 0, "unconfirmed event not in history")
	check_eq(ledger.npc_state(DAHL).dialogue_state, "personal", "Dahl untouched")
	check_eq(read_text(path + ".torn"), first + "\n", "kept in .torn for diagnosis")


func test_whole_file_torn_loads_empty() -> void:
	var path := temp_path("all_torn")
	_temp_files.append(path + ".torn")
	write_text(path, "{\"event_id\":\"ev")
	var ledger := disk_ledger(path)
	check_eq(ledger.load_from_log(), "", "loads")
	check_eq(ledger.event_count(), 0, "no events")
	check_eq(read_text(path), "", "file emptied, fragment in .torn")


func test_broken_line_that_ends_in_newline_still_refuses() -> void:
	# Not a torn write (append ends every line with "\n"): someone edited the save.
	var path := temp_path("edited_tail")
	var first := event("evt-001", "extracted").to_json_line()
	write_text(path, first + "\n{not json\n")
	var ledger := disk_ledger(path)
	check_has(ledger.load_from_log(), "line 2: invalid JSON", "still refused")
	check_eq(read_text(path), first + "\n{not json\n", "file untouched")


# --- Isolation ----------------------------------------------------------------

func test_other_targets_leave_dahl_alone() -> void:
	var ledger := Ledger.new(rules)
	ledger.record(event("evt-001", "extracted", "", "violence.first_kill", "npc.rees", "significant"))
	check_eq(ledger.npc_state(DAHL).to_dict(), rules.baseline(DAHL).to_dict(), "Dahl still at baseline")
	check_eq(ledger.npc_state("npc.rees").active_extracted_tags, PackedStringArray(["violence.first_kill"]), "Rees tracked")


func test_callers_cannot_rewrite_history_or_state() -> void:
	var ledger := Ledger.new(rules)
	var extraction := event("evt-001", "extracted")
	ledger.record(extraction)
	extraction.memory_tag = "tampered"
	check_eq(ledger.events()[0].memory_tag, GRIEF, "recorded event is a copy")
	ledger.events()[0].action = "bought_back"
	check_eq(ledger.events()[0].action, "extracted", "events() hands out copies")
	var state := ledger.npc_state(DAHL)
	state.dialogue_state = "tampered"
	state.add_to(&"available_quests", "grief_errand")
	check_eq(ledger.npc_state(DAHL).dialogue_state, "cold_efficient", "npc_state() hands out copies")
	check_eq(ledger.npc_state(DAHL).available_quests, PackedStringArray(), "quests unchanged")
