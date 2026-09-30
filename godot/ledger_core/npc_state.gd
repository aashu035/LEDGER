class_name NpcState
extends RefCounted
## L2 projection for one target (TDD §3.2). Built only by NpcProjection from
## the log; the Ledger hands out copies, so presentation can't write back.

var npc_id: String = ""
var active_extracted_tags: PackedStringArray = []
var restored_tags: PackedStringArray = []
var mood_modifier: float = 0.0
var dialogue_state: String = "default"
var available_quests: PackedStringArray = []


## Treats a PackedStringArray field as a sorted set, so output is deterministic.
func add_to(field: StringName, value: String) -> void:
	var values: PackedStringArray = get(field)
	if not values.has(value):
		values.append(value)
		values.sort()
	set(field, values)


func remove_from(field: StringName, value: String) -> void:
	var values: PackedStringArray = get(field)
	var index := values.find(value)
	if index != -1:
		values.remove_at(index)
	set(field, values)


func to_dict() -> Dictionary:
	return {
		"npc_id": npc_id,
		"active_extracted_tags": active_extracted_tags.duplicate(),
		"restored_tags": restored_tags.duplicate(),
		"mood_modifier": mood_modifier,
		"dialogue_state": dialogue_state,
		"available_quests": available_quests.duplicate(),
	}


func copy() -> NpcState:
	var other := NpcState.new()
	other.npc_id = npc_id
	other.active_extracted_tags = active_extracted_tags.duplicate()
	other.restored_tags = restored_tags.duplicate()
	other.mood_modifier = mood_modifier
	other.dialogue_state = dialogue_state
	other.available_quests = available_quests.duplicate()
	return other
