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


func test_path_like_npc_ids_are_rejected_in_content() -> void:
	# Second line of defence behind LedgerService's allowlist: even a tampered
	# rules file can't put a path-like id on the allowlist.
	for bad_id in ["../secret", "npc/../../x", "npc\\x", "..", "npc..x", "C:x", ""]:
		var path := temp_path("rules_id", "json")
		write_text(path, JSON.stringify({bad_id: {}}))
		check_has(NpcRules.from_file(path).load_error, "must be lowercase", "id '%s'" % bad_id)
	var ok := temp_path("rules_ok", "json")
	write_text(ok, JSON.stringify({"npc.dahl_merchant": {}, "npc.rees_2": {}}))
	check_eq(NpcRules.from_file(ok).load_error, "", "normal ids still load")


func test_dahl_declares_exactly_his_canon_memory() -> void:
	var rules := NpcRules.from_file("res://content/npc_rules.json")
	check_eq(rules.memory_tier("npc.dahl_merchant", "grief.wife_death"), "core", "grief is a core memory")
	check_eq(rules.memory_tier("npc.dahl_merchant", "grief.wife_death "), "", "no trimming")
	check_eq(rules.memory_tier("npc.dahl_merchant", "joy.first_sale"), "", "nothing else declared")


func test_bad_memory_declarations_fail_loudly() -> void:
	var cases := {
		"Grief.Wife": [{"Grief.Wife": {"weight_tier": "core"}}, "lowercase dotted words"],
		"grief": [{"grief": {"weight_tier": "core"}}, "lowercase dotted words"],
		"grief..x": [{"grief..x": {"weight_tier": "core"}}, "lowercase dotted words"],
		"bad tier": [{"grief.x": {"weight_tier": "huge"}}, "unknown weight_tier"],
		"extra key": [{"grief.x": {"weight_tier": "core", "price": 3}}, "nothing else"],
	}
	for name: String in cases:
		var path := temp_path("rules_mem", "json")
		write_text(path, JSON.stringify({"npc.x": {"memories": cases[name][0]}}))
		check_has(NpcRules.from_file(path).load_error, cases[name][1], name)
	var path := temp_path("rules_undeclared", "json")
	write_text(path, JSON.stringify({"npc.x": {"reactions": {"grief.x": {"extracted": {}}}}}))
	check_has(NpcRules.from_file(path).load_error, "isn't declared", "reaction to an undeclared memory")


func test_missing_file_is_an_error() -> void:
	check_has(NpcRules.from_file("res://content/nope.json").load_error, "not found", "missing file")


func test_npc_without_rules_gets_neutral_baseline() -> void:
	var state := NpcRules.from_file("res://content/npc_rules.json").baseline("npc.stranger")
	check_eq(state.npc_id, "npc.stranger", "id")
	check_eq(state.dialogue_state, "default", "dialogue")
	check_eq(state.available_quests, PackedStringArray(), "quests")
