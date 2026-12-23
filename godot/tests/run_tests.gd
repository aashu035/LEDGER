extends SceneTree
## Headless test runner. From the repo root: ./run_tests.ps1
## Exit code 0 only if at least one test ran, none failed, and the engine logged
## no errors or warnings (a script error inside a test would otherwise just
## abort that test silently and look like a pass).

const SUITES := [
	"res://tests/test_memory_event.gd",
	"res://tests/test_npc_rules.gd",
	"res://tests/test_ledger.gd",
	"res://tests/test_ledger_random.gd",
	"res://tests/test_ledger_persistence.gd",
	"res://tests/test_ledger_service.gd",
	"res://tests/test_isolation.gd",
	"res://tests/test_district_import.gd",
	"res://tests/test_scenes.gd",
	"res://tests/test_memory_echo.gd",
	"res://tests/test_player_physics.gd",
	"res://tests/test_assessment_economy.gd",
]


class EngineLog extends Logger:
	var problems: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var kind := "warning" if error_type == ERROR_TYPE_WARNING else "error"
		var text := rationale if not rationale.is_empty() else code
		_mutex.lock()
		problems.append("%s: %s (%s:%d)" % [kind, text, file, line])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--ledger-test"):
		# Without it LedgerService opens no save at all; refuse rather than run
		# every test against a closed service. ./run_tests.ps1 passes it.
		printerr("REFUSED: start the tests with `-- --ledger-test` (./run_tests.ps1 does) so they use a temp save.")
		quit(2)
		return
	# Run once the tree is live, so scenes added by a test get _ready() and
	# signals like a real game; from _initialize they would stay inert.
	_run.call_deferred()


func _run() -> void:
	var engine_log := EngineLog.new()
	OS.add_logger(engine_log)
	var passed := 0
	var failed := 0

	for suite_path: String in SUITES:
		var suite_name := suite_path.get_file().get_basename()
		var mark := engine_log.problems.size()
		var script := load(suite_path) as GDScript
		if script == null or not script.can_instantiate() or engine_log.problems.size() != mark:
			failed += 1
			print("FAIL  %s: could not load" % suite_name)
			for i in range(mark, engine_log.problems.size()):
				print("      - " + engine_log.problems[i])
			continue

		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			mark = engine_log.problems.size()
			var suite: TestCase = script.new()
			await suite.call(test_name)
			suite.cleanup()
			var problems := suite.failures.duplicate()
			for i in range(mark, engine_log.problems.size()):
				problems.append("engine " + engine_log.problems[i])
			if suite.checks == 0:
				problems.append("made no checks")
			if problems.is_empty():
				passed += 1
				print("PASS  %s::%s" % [suite_name, test_name])
			else:
				failed += 1
				print("FAIL  %s::%s" % [suite_name, test_name])
				for problem in problems:
					print("      - " + problem)

	OS.remove_logger(engine_log)
	var ok := failed == 0 and passed > 0
	print("RESULT: %d passed, %d failed -> %s" % [passed, failed, "OK" if ok else "FAILED"])
	quit(0 if ok else 1)
