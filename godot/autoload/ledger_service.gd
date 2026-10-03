extends Node
## The one API scenes use to change or read the Ledger (autoloaded as
## LedgerService). Writes go through the validating Ledger into the NDJSON log;
## reads return copies of the projections, so scenes can't change state directly.

signal npc_changed(npc_id: String)

const DEFAULT_RULES := "res://content/npc_rules.json"
const DEFAULT_LOG := "user://ledger.ndjson"
const DEFAULT_DIALOGUE_DIR := "res://content/dialogue"
const DISTRICT := "assessors_quarter"

## Non-empty if the rules or the saved log could not be loaded. While set,
## every write is refused with this message, so a broken log is never appended to.
var startup_error: String = ""

var _ledger: Ledger
var _rules: NpcRules
var _dialogue_dir: String = DEFAULT_DIALOGUE_DIR


func _ready() -> void:
	if _ledger != null:
		return # already set up (tests call setup() directly)
	var problem := setup(DEFAULT_RULES, DEFAULT_LOG, DEFAULT_DIALOGUE_DIR)
	if not problem.is_empty():
		push_error("LedgerService: " + problem)
	elif not _ledger.recovery_note.is_empty():
		push_warning("LedgerService: save repaired after a crash: " + _ledger.recovery_note)


## Loads rules and replays the log. Returns "" or the reason it could not start.
func setup(rules_path: String, log_path: String, dialogue_dir: String) -> String:
	_dialogue_dir = dialogue_dir
	_rules = NpcRules.from_file(rules_path)
	if not _rules.load_error.is_empty():
		_ledger = Ledger.new(NpcRules.new())
		startup_error = _rules.load_error
		return startup_error
	_ledger = Ledger.new(_rules, LedgerLog.new(log_path))
	startup_error = _ledger.load_from_log()
	return startup_error


## Returns "" on success, otherwise why nothing happened.
func extract(npc_id: String, memory_tag: String, weight_tier: String) -> String:
	if not startup_error.is_empty():
		return startup_error
	# Every NPC a scene can touch must exist in content, so a mistyped id fails
	# loudly instead of quietly recording events against a nobody.
	if not _rules.has_npc(npc_id):
		return "unknown npc '%s' (not in npc_rules.json)" % npc_id
	return _record(_new_event(npc_id, memory_tag, weight_tier, "extracted", ""))


## Buys back the currently extracted memory. Returns "" on success.
func buy_back(npc_id: String, memory_tag: String) -> String:
	if not startup_error.is_empty():
		return startup_error
	var original := _ledger.open_extraction(npc_id, memory_tag)
	if original == null:
		return "'%s' is not currently extracted from %s" % [memory_tag, npc_id]
	return _record(_new_event(npc_id, memory_tag, original.weight_tier, "bought_back", original.event_id))


## A copy of the NPC's current projection.
func npc_state(npc_id: String) -> NpcState:
	return _ledger.npc_state(npc_id)


## Lines for the NPC's current dialogue_state, from content/dialogue/<npc_id>.json.
## Empty if there is no file or no lines for that state yet.
func dialogue_lines(npc_id: String) -> PackedStringArray:
	# The id becomes part of a file path, so only ids defined in content are
	# accepted; anything else (e.g. "../save") never reaches the filesystem.
	if _rules == null or not _rules.has_npc(npc_id):
		return PackedStringArray()
	var path := "%s/%s.json" % [_dialogue_dir, npc_id]
	if not FileAccess.file_exists(path):
		return PackedStringArray()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("LedgerService: %s is not a JSON object" % path)
		return PackedStringArray()
	var lines: Variant = data.get(npc_state(npc_id).dialogue_state, [])
	if typeof(lines) != TYPE_ARRAY:
		push_error("LedgerService: %s: each state must map to a list of lines" % path)
		return PackedStringArray()
	return PackedStringArray(lines)


func _record(event: MemoryEvent) -> String:
	var problem := _ledger.record(event)
	if problem.is_empty():
		npc_changed.emit(event.target_id)
	return problem


func _new_event(npc_id: String, memory_tag: String, weight_tier: String,
		action: String, related_event_id: String) -> MemoryEvent:
	return MemoryEvent.from_dict({
		# Only this service writes the log and rejected events are never written,
		# so the next sequence number is always unused.
		"event_id": "evt-%06d" % (_ledger.event_count() + 1),
		"timestamp": str(int(Time.get_unix_time_from_system() * 1000.0)),
		"actor": "player",
		"target_id": npc_id,
		"memory_tag": memory_tag,
		"weight_tier": weight_tier,
		"action": action,
		"district": DISTRICT,
		"related_event_id": null if related_event_id.is_empty() else related_event_id,
	})
