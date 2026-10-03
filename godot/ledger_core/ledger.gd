class_name Ledger
extends RefCounted
## The only way state changes: validate an event, append it to the log (L1),
## then update the projections (L2). Presentation (L3) reads copies from here.

var _rules: NpcRules
var _log: LedgerLog # null = in-memory only
var _events: Array[MemoryEvent] = []
var _by_id := {} # event_id -> MemoryEvent
## One open extraction per target+tag: "target_id|memory_tag" -> event_id.
## A buy-back closes it, which is how a second buy-back gets rejected.
var _open_extractions := {}
## Every target+tag ever extracted -> first extraction's event_id.
## One extraction per memory: a bought-back memory can't be taken again.
var _ever_extracted := {}
var _states := {} # target_id -> NpcState
## Set by load_from_log() when it repaired a crash-torn last line; "" otherwise.
var recovery_note: String = ""


func _init(rules: NpcRules, ledger_log: LedgerLog = null) -> void:
	_rules = rules
	_log = ledger_log


## Replays the existing log through the same validation as record().
## Returns "" or the first problem; on failure the ledger is left empty,
## because a log that breaks the rules must not become game state.
func load_from_log() -> String:
	_clear()
	recovery_note = ""
	if _log == null:
		return ""
	recovery_note = _log.recover_torn_tail()
	for entry in _log.read_entries():
		var event: MemoryEvent = entry["event"]
		var problem := validate(event)
		if not problem.is_empty():
			_clear()
			return "%s line %d: %s" % [_log.path, entry["line"], problem]
		_accept(event)
	return ""


## Returns "" on success, otherwise why the event was rejected (nothing written).
func record(event: MemoryEvent) -> String:
	var problem := validate(event)
	if not problem.is_empty():
		return problem
	var stored := event.copy()
	if _log != null:
		var err := _log.append(stored)
		if err != OK:
			return "could not write ledger log: %s" % error_string(err)
	_accept(stored)
	return ""


func validate(event: MemoryEvent) -> String:
	var problem := event.shape_error()
	if not problem.is_empty():
		return problem
	if _by_id.has(event.event_id):
		return "duplicate event_id '%s'" % event.event_id
	var open_key := _key(event.target_id, event.memory_tag)
	if event.action == "bought_back":
		if event.related_event_id.is_empty():
			return "buy-back must reference the extraction it reverses"
		if not _by_id.has(event.related_event_id):
			return "buy-back references unknown event '%s'" % event.related_event_id
		var original: MemoryEvent = _by_id[event.related_event_id]
		if original.action != "extracted":
			return "buy-back must reference an extraction, not '%s'" % original.action
		if original.target_id != event.target_id or original.memory_tag != event.memory_tag:
			return "buy-back target/tag does not match extraction '%s'" % original.event_id
		if original.weight_tier != event.weight_tier:
			return "buy-back weight_tier does not match extraction '%s'" % original.event_id
		if _open_extractions.get(open_key, "") != original.event_id:
			return "extraction '%s' was already bought back" % original.event_id
		return ""
	if not event.related_event_id.is_empty() and not _by_id.has(event.related_event_id):
		return "references unknown event '%s'" % event.related_event_id
	if event.action == "extracted" and _open_extractions.has(open_key):
		return "'%s' is already extracted from %s (event '%s')" % [
			event.memory_tag, event.target_id, _open_extractions[open_key]]
	if event.action == "extracted" and _ever_extracted.has(open_key):
		return "'%s' was already extracted from %s once (event '%s'); one extraction per memory" % [
			event.memory_tag, event.target_id, _ever_extracted[open_key]]
	return ""


## Current projection for a target, as a copy. Untouched targets get their baseline.
func npc_state(target_id: String) -> NpcState:
	if _states.has(target_id):
		return (_states[target_id] as NpcState).copy()
	return _rules.baseline(target_id)


## The extraction a buy-back of target+tag would have to reference (a copy),
## or null if that memory is not currently extracted.
func open_extraction(target_id: String, memory_tag: String) -> MemoryEvent:
	var event_id: String = _open_extractions.get(_key(target_id, memory_tag), "")
	if event_id.is_empty():
		return null
	return (_by_id[event_id] as MemoryEvent).copy()


func event_count() -> int:
	return _events.size()


## Copies of every event, in log order (for audit and debugging, not live reads).
func events() -> Array[MemoryEvent]:
	var out: Array[MemoryEvent] = []
	for event in _events:
		out.append(event.copy())
	return out


## The incrementally maintained projections: target_id -> Dictionary.
func states_snapshot() -> Dictionary:
	return _to_dicts(_states)


## Projections recomputed from the full event list: target_id -> Dictionary.
## Must always equal states_snapshot(); the tests hold it to that.
func rebuild_states() -> Dictionary:
	return _to_dicts(NpcProjection.rebuild(_events, _rules))


func _accept(event: MemoryEvent) -> void:
	_events.append(event)
	_by_id[event.event_id] = event
	var open_key := _key(event.target_id, event.memory_tag)
	if event.action == "extracted":
		_open_extractions[open_key] = event.event_id
		_ever_extracted[open_key] = event.event_id
	elif event.action == "bought_back":
		_open_extractions.erase(open_key)
	if not _states.has(event.target_id):
		_states[event.target_id] = _rules.baseline(event.target_id)
	NpcProjection.apply(_states[event.target_id], event, _rules)


func _clear() -> void:
	_events.clear()
	_by_id.clear()
	_open_extractions.clear()
	_ever_extracted.clear()
	_states.clear()


static func _key(target_id: String, memory_tag: String) -> String:
	return target_id + "|" + memory_tag


static func _to_dicts(states: Dictionary) -> Dictionary:
	var out := {}
	for target_id: String in states:
		out[target_id] = (states[target_id] as NpcState).to_dict()
	return out
