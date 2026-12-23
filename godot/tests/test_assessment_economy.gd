extends TestCase
## Demo-only transaction rules. These tests never call LedgerService or touch a save.

const Economy := preload("res://prototypes/assessment_economy/assessment_economy.gd")


func make_economy() -> Economy:
	return Economy.new() as Economy


func deposit_and_settle(economy: Economy) -> void:
	check_eq(economy.deposit_assessment_memory("evt-000001"), "", "deposit accepted")
	check_eq(economy.settle_account(), "", "account settled")


func test_starts_with_no_marks_and_a_six_mark_account() -> void:
	var economy := make_economy()
	var state := economy.snapshot()
	check_eq(state["wallet_marks"], 0, "starting wallet")
	check_eq(state["account_due"], 6, "account due")
	check_eq(state["capacity_slots"], 1, "starting capacity")
	check_eq(state["phase"], "awaiting_deposit", "opening phase")
	check_eq(state["decision"], "undecided", "no path chosen")
	check_eq(economy.transactions().size(), 0, "no receipts at start")


func test_rejects_malformed_source_event_ids() -> void:
	var invalid_ids := [
		"",
		"evt-",
		" evt-000001",
		"evt-000001 ",
		"evt-000001\nforged",
		"evt-" + "a".repeat(65),
	]
	for source_id: String in invalid_ids:
		var economy := make_economy()
		var before := economy.snapshot()
		check(economy.deposit_assessment_memory(source_id) != "", "reject source id: %s" % var_to_str(source_id))
		check_eq(economy.snapshot(), before, "invalid source id leaves state unchanged")
		check_eq(economy.transactions().size(), 0, "invalid source id creates no receipt")


func test_deposit_adds_exactly_twelve_marks_and_records_its_source() -> void:
	var economy := make_economy()
	check_eq(economy.deposit_assessment_memory("evt-000001"), "", "deposit succeeds")
	var state := economy.snapshot()
	check_eq(state["wallet_marks"], 12, "twelve marks credited once")
	check_eq(state["account_due"], 6, "account remains due")
	check_eq(state["source_event_id"], "evt-000001", "source extraction is linked")
	check_eq(state["phase"], "account_due", "account becomes payable")
	var receipts := economy.transactions()
	check_eq(receipts.size(), 1, "one receipt")
	check_eq(receipts[0]["kind"], "memory_deposited", "receipt kind")
	check_eq(receipts[0]["amount"], 12, "receipt amount")


func test_deposit_cannot_be_replayed_with_same_or_different_event_id() -> void:
	var economy := make_economy()
	check_eq(economy.deposit_assessment_memory("evt-000001"), "", "first deposit")
	var before := economy.snapshot()
	check(economy.deposit_assessment_memory("evt-000001") != "", "same event cannot be deposited twice")
	check(economy.deposit_assessment_memory("evt-000002") != "", "second event cannot bypass one-memory demo scope")
	check_eq(economy.snapshot(), before, "replayed deposits do not change wallet or phase")
	check_eq(economy.transactions().size(), 1, "only first deposit is recorded")


func test_account_cannot_be_settled_before_a_deposit() -> void:
	var economy := make_economy()
	var before := economy.snapshot()
	check(economy.settle_account() != "", "settlement before deposit is refused")
	check_eq(economy.snapshot(), before, "refused settlement has no side effects")
	check_eq(economy.transactions().size(), 0, "no receipt is appended")


func test_settling_account_deducts_six_and_leaves_six() -> void:
	var economy := make_economy()
	check_eq(economy.deposit_assessment_memory("evt-000001"), "", "deposit")
	check_eq(economy.settle_account(), "", "settlement")
	var state := economy.snapshot()
	check_eq(state["wallet_marks"], 6, "six marks remain")
	check_eq(state["account_due"], 0, "account is cleared")
	check_eq(state["phase"], "choice", "choice becomes available")
	check_eq(state["decision"], "undecided", "no spending path selected yet")


func test_account_cannot_be_paid_twice() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	var before := economy.snapshot()
	check(economy.settle_account() != "", "second settlement is refused")
	check_eq(economy.snapshot(), before, "wallet is not charged twice")
	check_eq(economy.transactions().size(), 2, "no duplicate payment receipt")


func test_capacity_or_reserve_choice_is_locked_until_account_is_settled() -> void:
	var economy := make_economy()
	check_eq(economy.deposit_assessment_memory("evt-000001"), "", "deposit")
	var before := economy.snapshot()
	check(economy.buy_capacity_service() != "", "capacity purchase blocked while account is due")
	check(economy.reserve_marks() != "", "reserve choice blocked while account is due")
	check_eq(economy.snapshot(), before, "early choices do not change state")
	check_eq(economy.transactions().size(), 1, "no choice receipts")


func test_capacity_service_costs_four_and_increases_capacity_once() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.buy_capacity_service(), "", "capacity service accepted")
	var state := economy.snapshot()
	check_eq(state["wallet_marks"], 2, "two marks remain after 4-mark service")
	check_eq(state["capacity_slots"], 2, "capacity increased from one to two")
	check_eq(state["decision"], "capacity_service", "capacity path recorded")
	check_eq(state["phase"], "capacity_bought", "capacity path completed")
	var receipts := economy.transactions()
	check_eq(receipts.size(), 3, "deposit, payment, service receipts")
	check_eq(receipts[2]["amount"], 4, "service receipt amount")


func test_capacity_service_cannot_be_bought_twice() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.buy_capacity_service(), "", "first service")
	var before := economy.snapshot()
	check(economy.buy_capacity_service() != "", "second service refused")
	check_eq(economy.snapshot(), before, "capacity and wallet do not change on retry")
	check_eq(economy.transactions().size(), 3, "no second service receipt")


func test_capacity_choice_cannot_also_become_reserve() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.buy_capacity_service(), "", "capacity path")
	var before := economy.snapshot()
	check(economy.reserve_marks() != "", "mutually exclusive reserve path refused")
	check_eq(economy.snapshot(), before, "no second decision is applied")


func test_reserve_choice_does_not_unlock_buyback() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.reserve_marks(), "", "reserve path accepted")
	var state := economy.snapshot()
	check_eq(state["wallet_marks"], 6, "unspent marks remain in wallet")
	check_eq(state["reserved_marks"], 6, "all six remaining marks are held in reserve")
	check_eq(state["buyback_available"], false, "buy-back remains story-gated")
	check_eq(state["buyback_gate"], "story_event_required", "a separate story event is required")
	check_eq(state["decision"], "reserve_marks", "reserve decision recorded")
	check_eq(state["phase"], "marks_reserved", "reserve phase")


func test_reserve_choice_cannot_also_buy_capacity() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.reserve_marks(), "", "reserve path")
	var before := economy.snapshot()
	check(economy.buy_capacity_service() != "", "capacity purchase refused after reserve choice")
	check_eq(economy.snapshot(), before, "reserve choice remains unchanged")


func test_reserve_decision_cannot_be_replayed() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check_eq(economy.reserve_marks(), "", "first savings decision")
	var before := economy.snapshot()
	check(economy.reserve_marks() != "", "second decision refused")
	check_eq(economy.snapshot(), before, "no duplicate choice")
	check_eq(economy.transactions().size(), 3, "no duplicate decision receipt")


func test_snapshot_is_detached_from_live_economy() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	var exposed := economy.snapshot()
	exposed["wallet_marks"] = 999999
	exposed["capacity_slots"] = 999
	exposed["decision"] = "forged"
	var actual := economy.snapshot()
	check_eq(actual["wallet_marks"], 6, "snapshot cannot mint marks")
	check_eq(actual["capacity_slots"], 1, "snapshot cannot change capacity")
	check_eq(actual["decision"], "undecided", "snapshot cannot force a choice")


func test_transaction_receipts_are_deep_copies() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	var exposed := economy.transactions()
	exposed[0]["amount"] = 999999
	exposed[0]["source_event_id"] = "forged"
	var actual := economy.transactions()
	check_eq(actual[0]["amount"], 12, "receipt amount cannot be rewritten")
	check_eq(actual[0]["source_event_id"], "evt-000001", "receipt source cannot be rewritten")


func test_rejected_actions_do_not_append_or_reorder_receipts() -> void:
	var economy := make_economy()
	deposit_and_settle(economy)
	check(economy.deposit_assessment_memory("evt-000002") != "", "new deposit blocked")
	check(economy.settle_account() != "", "repeat settlement blocked")
	var before := economy.transactions()
	check(economy.reserve_marks() == "", "choose savings")
	check(economy.buy_capacity_service() != "", "opposite branch blocked")
	var after := economy.transactions()
	check_eq(after.size(), 3, "only deposit, account payment and chosen path exist")
	check_eq(after[0]["sequence"], 1, "first receipt sequence")
	check_eq(after[1]["sequence"], 2, "second receipt sequence")
	check_eq(after[2]["sequence"], 3, "third receipt sequence")
	check_eq(before.size(), 2, "rejected actions did not add receipts before the decision")


func test_random_action_order_preserves_money_and_phase_invariants() -> void:
	var economy := make_economy()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	for index in 256:
		var before := economy.snapshot()
		var result := ""
		match rng.randi_range(0, 4):
			0:
				result = economy.deposit_assessment_memory("evt-%06d" % (index + 1))
			1:
				result = economy.settle_account()
			2:
				result = economy.buy_capacity_service()
			3:
				result = economy.reserve_marks()
			4:
				result = economy.buy_capacity_service()
		var after := economy.snapshot()
		if not result.is_empty():
			check_eq(after, before, "refused random action %d is side-effect free" % index)
		check(int(after["wallet_marks"]) >= 0, "wallet never goes negative")
		check(int(after["account_due"]) in [0, 6], "account is either open or fully settled")
		check(int(after["capacity_slots"]) in [1, 2], "capacity remains inside demo bounds")
		check(int(after["reserved_marks"]) >= 0 and int(after["reserved_marks"]) <= int(after["wallet_marks"]),
			"reserved marks never exceed wallet balance")
		if after["phase"] == "marks_reserved":
			check_eq(after["reserved_marks"], after["wallet_marks"], "reserve phase holds all remaining wallet balance")
			check_eq(after["buyback_available"], false, "reserve does not unlock buy-back")
		if after["phase"] == "capacity_bought":
			check_eq(after["decision"], "capacity_service", "capacity phase and decision agree")
		if after["phase"] == "marks_reserved":
			check_eq(after["decision"], "reserve_marks", "reserve phase and decision agree")
