class_name NpcRules
extends RefCounted
## L0 static content: each NPC's baseline state and how it reacts to a memory
## event. Loaded from JSON, so a new NPC is content, not code. Unknown keys are
## rejected so a typo in the content file fails loudly instead of doing nothing.

const BASELINE_FIELDS := {
	"dialogue_state": "string", "mood_modifier": "number", "available_quests": "string_list",
}
## Memory tags look like "grief.wife_death": lowercase dotted words, at least one dot.
const TAG_PATTERN := "^[a-z0-9_]+(\\.[a-z0-9_]+)+$"
const REACTION_FIELDS := {
	"dialogue_state": "string", "mood_delta": "number",
	"add_quests": "string_list", "remove_quests": "string_list",
}

## Non-empty when the content could not be used; the rules are then empty.
var load_error: String = ""
var _npcs: Dictionary = {}


static func from_file(path: String) -> NpcRules:
	var rules := NpcRules.new()
	if not FileAccess.file_exists(path):
		rules.load_error = "rules file not found: %s" % path
		return rules
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		rules.load_error = "%s line %d: %s" % [path, json.get_error_line(), json.get_error_message()]
		return rules
	rules.load_error = _validate(json.data)
	if rules.load_error.is_empty():
		rules._npcs = json.data
	return rules


func has_npc(target_id: String) -> bool:
	return _npcs.has(target_id)


## Fresh state before any event. Targets without rules get a neutral baseline.
func baseline(target_id: String) -> NpcState:
	var state := NpcState.new()
	state.npc_id = target_id
	var npc: Dictionary = _npcs.get(target_id, {})
	var base: Dictionary = npc.get("baseline", {})
	state.dialogue_state = base.get("dialogue_state", "default")
	state.mood_modifier = float(base.get("mood_modifier", 0.0))
	for quest: String in base.get("available_quests", []):
		state.add_to(&"available_quests", quest)
	return state


## The weight tier declared for this NPC's memory, or "" if the NPC doesn't hold
## that memory. Exact match only: tags are never trimmed or case-folded.
func memory_tier(target_id: String, memory_tag: String) -> String:
	var npc: Dictionary = _npcs.get(target_id, {})
	var memories: Dictionary = npc.get("memories", {})
	var entry: Dictionary = memories.get(memory_tag, {})
	return entry.get("weight_tier", "")


## The content-defined reaction to one action on one memory tag, or {}.
func reaction(target_id: String, memory_tag: String, action: String) -> Dictionary:
	var npc: Dictionary = _npcs.get(target_id, {})
	var reactions: Dictionary = npc.get("reactions", {})
	var per_tag: Dictionary = reactions.get(memory_tag, {})
	return per_tag.get(action, {})


static func _validate(data: Variant) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return "rules root must be an object"
	# Ids become file names (content/dialogue/<id>.json), so they must be plain
	# dotted names: no slashes, no "..", nothing that can leave the folder.
	var id_shape := RegEx.create_from_string("^[a-z0-9_]+(\\.[a-z0-9_]+)*$")
	for npc_id: String in data:
		if id_shape.search(npc_id) == null:
			return "npc id '%s' must be lowercase letters, digits, '_' and single dots" % npc_id
		var npc: Variant = data[npc_id]
		if typeof(npc) != TYPE_DICTIONARY:
			return "%s: must be an object" % npc_id
		for key: String in npc:
			if not key in ["memories", "baseline", "reactions"]:
				return "%s: unknown key '%s'" % [npc_id, key]
		var memories: Variant = npc.get("memories", {})
		if typeof(memories) != TYPE_DICTIONARY:
			return "%s.memories: must be an object" % npc_id
		var tag_shape := RegEx.create_from_string(TAG_PATTERN)
		for tag: String in memories:
			var where := "%s.memories.%s" % [npc_id, tag]
			if tag_shape.search(tag) == null:
				return "%s: memory tag must be lowercase dotted words like 'grief.wife_death'" % where
			var memory: Variant = memories[tag]
			if typeof(memory) != TYPE_DICTIONARY or memory.keys() != ["weight_tier"]:
				return "%s: must be {\"weight_tier\": ...} and nothing else" % where
			if not MemoryEvent.WEIGHT_TIERS.has(memory["weight_tier"]):
				return "%s: unknown weight_tier '%s'" % [where, memory["weight_tier"]]
		var problem := _check_fields(npc.get("baseline", {}), BASELINE_FIELDS, npc_id + ".baseline")
		if not problem.is_empty():
			return problem
		var reactions: Variant = npc.get("reactions", {})
		if typeof(reactions) != TYPE_DICTIONARY:
			return "%s.reactions: must be an object" % npc_id
		for tag: String in reactions:
			if typeof(reactions[tag]) != TYPE_DICTIONARY:
				return "%s.reactions.%s: must be an object" % [npc_id, tag]
			for action: String in reactions[tag]:
				var where := "%s.reactions.%s.%s" % [npc_id, tag, action]
				if not MemoryEvent.ACTIONS.has(action):
					return "%s: unknown action" % where
				problem = _check_fields(reactions[tag][action], REACTION_FIELDS, where)
				if not problem.is_empty():
					return problem
			if not memories.has(tag):
				return "%s.reactions.%s: reacts to a memory that isn't declared in %s.memories" % [npc_id, tag, npc_id]
	return ""


static func _check_fields(value: Variant, schema: Dictionary, where: String) -> String:
	if typeof(value) != TYPE_DICTIONARY:
		return "%s: must be an object" % where
	for key: String in value:
		if not schema.has(key):
			return "%s: unknown key '%s'" % [where, key]
		var field: Variant = value[key]
		match schema[key]:
			"string":
				if typeof(field) != TYPE_STRING:
					return "%s.%s: must be a string" % [where, key]
			"number":
				if typeof(field) != TYPE_FLOAT and typeof(field) != TYPE_INT:
					return "%s.%s: must be a number" % [where, key]
			"string_list":
				if typeof(field) != TYPE_ARRAY:
					return "%s.%s: must be a list" % [where, key]
				for item: Variant in field:
					if typeof(item) != TYPE_STRING:
						return "%s.%s: list items must be strings" % [where, key]
	return ""
