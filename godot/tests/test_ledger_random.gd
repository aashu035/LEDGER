extends TestCase
## Random event sequences checked against a separate, deliberately simple model
## of the rules, to catch cases nobody wrote a hand test for. Fixed seed, so a
## failure is reproducible; the message prints the seed, run and event.

const SEED := 20261003
const RUNS := 120
const STEPS := 40
const TARGETS := ["npc.dahl_merchant", "npc.rees", "npc.x"]
const TAGS := ["grief.wife_death", "joy.first_sale", "fear.dark"]
const TIERS := ["mundane", "significant", "core", "huge"]
const ACTIONS := ["extracted", "extracted", "bought_back", "bought_back", "deposited", "stolen", "forgot"]

var rng := RandomNumberGenerator.new()
var rules := NpcRules.from_file("res://content/npc_rules.json")


func test_random_sequences_match_the_reference_rules() -> void:
	rng.seed = SEED
	var mismatches := 0
	for run in RUNS:
		var path := temp_path("random_%d" % run)
		var ledger := Ledger.new(rules, LedgerLog.new(path))
		ledger.load_from_log() # a new game: no save yet
		var model := _new_model()
		var lines := 0
		for step in STEPS:
			var e := _random_event(model)
			var expected := _model_accepts(e, model)
			var got := ledger.record(e)
			var now := read_text(path).split("\n", false).size()
			var where := "seed %d run %d step %d %s" % [SEED, run, step, e.to_json_line()]
			if (got == "") != expected:
				mismatches += 1
				if mismatches <= 5:
					check(false, "%s: model %s, ledger '%s'" % [where, "accepts" if expected else "rejects", got])
			if got == "":
				check_eq(now, lines + 1, "%s: one line per accepted event" % where)
				_model_apply(e, model)
			else:
				check_eq(now, lines, "%s: rejected event wrote nothing" % where)
			lines = now
		check_eq(ledger.rebuild_states(), ledger.states_snapshot(), "run %d: rebuild == live" % run)
		var reloaded := Ledger.new(rules, LedgerLog.new(path))
		check_eq(reloaded.load_from_log(), "", "run %d: reloads" % run)
		check_eq(reloaded.states_snapshot(), ledger.states_snapshot(), "run %d: reload == live" % run)
		# Independent prediction of every NPC's state, not just the decisions.
		for target: String in model["state"]:
			var want: Dictionary = model["state"][target]
			var got := reloaded.npc_state(target)
			var where := "run %d %s" % [run, target]
			check_eq(got.dialogue_state, want["dialogue"], "%s dialogue" % where)
			check_eq(got.active_extracted_tags, _sorted(want["active"]), "%s active tags" % where)
			check_eq(got.restored_tags, _sorted(want["restored"]), "%s restored tags" % where)
			check_eq(got.available_quests, _sorted(want["quests"]), "%s quests" % where)
			check(is_equal_approx(got.mood_modifier, want["mood"]), "%s mood %s vs %s" % [where, got.mood_modifier, want["mood"]])
	check_eq(mismatches, 0, "decisions that differ from the model (of %d)" % (RUNS * STEPS))


func test_random_crash_points_never_brick_the_save() -> void:
	rng.seed = SEED + 1
	for run in 40:
		var path := temp_path("crash_%d" % run)
		_temp_files.append(path + ".torn")
		var ledger := Ledger.new(rules, LedgerLog.new(path))
		ledger.load_from_log() # a new game: no save yet
		var model := _new_model()
		for step in 15:
			var e := _random_event(model)
			if ledger.record(e) == "":
				_model_apply(e, model)
		var original := ledger.events()
		var full := FileAccess.get_file_as_bytes(path)
		if full.is_empty():
			continue
		# Cut the file at a random byte, as if the last write was interrupted.
		var cut := rng.randi_range(1, full.size())
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(full.slice(0, cut))
		f.close()
		# Exactly the events whose whole line, "\n" included, survived the cut.
		var expected := []
		var end := 0
		for e in original:
			end += (e.to_json_line() + "\n").to_utf8_buffer().size()
			if end <= cut:
				expected.append(e.to_dict())
		var where := "run %d cut at byte %d of %d" % [run, cut, full.size()]
		var after := Ledger.new(rules, LedgerLog.new(path))
		check_eq(after.load_from_log(), "", "%s: save loads" % where)
		check_eq(after.events().map(func(x): return x.to_dict()), expected, "%s: exactly the confirmed events" % where)
		var kept := full.slice(0, full.slice(0, cut).rfind(10) + 1)
		check_eq(FileAccess.get_file_as_bytes(path), kept, "%s: save is the confirmed bytes" % where)
		var tail := full.slice(kept.size(), cut)
		if not tail.is_empty():
			check_eq(FileAccess.get_file_as_bytes(path + ".torn"), tail + PackedByteArray([10]), "%s: tail in .torn" % where)


## Random calls through LedgerService (the API scenes use) with hostile ids,
## tags and tiers, checked against a model built only from canon: Dahl holds
## one core memory, extract once, buy back once.
func test_random_service_calls_with_hostile_input() -> void:
	rng.seed = SEED + 2
	var npcs := ["npc.dahl_merchant", "npc.dahl_merchant", "../", "/", "\\", "", "npc.unknown",
		"NPC.DAHL_MERCHANT", "npc.dahl_merchant ", "npc.dahl_merchant\n", "a".repeat(3000), "npc.dahl_merchant/../x"]
	var tags := ["grief.wife_death", "grief.wife_death", "grief.wife_death ", "grief.Wife_death",
		"grief/wife_death", "grief..wife_death", "", "../x", "joy.first_sale", "t".repeat(3000), "grief.wife_death\t"]
	var tiers := ["core", "core", "mundane", "significant", "huge", "", "CORE"]
	var Service := preload("res://autoload/ledger_service.gd")
	var path := temp_path("svc_random")
	var svc: Node = track(Service.new())
	check_eq(svc.setup("res://content/npc_rules.json", path, "res://content/dialogue"), "", "service starts")
	var dahl := "fresh" # fresh -> extracted -> restored (canon + one-per-memory)
	var lines := 0
	for step in 300:
		var npc: String = npcs[rng.randi_range(0, npcs.size() - 1)]
		var tag: String = tags[rng.randi_range(0, tags.size() - 1)]
		var is_dahl_grief := npc == "npc.dahl_merchant" and tag == "grief.wife_death"
		var expect_ok: bool
		var got: String
		if rng.randf() < 0.6:
			var tier: String = tiers[rng.randi_range(0, tiers.size() - 1)]
			expect_ok = is_dahl_grief and tier == "core" and dahl == "fresh"
			got = svc.extract(npc, tag, tier)
			if expect_ok:
				dahl = "extracted"
		else:
			expect_ok = is_dahl_grief and dahl == "extracted"
			got = svc.buy_back(npc, tag)
			if expect_ok:
				dahl = "restored"
		var where := "seed %d step %d (%s, %s)" % [SEED + 2, step, npc.left(20).c_escape(), tag.left(20).c_escape()]
		check_eq(got == "", expect_ok, "%s accepted? got '%s'" % [where, got])
		lines += 1 if expect_ok else 0
		check_eq(read_text(path).split("\n", false).size(), lines, "%s lines on disk" % where)
		check_eq(svc.npc_state("npc.dahl_merchant").dialogue_state,
			{"fresh": "personal", "extracted": "cold_efficient", "restored": "restored_but_changed"}[dahl], "%s Dahl" % where)
		if npc != "npc.dahl_merchant":
			check_eq(svc.dialogue_lines(npc), PackedStringArray(), "%s no dialogue file read" % where)
	svc.free()
	var again: Node = track(Service.new())
	check_eq(again.setup("res://content/npc_rules.json", path, "res://content/dialogue"), "", "reloads")
	check_eq(again.npc_state("npc.dahl_merchant").dialogue_state,
		{"fresh": "personal", "extracted": "cold_efficient", "restored": "restored_but_changed"}[dahl], "Dahl after reload")


func _random_event(model: Dictionary) -> MemoryEvent:
	var known: Array = model["ids"].keys()
	var related: Variant = null
	var r := rng.randf()
	if r < 0.6 and not known.is_empty():
		related = known[rng.randi_range(0, known.size() - 1)]
	elif r < 0.7:
		related = "missing"
	var e := MemoryEvent.from_dict({
		"event_id": "e%d" % rng.randi_range(0, 60), # small range, so duplicate ids happen
		"timestamp": "0", "actor": "player",
		"target_id": TARGETS[rng.randi_range(0, TARGETS.size() - 1)],
		"memory_tag": TAGS[rng.randi_range(0, TAGS.size() - 1)],
		"weight_tier": TIERS[rng.randi_range(0, TIERS.size() - 1)],
		"action": ACTIONS[rng.randi_range(0, ACTIONS.size() - 1)],
		"district": "assessors_quarter", "related_event_id": related,
	})
	# Half the time, aim at the linked event exactly (same target, tag, tier), so
	# plausible buy-backs and re-extractions are common, not just random noise.
	if related is String and model["ids"].has(related) and rng.randf() < 0.5:
		var o: Dictionary = model["ids"][related]
		e.target_id = o["target"]
		e.memory_tag = o["tag"]
		e.weight_tier = o["tier"]
	return e


## The rules, restated as plainly as possible and independently of Ledger.
func _model_accepts(e: MemoryEvent, m: Dictionary) -> bool:
	if not e.action in ["extracted", "deposited", "bought_back", "stolen"]:
		return false
	if not e.weight_tier in ["mundane", "significant", "core"]:
		return false
	if m["ids"].has(e.event_id):
		return false
	var key := e.target_id + "|" + e.memory_tag
	if e.action == "bought_back":
		if not m["ids"].has(e.related_event_id):
			return false
		var o: Dictionary = m["ids"][e.related_event_id]
		if o["action"] != "extracted" or o["target"] != e.target_id \
				or o["tag"] != e.memory_tag or o["tier"] != e.weight_tier:
			return false
		return m["open"].get(key, "") == e.related_event_id
	if e.related_event_id != "" and not m["ids"].has(e.related_event_id):
		return false
	return not (e.action == "extracted" and m["ever"].has(key))


func _model_apply(e: MemoryEvent, m: Dictionary) -> void:
	m["ids"][e.event_id] = {"action": e.action, "target": e.target_id, "tag": e.memory_tag, "tier": e.weight_tier}
	var key := e.target_id + "|" + e.memory_tag
	if e.action == "extracted":
		m["open"][key] = e.event_id
		m["ever"][key] = true
	elif e.action == "bought_back":
		m["open"].erase(key)
	# NPC state, written from canon (TDD §7, Level Design §13), not from NpcProjection.
	if not m["state"].has(e.target_id):
		var dahl := e.target_id == "npc.dahl_merchant"
		m["state"][e.target_id] = {"dialogue": "personal" if dahl else "default", "mood": 0.0,
			"active": [], "restored": [], "quests": ["grief_errand"] if dahl else []}
	var s: Dictionary = m["state"][e.target_id]
	if e.action == "extracted":
		if not e.memory_tag in s["active"]:
			s["active"].append(e.memory_tag)
		s["restored"].erase(e.memory_tag)
		if e.target_id == "npc.dahl_merchant" and e.memory_tag == "grief.wife_death":
			s["dialogue"] = "cold_efficient"
			s["mood"] -= 0.4
			s["quests"].erase("grief_errand")
	elif e.action == "bought_back":
		s["active"].erase(e.memory_tag)
		if not e.memory_tag in s["restored"]:
			s["restored"].append(e.memory_tag)
		s["dialogue"] = "restored_but_changed"


func _new_model() -> Dictionary:
	return {"ids": {}, "open": {}, "ever": {}, "state": {}}


func _sorted(values: Array) -> PackedStringArray:
	var out := PackedStringArray(values)
	out.sort()
	return out
