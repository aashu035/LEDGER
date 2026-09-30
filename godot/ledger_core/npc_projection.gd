class_name NpcProjection
extends RefCounted
## Pure reducer from events to NpcState (L1 -> L2). Same log in, same state out.
## Assumes events already passed Ledger.validate().

## TDD §7: a buy-back restores the memory but leaves a mark.
const RESTORED_BUT_CHANGED := "restored_but_changed"


static func apply(state: NpcState, event: MemoryEvent, rules: NpcRules) -> void:
	match event.action:
		"extracted":
			state.add_to(&"active_extracted_tags", event.memory_tag)
			state.remove_from(&"restored_tags", event.memory_tag)
		"bought_back":
			state.remove_from(&"active_extracted_tags", event.memory_tag)
			state.add_to(&"restored_tags", event.memory_tag)
			state.dialogue_state = RESTORED_BUT_CHANGED
		_:
			pass # deposited / stolen: no NPC-side effect yet (same as the C++ core)
	var reaction := rules.reaction(event.target_id, event.memory_tag, event.action)
	if reaction.has("dialogue_state"):
		state.dialogue_state = reaction["dialogue_state"]
	state.mood_modifier += float(reaction.get("mood_delta", 0.0))
	for quest: String in reaction.get("add_quests", []):
		state.add_to(&"available_quests", quest)
	for quest: String in reaction.get("remove_quests", []):
		state.remove_from(&"available_quests", quest)


## Replays events from scratch: target_id -> NpcState.
static func rebuild(events: Array[MemoryEvent], rules: NpcRules) -> Dictionary:
	var states := {}
	for event in events:
		if not states.has(event.target_id):
			states[event.target_id] = rules.baseline(event.target_id)
		apply(states[event.target_id], event, rules)
	return states
