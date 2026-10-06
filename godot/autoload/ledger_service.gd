extends Node
## The one API scenes use to change or read the Ledger (autoloaded as
## LedgerService). Writes go through the validating Ledger into the NDJSON log;
## reads return copies of the projections, so scenes can't change state directly.
##
## Single writer (Aashu, 2026-10-03): one running game owns the save through a
## lock directory next to it. Creating a directory is atomic (it fails if it
## exists), so two instances can't both take it. The owner refreshes a heartbeat
## every HEARTBEAT_SEC; a lock is stale only when the heartbeat is older than
## LOCK_STALE_SEC. (Not by pid: on Windows, OS.is_process_running() only knows
## processes Godot started, so it reports every other game copy as dead. A
## heartbeat also makes reused pids irrelevant.) After a crash the save is
## read-only for up to LOCK_STALE_SEC. Anyone who can't take the lock opens the
## save read-only.

signal npc_changed(npc_id: String)

const DEFAULT_RULES := "res://content/npc_rules.json"
const DEFAULT_LOG := "user://ledger.ndjson"
const DEFAULT_DIALOGUE_DIR := "res://content/dialogue"
## Used instead of the real save when started with `-- --ledger-test`.
const TEST_LOG := "user://test_tmp/autoload_%d.ndjson"
const DISTRICT := "assessors_quarter"
const HEARTBEAT_SEC := 2.0
const LOCK_STALE_SEC := 10.0

## Non-empty if the rules or the saved log could not be loaded, or another
## running copy owns the save. While set, every write is refused with it.
var startup_error: String = ""
var log_path: String = ""

var _ledger: Ledger
var _rules: NpcRules
var _dialogue_dir: String = DEFAULT_DIALOGUE_DIR
var _lock_token: String = ""
var _since_heartbeat := 0.0


func _ready() -> void:
	if _ledger != null:
		return # already set up (tests call setup() directly)
	var save := DEFAULT_LOG
	if OS.get_cmdline_user_args().has("--ledger-test"):
		# One temp save per process, so parallel test runs don't share a lock.
		save = TEST_LOG % OS.get_process_id()
		for leftover in [save, save + ".torn"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(leftover))
	elif is_script_run():
		# Tests and tools start with --script. Without an explicit test save they
		# get no save at all: the real one belongs to the game only.
		var reason := _close("started with --script but without `-- --ledger-test`; no save opened (the real save is only for the game)")
		push_error("LedgerService: " + reason)
		return
	var problem := setup(DEFAULT_RULES, save, DEFAULT_DIALOGUE_DIR)
	if not problem.is_empty():
		push_error("LedgerService: " + problem)
	elif not _ledger.recovery_note.is_empty():
		push_warning("LedgerService: save repaired after a crash: " + _ledger.recovery_note)


func _process(delta: float) -> void:
	if _lock_token.is_empty():
		return
	_since_heartbeat += delta
	if _since_heartbeat >= HEARTBEAT_SEC:
		_since_heartbeat = 0.0
		if not _owns_lock() or _write_owner() != OK:
			_lose_lock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_lock()


## Loads rules and replays the log. Returns "" or the reason it can't write.
## In a script or test run the real save is refused before any file is touched.
func setup(rules_path: String, p_log_path: String, dialogue_dir: String) -> String:
	if (is_script_run() or OS.get_cmdline_user_args().has("--ledger-test")) and is_real_save(p_log_path):
		return _close("refused to open the real save (%s) from a script or test run" % DEFAULT_LOG)
	_release_lock()
	log_path = p_log_path
	_dialogue_dir = dialogue_dir
	_rules = NpcRules.from_file(rules_path)
	if not _rules.load_error.is_empty():
		_ledger = Ledger.new(NpcRules.new())
		startup_error = _rules.load_error
		return startup_error
	_ledger = Ledger.new(_rules, LedgerLog.new(log_path))
	var lock_problem := _take_lock()
	startup_error = _ledger.load_from_log(lock_problem.is_empty())
	if startup_error.is_empty() and not lock_problem.is_empty():
		startup_error = lock_problem
	return startup_error


## True when Godot was started to run a script (`--script`/`-s`, e.g. the test
## runner or a tool) rather than the game. The game's main loop has no script.
static func is_script_run() -> bool:
	var args := OS.get_cmdline_args()
	var loop := Engine.get_main_loop()
	return args.has("--script") or args.has("-s") or (loop != null and loop.get_script() != null)


## True if `path` names the real save, however it is spelled.
static func is_real_save(path: String) -> bool:
	return _comparable(path) == _comparable(DEFAULT_LOG)


static func _comparable(path: String) -> String:
	var full := ProjectSettings.globalize_path(path).replace("\\", "/").simplify_path()
	return full.to_lower() if OS.get_name() == "Windows" else full


## Opens nothing and refuses every write with `reason` (which it returns).
func _close(reason: String) -> String:
	_release_lock()
	log_path = ""
	_rules = NpcRules.new()
	_ledger = Ledger.new(_rules)
	startup_error = reason
	return reason


## Returns "" on success, otherwise why nothing happened. The memory must be
## declared for this NPC in npc_rules.json with exactly this tier; tags are
## matched exactly, never trimmed or case-folded.
func extract(npc_id: String, memory_tag: String, weight_tier: String) -> String:
	var blocked := _write_blocked()
	if not blocked.is_empty():
		return blocked
	# Every NPC a scene can touch must exist in content, so a mistyped id fails
	# loudly instead of quietly recording events against a nobody.
	if not _rules.has_npc(npc_id):
		return "unknown npc '%s' (not in npc_rules.json)" % npc_id
	var declared := _rules.memory_tier(npc_id, memory_tag)
	if declared.is_empty():
		return "%s holds no memory '%s' (not declared in npc_rules.json)" % [npc_id, memory_tag]
	if declared != weight_tier:
		return "'%s' is a %s memory, not %s" % [memory_tag, declared, weight_tier]
	return _record(_new_event(npc_id, memory_tag, weight_tier, "extracted", ""))


## Buys back the currently extracted memory. Returns "" on success.
func buy_back(npc_id: String, memory_tag: String) -> String:
	var blocked := _write_blocked()
	if not blocked.is_empty():
		return blocked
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


## Why no write can happen this session ("" if writing works). Checked first,
## so the player sees "restart required" rather than a misleading reason.
func _write_blocked() -> String:
	if not startup_error.is_empty():
		return startup_error
	return _ledger.write_error


func _record(event: MemoryEvent) -> String:
	if not _owns_lock():
		_lose_lock()
		return startup_error
	var problem := _ledger.record(event)
	if problem.is_empty():
		npc_changed.emit(event.target_id)
	return problem


func _new_event(npc_id: String, memory_tag: String, weight_tier: String,
		action: String, related_event_id: String) -> MemoryEvent:
	return MemoryEvent.from_dict({
		# Only the lock owner writes, and any failed write stops writing for the
		# session, so the next sequence number is always unused.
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


# --- Single-writer lock -------------------------------------------------------

func _lock_dir() -> String:
	return ProjectSettings.globalize_path(log_path + ".lock")


func _owner_file() -> String:
	return _lock_dir() + "/owner.json"


## "" if this instance now owns the save, else why not (and nothing is taken).
func _take_lock() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(log_path.get_base_dir()))
	for attempt in 2:
		var err := DirAccess.make_dir_absolute(_lock_dir())
		if err == OK:
			_lock_token = "%d-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec(), randi()]
			if _write_owner() != OK:
				_lock_token = ""
				DirAccess.remove_absolute(_lock_dir())
				return "could not write the save lock; opened read-only"
			_since_heartbeat = 0.0
			return ""
		if err != ERR_ALREADY_EXISTS:
			return "could not create the save lock (%s); opened read-only" % error_string(err)
		var owner := _read_owner()
		if not _is_stale(owner):
			return "the save is in use by another running copy of LEDGER (pid %s); opened read-only" % owner.get("pid", "?")
		# Stale: remove it only if it still belongs to the same dead owner.
		if _read_owner() != owner:
			continue
		DirAccess.remove_absolute(_owner_file())
		DirAccess.remove_absolute(_lock_dir())
	return "could not take the save lock; opened read-only"


func _is_stale(owner: Dictionary) -> bool:
	var now := Time.get_unix_time_from_system()
	if owner.is_empty():
		# Unreadable or missing owner file: judge by the newest timestamp we have.
		var stamp := FileAccess.get_modified_time(_owner_file())
		if stamp == 0:
			stamp = FileAccess.get_modified_time(_lock_dir())
		return stamp != 0 and now - stamp > LOCK_STALE_SEC
	return now - float(owner.get("heartbeat", 0.0)) > LOCK_STALE_SEC


func _read_owner() -> Dictionary:
	if not FileAccess.file_exists(_owner_file()):
		return {}
	# A half-written owner file is normal (heartbeat mid-write), so parse quietly.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_owner_file())) != OK:
		return {}
	return json.data if typeof(json.data) == TYPE_DICTIONARY else {}


func _write_owner() -> Error:
	var f := FileAccess.open(_owner_file(), FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"pid": OS.get_process_id(), "token": _lock_token,
		"heartbeat": Time.get_unix_time_from_system()}))
	f.flush()
	var err := f.get_error()
	f.close()
	return err


func _owns_lock() -> bool:
	return not _lock_token.is_empty() and _read_owner().get("token", "") == _lock_token


## Someone else holds the lock now: stop writing for the rest of the session.
func _lose_lock() -> void:
	_lock_token = ""
	if startup_error.is_empty():
		startup_error = "lost the save lock to another running copy of LEDGER; saving is off until restart"
	if _ledger != null and _ledger.write_error.is_empty():
		_ledger.write_error = startup_error


func _release_lock() -> void:
	if _owns_lock():
		DirAccess.remove_absolute(_owner_file())
		DirAccess.remove_absolute(_lock_dir())
	_lock_token = ""
