extends Node
## The one API scenes use to change or read the Ledger (autoloaded as
## LedgerService). Writes go through the validating Ledger into the NDJSON log;
## reads return copies of the projections, so scenes can't change state directly.
##
## Single writer (Aashu, 2026-10-03; mechanism 2026-10-06): one running game owns
## the save. Each copy that wants it creates its own claim file in <save>.lock/
## and keeps it open for the whole session. Windows refuses to delete a file that
## a live process holds open, and frees it the moment that process exits or is
## killed. So a claim can only be cleared once its owner can no longer write; an
## owner that is suspended, asleep or has a wrong clock keeps its claim, and no
## timestamps are involved. After creating its claim a copy lists the folder
## again and backs off if it sees anyone else's, so two copies starting together
## can't both win (if both back off, both open read-only). Anyone who can't
## claim opens the save read-only.
## Holding the save itself open would not do: Godot opens files with read/write
## sharing, so others could still write; only deletion is refused. On Linux and
## macOS an open file can be deleted, so there the save always opens read-only.

signal npc_changed(npc_id: String)

const DEFAULT_RULES := "res://content/npc_rules.json"
const DEFAULT_LOG := "user://ledger.ndjson"
const DEFAULT_DIALOGUE_DIR := "res://content/dialogue"
## Script and test runs may only keep saves in here (see is_test_save()).
const TEST_DIR := "user://test_tmp"
## Used instead of the real save when started with `-- --ledger-test`.
const TEST_LOG := TEST_DIR + "/autoload_%d.ndjson"
const DISTRICT := "assessors_quarter"
## Tries before giving up when another copy claims at the same moment.
const CLAIM_ATTEMPTS := 3

## Non-empty if the rules or the saved log could not be loaded, or another
## running copy owns the save. While set, every write is refused with it.
var startup_error: String = ""
var log_path: String = ""

var _ledger: Ledger
var _rules: NpcRules
## The writer lock relies on Windows file semantics (see top). Tests may set it.
var platform: String = OS.get_name()
## Test-only: runs between creating our claim and checking for others.
var claim_check_hook: Callable

var _dialogue_dir: String = DEFAULT_DIALOGUE_DIR
## Our claim file, held open while we own the save; null otherwise.
var _claim: FileAccess
var _claim_name := ""


func _ready() -> void:
	if _ledger != null:
		return # already set up (tests call setup() directly)
	if is_demo():
		start_demo()
		return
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


## A release build of the short game has no disk log and never claims a save.
## Keep the production writer and --ledger-test paths independent.
func is_demo() -> bool:
	return OS.has_feature("after_hours") or OS.get_cmdline_user_args().has("--after-hours")


func start_demo() -> void:
	if not is_demo():
		return
	_rules = NpcRules.from_file(DEFAULT_RULES)
	_dialogue_dir = DEFAULT_DIALOGUE_DIR
	startup_error = _rules.load_error
	_ledger = Ledger.new(_rules)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_lock()


## Loads rules and replays the log. Returns "" or the reason it can't write.
## In a script or test run only a plain file under TEST_DIR is accepted, checked
## before any file is touched.
func setup(rules_path: String, p_log_path: String, dialogue_dir: String) -> String:
	if (is_script_run() or OS.get_cmdline_user_args().has("--ledger-test")) and not is_test_save(p_log_path):
		return _close("refused to open '%s' from a script or test run: only plain files under %s are allowed there" % [p_log_path, TEST_DIR])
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


## True if `path` is a plain file under TEST_DIR: spelled exactly like it (case
## aside on Windows), every name below it made of letters, digits, "_", "-" and
## inner dots, and no junction or symlink on the way. An allowlist on purpose:
## the real save has more names than any string check can know (\\?\ and
## volume-GUID prefixes, the C$ share, ::$DATA, junctions, hard links all open
## it; see tests/test_isolation.gd). Not covered: a hard link to the real save
## planted inside TEST_DIR itself, since Godot can't see link counts.
static func is_test_save(path: String) -> bool:
	var root := ProjectSettings.globalize_path(TEST_DIR).replace("\\", "/")
	var full := ProjectSettings.globalize_path(path).replace("\\", "/")
	if full.length() <= root.length() + 1 or full[root.length()] != "/":
		return false
	var head := full.substr(0, root.length())
	if (head.nocasecmp_to(root) if OS.get_name() == "Windows" else head.casecmp_to(root)) != 0:
		return false
	var plain := RegEx.create_from_string("^[A-Za-z0-9_-]([A-Za-z0-9_.-]*[A-Za-z0-9_-])?$")
	var at := root
	if _is_link(at):
		return false
	for part in full.substr(root.length() + 1).split("/"):
		if plain.search(part) == null:
			return false
		at = at.path_join(part)
		if _is_link(at):
			return false
	return true


static func _is_link(path: String) -> bool:
	var parent := DirAccess.open(path.get_base_dir())
	return parent != null and parent.is_link(path.get_file())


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


## Callers have checked _write_blocked(): a copy without the claim always has a
## startup_error, so only the claim's holder gets here.
func _record(event: MemoryEvent) -> String:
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


## "" if this instance now owns the save, else why not (and nothing is held).
func _take_lock() -> String:
	if platform != "Windows":
		return "the single-writer lock needs Windows; opened read-only"
	var dir := _lock_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	for attempt in CLAIM_ATTEMPTS:
		if attempt > 0:
			OS.delay_msec(randi_range(20, 150))
		# Claims (and pre-2026-10-06 owner.json files) left by copies that exited
		# or were killed can be deleted; a live copy's claim can't.
		for name in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(name))
		if not DirAccess.get_files_at(dir).is_empty():
			return "the save is in use by another running copy of LEDGER; opened read-only"
		var name := "%d-%d-%d.claim" % [OS.get_process_id(), Time.get_ticks_usec(), randi()]
		var claim := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
		if claim == null:
			return "could not create the save lock (%s); opened read-only" % error_string(FileAccess.get_open_error())
		claim.store_string(JSON.stringify({"pid": OS.get_process_id()})) # for people, not for the lock
		claim.flush()
		if claim_check_hook.is_valid():
			claim_check_hook.call()
		# Whoever lists second sees the other's claim (it can't be deleted), so
		# at most one copy finds only its own.
		var present := DirAccess.get_files_at(dir)
		if present.size() == 1 and present[0] == name:
			_claim = claim
			_claim_name = name
			return ""
		claim.close()
		DirAccess.remove_absolute(dir.path_join(name))
	return "another copy of LEDGER claimed the save at the same moment; opened read-only"


func _release_lock() -> void:
	if _claim != null:
		_claim.close()
		_claim = null
		DirAccess.remove_absolute(_lock_dir().path_join(_claim_name))
		DirAccess.remove_absolute(_lock_dir()) # only succeeds once it is empty
	_claim_name = ""
