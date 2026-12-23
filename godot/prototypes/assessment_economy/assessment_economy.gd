class_name AssessmentEconomy
extends RefCounted

## Demo-only economic pressure model.
## No files, autoloads, real LedgerService calls, or persistent currency.
## Values below are prototype tuning, not canonical prices.

const DEPOSIT_VALUE := 12
const ACCOUNT_DUE := 6
const CAPACITY_SERVICE_COST := 4
const STARTING_CAPACITY := 1
const CAPACITY_AFTER_SERVICE := 2
const PHASE_AWAITING_DEPOSIT := "awaiting_deposit"
const PHASE_ACCOUNT_DUE := "account_due"
const PHASE_CHOICE := "choice"
const PHASE_CAPACITY_BOUGHT := "capacity_bought"
const PHASE_MARKS_RESERVED := "marks_reserved"

const DECISION_UNDECIDED := "undecided"
const DECISION_CAPACITY := "capacity_service"
const DECISION_RESERVE := "reserve_marks"

const EVENT_ID_PATTERN := "^evt-[A-Za-z0-9_-]{1,64}$"

var _wallet_marks := 0
var _account_due := ACCOUNT_DUE
var _capacity_slots := STARTING_CAPACITY
var _phase := PHASE_AWAITING_DEPOSIT
var _decision := DECISION_UNDECIDED
var _source_event_id := ""
var _transactions: Array[Dictionary] = []


## Deposit a memory after the chamber's simulated extraction has completed.
## source_event_id is a synthetic demo token, not a real Ledger MemoryEvent ID.
## This standalone model never calls LedgerService or writes persistent state.
func deposit_assessment_memory(source_event_id: String) -> String:
	if _phase != PHASE_AWAITING_DEPOSIT:
		return "the memory deposit is not available in the current phase"
	if source_event_id != source_event_id.strip_edges():
		return "source event id must not contain leading or trailing whitespace"
	var pattern := RegEx.create_from_string(EVENT_ID_PATTERN)
	if source_event_id.is_empty() or source_event_id.length() > 68 or pattern.search(source_event_id) == null:
		return "a valid extraction event id is required"
	if _wallet_marks != 0 or not _source_event_id.is_empty():
		return "this run already has a deposited memory"

	_source_event_id = source_event_id
	_wallet_marks += DEPOSIT_VALUE
	_phase = PHASE_ACCOUNT_DUE
	_record("memory_deposited", DEPOSIT_VALUE)
	return ""


func settle_account() -> String:
	if _phase != PHASE_ACCOUNT_DUE:
		return "the account is not payable in the current phase"
	if _account_due <= 0:
		return "the account has already been settled"
	if _wallet_marks < _account_due:
		return "not enough marks to settle the account"

	_wallet_marks -= _account_due
	_account_due = 0
	_phase = PHASE_CHOICE
	_record("account_settled", ACCOUNT_DUE)
	return ""


## Spend now: one extra memory-capacity slot, with marks left over.
func buy_capacity_service() -> String:
	if _phase != PHASE_CHOICE:
		return "choose a financial path after settling the account"
	if _decision != DECISION_UNDECIDED:
		return "a financial path has already been chosen"
	if _capacity_slots >= CAPACITY_AFTER_SERVICE:
		return "the capacity service has already been applied"
	if _wallet_marks < CAPACITY_SERVICE_COST:
		return "not enough marks for the capacity service"

	_wallet_marks -= CAPACITY_SERVICE_COST
	_capacity_slots = CAPACITY_AFTER_SERVICE
	_decision = DECISION_CAPACITY
	_phase = PHASE_CAPACITY_BOUGHT
	_record("capacity_service_bought", CAPACITY_SERVICE_COST)
	return ""


## Reserve instead: keep the remaining marks unspent for a later decision.
## This does not unlock or price any buy-back; story access remains gated.
func reserve_marks() -> String:
	if _phase != PHASE_CHOICE:
		return "choose a financial path after settling the account"
	if _decision != DECISION_UNDECIDED:
		return "a financial path has already been chosen"

	_decision = DECISION_RESERVE
	_phase = PHASE_MARKS_RESERVED
	_record("marks_reserved", 0)
	return ""


## A detached view. Callers cannot mutate the economy through this dictionary.
func snapshot() -> Dictionary:
	var reserved := _wallet_marks if _decision == DECISION_RESERVE else 0
	return {
		"wallet_marks": _wallet_marks,
		"account_due": _account_due,
		"capacity_slots": _capacity_slots,
		"phase": _phase,
		"decision": _decision,
		"source_event_id": _source_event_id,
		"deposit_value": DEPOSIT_VALUE,
		"capacity_service_cost": CAPACITY_SERVICE_COST,
		"reserved_marks": reserved,
		"buyback_available": false,
		"buyback_gate": "story_event_required",
	}


## Detached append-only receipts for the current demo run.
func transactions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for transaction in _transactions:
		result.append(transaction.duplicate(true))
	return result


func _record(kind: String, amount: int) -> void:
	_transactions.append({
		"sequence": _transactions.size() + 1,
		"kind": kind,
		"amount": amount,
		"source_event_id": _source_event_id,
		"wallet_after": _wallet_marks,
		"account_due_after": _account_due,
		"capacity_slots_after": _capacity_slots,
		"phase_after": _phase,
		"decision_after": _decision,
	})
