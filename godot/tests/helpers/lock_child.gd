extends SceneTree
## Child process for the single-writer tests in test_ledger_service.gd.
## Args: -- --ledger-test <mode> <save path> <signal folder>
## - hold: take the save, write ready_<pid> (setup result), wait for "go", then
##   extract Dahl's memory and write done_<pid> (extract result).
## - race: write waiting_<pid>, wait for "start", take the save, extract if it
##   owns it, write result_<pid> ("OWNER <extract result>" or "READONLY <why>"),
##   then stay alive a little so later starters meet a live claim.

const Service := preload("res://autoload/ledger_service.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[1]
	var save := args[2]
	var signals := args[3]
	var pid := OS.get_process_id()
	var svc: Node = Service.new()
	if mode == "race":
		_put(signals, "waiting_%d" % pid, "")
		_wait_for(signals.path_join("start"), 30000)
	var error: String = svc.setup(Service.DEFAULT_RULES, save, Service.DEFAULT_DIALOGUE_DIR)
	if mode == "hold":
		_put(signals, "ready_%d" % pid, error)
		_wait_for(signals.path_join("go"), 60000)
		_put(signals, "done_%d" % pid, svc.extract("npc.dahl_merchant", "grief.wife_death", "core"))
	else:
		var line := "READONLY " + error
		if error.is_empty():
			line = "OWNER " + svc.extract("npc.dahl_merchant", "grief.wife_death", "core")
		_put(signals, "result_%d" % pid, line)
		OS.delay_msec(1500)
	svc.free()
	quit()


## Written under a temporary name first, so the parent never reads half a file.
func _put(dir: String, name: String, text: String) -> void:
	var f := FileAccess.open(dir.path_join(name + ".part"), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(dir.path_join(name + ".part"), dir.path_join(name))


func _wait_for(path: String, timeout_ms: int) -> void:
	var until := Time.get_ticks_msec() + timeout_ms
	while not FileAccess.file_exists(path) and Time.get_ticks_msec() < until:
		OS.delay_msec(1)
