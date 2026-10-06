extends SceneTree
## Child process for test_isolation.gd (always started with APPDATA pointed at a
## scratch folder): reports which save LedgerService opened. With --try-setup it
## also tries to open the "real" save under several spellings and to write to it.

const Service := preload("res://autoload/ledger_service.gd")


func _initialize() -> void:
	_report.call_deferred()


func _report() -> void:
	var svc := root.get_node("LedgerService")
	print("AUTOLOAD log='%s' error='%s'" % [svc.log_path, svc.startup_error])
	if OS.get_cmdline_user_args().has("--try-setup"):
		var real := ProjectSettings.globalize_path(Service.DEFAULT_LOG)
		for spelling: String in [Service.DEFAULT_LOG, real, real.to_upper(), real.replace("/", "\\"),
				"user://./ledger.ndjson", "user://test_tmp/../ledger.ndjson"]:
			var other: Node = Service.new()
			var error: String = other.setup(Service.DEFAULT_RULES, spelling, Service.DEFAULT_DIALOGUE_DIR)
			var write: String = other.extract("npc.dahl_merchant", "grief.wife_death", "core")
			print("SETUP %s -> log='%s' error='%s' write='%s'" % [spelling, other.log_path, error, write])
			other.free()
	quit()
