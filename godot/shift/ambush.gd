extends RefCounted
## The Seventh Pear §39. No health bar. Read the chain, step clear, then
## catch the directive during recovery. Retreat stays available throughout.
const TARGET := "construct.sentry"
const DIRECTIVE := "directive.protect_vault"
const WINDUP := 2.2
const SWEEP := 0.48
const RECOVERY := 2.3
const PULL := 0.70
# Separate practice encounter, kept out of the production NPC catalogue.
var rules := NpcRules.from_file("res://shift/sentry.json")
var ledger := Ledger.new(rules)
var phase := "ready"
var t := 0.0
var side := -1
var dodge := 0
var wounds := 0
var charge := 0.0
var penalty := ""
var rng: RandomNumberGenerator

func _init(random: RandomNumberGenerator):
	rng = random
	_next()

func _next():
	side = -1 if rng.randf() < 0.5 else 1
	phase = "windup"
	dodge = 0
	charge = 0.0
	t = 0.0

func extracted() -> bool:
	return DIRECTIVE in ledger.npc_state(TARGET).active_extracted_tags

func step(direction: int):
	if phase == "windup" and abs(direction) == 1:
		dodge = direction

func tick(dt: float, pulling: bool, exposed := Callable()) -> String:
	t += dt
	match phase:
		"windup":
			if t >= WINDUP:
				phase = "sweep"
				t = 0.0
				return "swing"
		"sweep":
			if t >= SWEEP:
				t = 0.0
				# Tabletop uses dodge direction. In the vault, check cover at impact.
				var hit: bool = exposed.call() if exposed.is_valid() else dodge != -side
				if hit:
					wounds += 1
					phase = "hit"
					return "blood"
				phase = "brace"
				return "brace"
		"hit":
			if t >= 0.86: return "injured"
		"brace":
			if t >= RECOVERY:
				_next()
				return "chain"
			charge = charge+dt if pulling else 0.0
			if charge >= PULL:
				var event := MemoryEvent.new()
				event.event_id = "post-001"
				event.target_id = TARGET
				event.timestamp = str(Time.get_ticks_msec())
				event.memory_tag = DIRECTIVE
				event.weight_tier = rules.memory_tier(TARGET,DIRECTIVE)
				event.action = "extracted"
				event.district = "assessors_quarter"
				penalty = ledger.record(event)
				if not penalty.is_empty(): return "blocked"
				phase = "fall"
				t = 0
				return "taken"
		"fall":
			if t >= 1.95: return "down"
	return ""

# Only the vault continues past the extraction. The hall records a diversion
# to the public bell as theft. Both destinations retain the original event.
func dispatch(to_bell: bool) -> String:
	var source := ledger.open_extraction(TARGET,DIRECTIVE)
	if source == null: return "No directive in hand"
	if not destination().is_empty(): return "Directive already delivered"
	var entry := source.copy()
	entry.action = "stolen" if to_bell else "deposited"
	entry.event_id = "vault-002"
	entry.related_event_id = source.event_id
	entry.timestamp = str(Time.get_ticks_msec())
	return ledger.record(entry)

func destination() -> String:
	if ledger.event_count() < 2: return ""
	var state := ledger.npc_state(TARGET)
	if state.dialogue_state == "warning_sounded": return "bell"
	if state.dialogue_state == "order_filed": return "vault"
	return ""
