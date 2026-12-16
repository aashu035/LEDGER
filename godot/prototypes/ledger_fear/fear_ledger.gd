class_name FearLedger
extends RefCounted

## Small, process-local ledger for the fear prototype. It never touches user://.
## With no explicit target in detail, events belong to Dahl (the only NPC here).

const DAHL_ID := "npc.dahl_merchant"
const STATE_PERSONAL := "personal"
const STATE_COLD := "cold_efficient"
const STATE_RESTORED := "restored_but_changed"

const EXTRACTION_KINDS := ["extract", "extraction", "extracted", "memory_extracted"]
const RETURN_KINDS := ["return", "returned", "buy_back", "bought_back", "restored"]
const TARGET_KEYS := ["npc_id", "target_id", "npc", "target"]

var _events: Array[Dictionary] = []


func record(kind: String, detail: Dictionary = {}) -> void:
	_events.append({
		"kind": kind,
		"detail": detail.duplicate(true),
	})


func has_event(kind: String) -> bool:
	for event in _events:
		if event["kind"] == kind:
			return true
	return false


func dahl_state() -> String:
	var state := STATE_PERSONAL
	for event in _events:
		var detail: Dictionary = event["detail"]
		if not _targets_dahl(detail):
			continue

		var kind := String(event["kind"]).to_lower()
		if kind in EXTRACTION_KINDS:
			state = STATE_COLD
		elif kind in RETURN_KINDS and state == STATE_COLD:
			state = STATE_RESTORED
	return state


func _targets_dahl(detail: Dictionary) -> bool:
	for key in TARGET_KEYS:
		if not detail.has(key):
			continue
		var target := String(detail[key]).to_lower()
		return target in [DAHL_ID, "dahl", "merchant"]
	return true
