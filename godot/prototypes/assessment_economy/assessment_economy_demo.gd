extends Control
## Standalone, non-persistent sandbox for the AssessmentEconomy model.
## This screen simulates a prior successful extraction. It never calls LedgerService.

const EconomyScript := preload("res://prototypes/assessment_economy/assessment_economy.gd")

var _economy: AssessmentEconomy
var _wallet_value: Label
var _account_value: Label
var _capacity_value: Label
var _buyback_value: Label
var _buyback_bar: ProgressBar
var _phase_value: Label
var _status_value: Label
var _receipts_value: RichTextLabel
var _deposit_button: Button
var _settle_button: Button
var _capacity_button: Button
var _savings_button: Button


func _ready() -> void:
	_economy = EconomyScript.new() as AssessmentEconomy
	_build_screen()
	_refresh()


func _build_screen() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.name = "Backdrop"
	background.color = Color(0.055, 0.064, 0.071)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var panel := PanelContainer.new()
	panel.name = "AssessmentPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-450.0, -300.0)
	panel.size = Vector2(900.0, 600.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.085, 0.094, 0.101)
	panel_style.border_color = Color(0.33, 0.29, 0.23)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.set_content_margin_all(22.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	var eyebrow := _label("ASSESSOR'S QUARTER   /   ASSESSMENT CHAMBER", 11, Color(0.70, 0.59, 0.40))
	content.add_child(eyebrow)
	var title := _label("THE PRICE OF REMEMBERING", 27, Color(0.88, 0.87, 0.82))
	content.add_child(title)
	var intro := _label(
		"One extracted memory becomes spendable marks. The account is due first. What remains is your decision.",
		13, Color(0.62, 0.66, 0.66)
	)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)

	var divider := HSeparator.new()
	divider.add_theme_constant_override("separation", 5)
	content.add_child(divider)

	var stats := HBoxContainer.new()
	stats.name = "AccountStats"
	stats.add_theme_constant_override("separation", 10)
	content.add_child(stats)
	_wallet_value = _stat_card(stats, "AVAILABLE MARKS", "0")
	_account_value = _stat_card(stats, "ACCOUNT DUE", "6")
	_capacity_value = _stat_card(stats, "MEMORY CAPACITY", "1 SLOT")

	var phase_row := HBoxContainer.new()
	phase_row.add_theme_constant_override("separation", 10)
	content.add_child(phase_row)
	var phase_caption := _label("CURRENT STAGE", 10, Color(0.57, 0.60, 0.60))
	phase_row.add_child(phase_caption)
	_phase_value = _label("AWAITING DEPOSIT", 11, Color(0.82, 0.69, 0.45))
	phase_row.add_child(_phase_value)

	var deposit_section := _section(content, "01   /   DEPOSIT THE MEMORY")
	var deposit_note := _label(
		"Sandbox action only: simulates a successful Dahl core-memory extraction, then credits 12 marks. No real event is written.",
		12, Color(0.63, 0.66, 0.65)
	)
	deposit_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deposit_section.add_child(deposit_note)
	_deposit_button = _button(deposit_section, "SIMULATE EXTRACTION + DEPOSIT     +12", Color(0.38, 0.28, 0.16))
	_deposit_button.name = "DepositButton"
	_deposit_button.pressed.connect(_on_deposit_pressed)

	var settle_section := _section(content, "02   /   SETTLE THE ACCOUNT")
	_settle_button = _button(settle_section, "PAY ACCOUNT     -6", Color(0.22, 0.25, 0.25))
	_settle_button.name = "SettleButton"
	_settle_button.pressed.connect(_on_settle_pressed)

	var choice_section := _section(content, "03   /   CHOOSE WHAT THE REMAINDER MEANS")
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 10)
	choice_section.add_child(choices)
	_capacity_button = _button(choices, "BUY CAPACITY     -4", Color(0.28, 0.25, 0.19))
	_capacity_button.name = "CapacityButton"
	_capacity_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_capacity_button.pressed.connect(_on_capacity_pressed)
	_savings_button = _button(choices, "SAVE TOWARD BUY-BACK", Color(0.20, 0.25, 0.25))
	_savings_button.name = "SavingsButton"
	_savings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_savings_button.pressed.connect(_on_savings_pressed)

	var buyback_row := HBoxContainer.new()
	buyback_row.add_theme_constant_override("separation", 10)
	content.add_child(buyback_row)
	_buyback_value = _label("BUY-BACK  0 / 36", 11, Color(0.73, 0.68, 0.57))
	buyback_row.add_child(_buyback_value)
	_buyback_bar = ProgressBar.new()
	_buyback_bar.name = "BuybackProgress"
	_buyback_bar.min_value = 0.0
	_buyback_bar.max_value = 36.0
	_buyback_bar.value = 0.0
	_buyback_bar.show_percentage = false
	_buyback_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buyback_bar.custom_minimum_size.y = 12.0
	buyback_row.add_child(_buyback_bar)

	_status_value = _label("The account is waiting. No marks have been issued.", 12, Color(0.80, 0.78, 0.70))
	_status_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status_value)

	var receipt_title := _label("TRANSACTION RECEIPTS   /   THIS RUN ONLY", 10, Color(0.57, 0.60, 0.60))
	content.add_child(receipt_title)
	_receipts_value = RichTextLabel.new()
	_receipts_value.name = "Receipts"
	_receipts_value.bbcode_enabled = false
	_receipts_value.fit_content = true
	_receipts_value.scroll_active = false
	_receipts_value.custom_minimum_size.y = 48.0
	_receipts_value.add_theme_color_override("default_color", Color(0.69, 0.72, 0.69))
	_receipts_value.add_theme_font_size_override("normal_font_size", 11)
	content.add_child(_receipts_value)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(footer)
	var reset_button := Button.new()
	reset_button.name = "ResetButton"
	reset_button.text = "RESET SANDBOX"
	reset_button.custom_minimum_size = Vector2(150.0, 34.0)
	reset_button.pressed.connect(_on_reset_pressed)
	footer.add_child(reset_button)


func _label(text_value: String, font_size: int, color: Color) -> Label:
	var item := Label.new()
	item.text = text_value
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	return item


func _section(parent: Control, heading: String) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	parent.add_child(section)
	var title := _label(heading, 11, Color(0.75, 0.61, 0.40))
	section.add_child(title)
	return section


func _stat_card(parent: HBoxContainer, heading: String, initial_value: String) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.12, 0.125)
	style.border_color = Color(0.20, 0.21, 0.21)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10.0)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	card.add_child(stack)
	stack.add_child(_label(heading, 9, Color(0.54, 0.59, 0.59)))
	var value := _label(initial_value, 20, Color(0.88, 0.83, 0.72))
	stack.add_child(value)
	return value


func _button(parent: Control, caption: String, fill: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 40.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = fill.lightened(0.18)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin(SIDE_LEFT, 10.0)
	style.set_content_margin(SIDE_RIGHT, 10.0)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_color_override("font_color", Color(0.91, 0.89, 0.83))
	button.add_theme_font_size_override("font_size", 11)
	parent.add_child(button)
	return button


func _on_deposit_pressed() -> void:
	var problem := _economy.deposit_dahl_core_memory("evt-demo-000001")
	if problem.is_empty():
		_status_value.text = "12 marks credited. The 6-mark account is now due."
	else:
		_status_value.text = problem
	_refresh()


func _on_settle_pressed() -> void:
	var problem := _economy.settle_account()
	if problem.is_empty():
		_status_value.text = "Account settled. Six marks remain. Spend 4 on capacity, or keep all 6 toward the 36-mark buy-back."
	else:
		_status_value.text = problem
	_refresh()


func _on_capacity_pressed() -> void:
	var problem := _economy.buy_capacity_service()
	if problem.is_empty():
		_status_value.text = "Capacity increased by one slot. Two marks remain. The savings route is closed for this run."
	else:
		_status_value.text = problem
	_refresh()


func _on_savings_pressed() -> void:
	var problem := _economy.save_toward_buyback()
	if problem.is_empty():
		_status_value.text = "You kept all six marks. That is 6/36 toward buy-back; 30 more marks are still required."
	else:
		_status_value.text = problem
	_refresh()


func _on_reset_pressed() -> void:
	_economy = EconomyScript.new() as AssessmentEconomy
	_status_value.text = "Sandbox reset. No persistent state was changed."
	_refresh()


func _refresh() -> void:
	var state := _economy.snapshot()
	_wallet_value.text = "%d MARKS" % int(state["wallet_marks"])
	_account_value.text = "%d MARKS" % int(state["account_due"])
	_capacity_value.text = "%d SLOT%s" % [int(state["capacity_slots"]), "" if int(state["capacity_slots"]) == 1 else "S"]
	_phase_value.text = String(state["phase"]).replace("_", " ").to_upper()
	_buyback_value.text = "BUY-BACK  %d / %d   ·   %d LEFT" % [
		int(state["buyback_progress"]), int(state["buyback_target"]), int(state["buyback_shortfall"])
	]
	_buyback_bar.value = float(state["buyback_progress"])
	_deposit_button.disabled = state["phase"] != AssessmentEconomy.PHASE_AWAITING_DEPOSIT
	_settle_button.disabled = state["phase"] != AssessmentEconomy.PHASE_ACCOUNT_DUE
	var choice_open := state["phase"] == AssessmentEconomy.PHASE_CHOICE
	_capacity_button.disabled = not choice_open
	_savings_button.disabled = not choice_open

	var lines := PackedStringArray()
	for receipt: Dictionary in _economy.transactions():
		lines.append("%02d   %-30s   %d   →   %d marks" % [
			int(receipt["sequence"]),
			String(receipt["kind"]).replace("_", " ").to_upper(),
			int(receipt["amount"]),
			int(receipt["wallet_after"]),
		])
	_receipts_value.text = "\n".join(lines) if not lines.is_empty() else "No transaction recorded."
