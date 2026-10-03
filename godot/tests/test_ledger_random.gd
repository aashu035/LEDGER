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
		var model := {"ids": {}, "open": {}, "ever": {}}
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
	check_eq(mismatches, 0, "decisions that differ from the model (of %d)" % (RUNS * STEPS))


func test_random_crash_points_never_brick_the_save() -> void:
	rng.seed = SEED + 1
	for run in 40:
		var path := temp_path("crash_%d" % run)
		_temp_files.append(path + ".torn")
		var ledger := Ledger.new(rules, LedgerLog.new(path))
		var model := {"ids": {}, "open": {}, "ever": {}}
		for step in 15:
			var e := _random_event(model)
			if ledger.record(e) == "":
				_model_apply(e, model)
		var full := read_text(path)
		if full.is_empty():
			continue
		# Cut the file at a random byte, as if the last write was interrupted.
		var cut := rng.randi_range(1, full.length())
		write_text(path, full.substr(0, cut))
		var after := Ledger.new(rules, LedgerLog.new(path))
		check_eq(after.load_from_log(), "", "run %d cut at byte %d of %d: save loads" % [run, cut, full.length()])
		var complete := full.substr(0, cut).count("\n")
		check(after.event_count() >= complete, "run %d: kept every complete line (%d of %d)" % [run, after.event_count(), complete])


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
