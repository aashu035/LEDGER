extends TestCase
## L0 content loading.


func test_shipped_content_is_valid() -> void:
	var rules := NpcRules.from_file("res://content/npc_rules.json")
	check_eq(rules.load_error, "", "content/npc_rules.json")
	check(rules.has_npc("npc.dahl_merchant"), "Dahl is defined")


func test_typo_in_content_fails_loudly() -> void:
	var path := temp_path("rules_typo", "json")
	write_text(path, JSON.stringify({
		"npc.x": {"reactions": {"tag.a": {"extracted": {"remove_quest": ["q"]}}}},
	}))
	check_has(NpcRules.from_file(path).load_error, "unknown key 'remove_quest'", "typo'd key")


func test_unknown_action_in_content_fails() -> void:
	var path := temp_path("rules_action", "json")
	write_text(path, JSON.stringify({"npc.x": {"reactions": {"tag.a": {"forgotten": {}}}}}))
	check_has(NpcRules.from_file(path).load_error, "unknown action", "bad action name")


func test_missing_file_is_an_error() -> void:
	check_has(NpcRules.from_file("res://content/nope.json").load_error, "not found", "missing file")


func test_npc_without_rules_gets_neutral_baseline() -> void:
	var state := NpcRules.from_file("res://content/npc_rules.json").baseline("npc.stranger")
	check_eq(state.npc_id, "npc.stranger", "id")
	check_eq(state.dialogue_state, "default", "dialogue")
	check_eq(state.available_quests, PackedStringArray(), "quests")
