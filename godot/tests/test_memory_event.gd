extends TestCase
## MemoryEvent <-> NDJSON line.


func _sample(related: String) -> MemoryEvent:
	return MemoryEvent.from_dict({
		"event_id": "evt-001", "timestamp": "0", "actor": "player",
		"target_id": "npc.dahl_merchant", "memory_tag": "grief.wife_death",
		"weight_tier": "core", "action": "extracted", "district": "assessors_quarter",
		"related_event_id": null if related.is_empty() else related,
	})


func test_round_trip_without_related_event() -> void:
	var event := _sample("")
	check_eq(event.shape_error(), "", "sample is well-formed")
	var line := event.to_json_line()
	check_has(line, "\"related_event_id\":null", "missing link is written as JSON null")
	check(not line.contains("\n"), "one event is one line")
	var parsed := MemoryEvent.from_json_line(line)
	check_eq(parsed.shape_error(), "", "parsed line is well-formed")
	check_eq(parsed.to_dict(), event.to_dict(), "round trip")


func test_round_trip_with_related_event() -> void:
	var event := _sample("evt-000")
	var parsed := MemoryEvent.from_json_line(event.to_json_line())
	check_eq(parsed.related_event_id, "evt-000", "link survives the round trip")
	check_eq(parsed.to_dict(), event.to_dict(), "round trip")


func test_bad_lines_are_reported_not_dropped() -> void:
	var good := _sample("").to_dict()
	var missing := good.duplicate()
	missing.erase("district")
	var extra := good.duplicate()
	extra["mood"] = "sad"
	var wrong_type := good.duplicate()
	wrong_type["weight_tier"] = 3
	var cases := {
		"{not json": "invalid JSON",
		"[1, 2]": "not a JSON object",
		JSON.stringify(missing): "missing field 'district'",
		JSON.stringify(extra): "unknown field 'mood'",
		JSON.stringify(wrong_type): "field 'weight_tier' must be a string",
	}
	for line: String in cases:
		check_has(MemoryEvent.from_json_line(line).shape_error(), cases[line], line)


func test_unknown_action_and_tier_are_rejected() -> void:
	var event := _sample("")
	event.action = "forgot"
	check_has(event.shape_error(), "unknown action 'forgot'", "action")
	event = _sample("")
	event.weight_tier = "huge"
	check_has(event.shape_error(), "unknown weight_tier 'huge'", "tier")
	event = _sample("")
	event.target_id = ""
	check_has(event.shape_error(), "field 'target_id' is empty", "target")
