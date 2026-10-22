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
## Set by load_from_log() when it set aside an unconfirmed last line; "" otherwise.
var recovery_note: String = ""
## Non-empty once the log can't be trusted for writing (failed load, failed or
## unconfirmed write). Every later record() is refused with it until restart.
var write_error: String = ""


func _init(rules: NpcRules, ledger_log: LedgerLog = null) -> void:
	_rules = rules
	_log = ledger_log


## Replays the existing log through the same validation as record().
## Order matters: every complete line is checked first without touching the file;
## only if all pass is an unconfirmed last line (no "\n") moved to .torn. A
## complete line is never repaired, and an unconfirmed one never becomes history.
## With allow_repair false (another instance owns the save) the file is never
## changed and writing stays disabled.
## Returns "" or the problem; on failure the ledger is left empty.
func load_from_log(allow_repair: bool = true) -> String:
	_clear()
	recovery_note = ""
	write_error = ""
	if _log == null:
		return ""
	var scan := _log.scan()
	if not scan["read_error"].is_empty():
		# Never treated as empty: nothing is loaded, written or repaired.
		return _fail_load("%s: %s" % [_log.path, scan["read_error"]])
	for entry: Dictionary in scan["entries"]:
		var event: MemoryEvent = entry["event"]
		var problem := validate(event)
		if not problem.is_empty():
			return _fail_load("%s line %d: %s" % [_log.path, entry["line"], problem])
		_accept(event)
	var tail: int = scan["tail_offset"]
	if tail >= 0:
		var tail_size: int = scan["bytes"].size() - tail
		if not allow_repair:
			recovery_note = "unconfirmed final line (%d bytes) left in place" % tail_size
			write_error = "save has an unconfirmed final line and can't be repaired read-only"
			return ""
		var failure := _log.quarantine_tail(tail, scan["bytes"])
		if not failure.is_empty():
			return _fail_load("%s: %s" % [_log.path, failure])
		recovery_note = "moved an unconfirmed final line (%d bytes) to %s.torn" % [tail_size, _log.path.get_file()]
	_log.mark_loaded()
	return ""


## Returns "" if the event is saved, otherwise why not. The state follows what
## the file holds, read back after the write, so this game and the next load
## always agree on whether the event exists:
## - saved: it joins the state (if the disk reported trouble on the way, writing
##   still stops for the session);
## - not saved: it does not join, and writing stops for the session, so no later
##   event can land on top of a fragment;
## - unknown: it does not join, writing stops, and the message says to restart,
##   since only a fresh load can tell.
func record(event: MemoryEvent) -> String:
	if not write_error.is_empty():
		return write_error
	var problem := validate(event)
	if not problem.is_empty():
		return problem
	var stored := event.copy()
	if _log != null:
		var outcome := _log.append(stored)
		if outcome == LedgerLog.UNKNOWN:
			write_error = "could not tell whether the last change was saved (%s); saving is off, restart required" % _log.last_problem
			return write_error
		if outcome == LedgerLog.NOT_SAVED:
			write_error = "could not save to the ledger log (%s); saving is off until restart" % _log.last_problem
			return write_error
		if not _log.last_problem.is_empty():
			write_error = "the ledger log reported a problem after saving (%s); saving is off until restart" % _log.last_problem
	_accept(stored)
	return ""


func _fail_load(message: String) -> String:
	_clear()
	write_error = message
	return message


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
