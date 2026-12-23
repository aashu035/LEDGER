extends SceneTree

const EconomyScript := preload("res://assessment_economy.gd")
## Manual/CI smoke runner for the standalone sandbox project.
## This project has no autoloads and never opens the main game's save.

var _checks := 0
var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed := load("res://assessment_economy_demo.tscn") as PackedScene
	if packed == null:
		_failures.append("demo scene did not load")
		_finish()
		return

	var demo := packed.instantiate() as Control
	if demo == null:
		_failures.append("demo scene root is not a Control")
		_finish()
		return
	root.add_child(demo)
	await process_frame

	var deposit := _button(demo, "DepositButton")
	var settle := _button(demo, "SettleButton")
	var capacity := _button(demo, "CapacityButton")
	var savings := _button(demo, "ReserveButton")
	var reset := _button(demo, "ResetButton")
	var economy := demo.get("_economy") as EconomyScript
	var reserve_value := demo.find_child("ReserveValue", true, false) as Label

	_check(economy != null, "screen creates its in-memory economy")
	_check(deposit != null and settle != null and capacity != null and savings != null and reset != null,
		"all five controls exist")
	_check(reserve_value != null, "reserve balance label exists")
	if economy == null or deposit == null or settle == null or capacity == null or savings == null or reset == null or reserve_value == null:
		demo.queue_free()
		_finish()
		return

	var initial := economy.snapshot()
	_check(initial["wallet_marks"] == 0 and initial["account_due"] == 6, "initial account state")
	_check(not deposit.disabled and settle.disabled and capacity.disabled and savings.disabled,
		"only deposit is enabled at start")

	deposit.emit_signal("pressed")
	var after_deposit := economy.snapshot()
	_check(after_deposit["wallet_marks"] == 12 and after_deposit["account_due"] == 6,
		"deposit button credits 12 marks")
	_check(settle.disabled == false and capacity.disabled and savings.disabled,
		"settlement unlocks before either choice")
	_check(economy.transactions().size() == 1, "deposit creates one ephemeral receipt")

	settle.emit_signal("pressed")
	var after_settlement := economy.snapshot()
	_check(after_settlement["wallet_marks"] == 6 and after_settlement["account_due"] == 0,
		"account button charges six and leaves six")
	_check(not capacity.disabled and not savings.disabled, "both choices unlock after settlement")

	savings.emit_signal("pressed")
	var after_savings := economy.snapshot()
	_check(after_savings["reserved_marks"] == 6 and not after_savings["buyback_available"],
		"reserve branch holds six without unlocking a buy-back")
	_check(reserve_value.text == "MARKS IN RESERVE: 6", "reserve label reflects held marks")
	_check(capacity.disabled and savings.disabled, "choice closes after savings decision")

	reset.emit_signal("pressed")
	economy = demo.get("_economy") as EconomyScript
	var after_reset := economy.snapshot()
	_check(after_reset["wallet_marks"] == 0 and after_reset["account_due"] == 6,
		"reset creates a fresh sandbox state")
	_check(economy.transactions().is_empty(), "reset clears only in-memory receipts")

	deposit.emit_signal("pressed")
	settle.emit_signal("pressed")
	capacity.emit_signal("pressed")
	var after_capacity := economy.snapshot()
	_check(after_capacity["wallet_marks"] == 2 and after_capacity["capacity_slots"] == 2,
		"capacity branch spends four and adds one slot")
	_check(savings.disabled and capacity.disabled, "capacity branch also closes the decision")
	_check(economy.transactions().size() == 3, "alternate path has three local receipts")

	demo.queue_free()
	await process_frame
	_finish()


func _button(parent: Node, node_name: String) -> Button:
	return parent.find_child(node_name, true, false) as Button


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _finish() -> void:
	for failure in _failures:
		printerr("FAIL  " + failure)
	print("RESULT: %d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() and _checks > 0 else 1)
