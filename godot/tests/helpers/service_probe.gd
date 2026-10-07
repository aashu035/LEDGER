extends SceneTree
## Child process for test_isolation.gd (always started with APPDATA pointed at a
## scratch folder): reports which save LedgerService opened. With --try-setup it
## also tries to open the "real" save under several spellings, plus any given
## after --also, and to write to it. For each it first reports whether a plain
## read-only open reaches the planted save, so a refusal can't be mistaken for
## a spelling that simply leads nowhere.

const Service := preload("res://autoload/ledger_service.gd")


func _initialize() -> void:
	_report.call_deferred()


func _report() -> void:
	var svc := root.get_node("LedgerService")
	print("AUTOLOAD log='%s' error='%s'" % [svc.log_path, svc.startup_error])
	var args := OS.get_cmdline_user_args()
	if args.has("--try-setup"):
		var real := ProjectSettings.globalize_path(Service.DEFAULT_LOG)
		var spellings: Array = [Service.DEFAULT_LOG, real, real.to_upper(), real.replace("/", "\\"),
				"user://./ledger.ndjson", "user://test_tmp/../ledger.ndjson"]
		var also := args.find("--also")
		if also != -1:
			spellings.append_array(args.slice(also + 1))
		for spelling: String in spellings:
			var probe := FileAccess.open(spelling, FileAccess.READ)
			var opens := probe != null and probe.get_line().begins_with('{"action"')
			if probe != null:
				probe.close()
			var other: Node = Service.new()
			var error: String = other.setup(Service.DEFAULT_RULES, spelling, Service.DEFAULT_DIALOGUE_DIR)
			var write: String = other.extract("npc.dahl_merchant", "grief.wife_death", "core")
			print("SETUP %s -> opens=%s log='%s' error='%s' write='%s'" % [spelling, opens, other.log_path, error, write])
			other.free()
	quit()
