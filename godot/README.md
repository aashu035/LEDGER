# LEDGER (Godot 4.7)

Run the tests from the repo root: `./run_tests.ps1` (exit 0 = all passed).

## ledger_core (TDD layers)
- `memory_event.gd`: the event schema (TDD §3.1), NDJSON line in/out.
- `ledger_log.gd`: L1 append-only file. Never rewrites a line.
- `ledger.gd`: the only writer. `record()` validates, appends, then updates projections.
  `load_from_log()` replays the file through the same validation.
- `npc_projection.gd`: pure reducer, events -> `NpcState` (L2).
- `npc_rules.gd` + `content/npc_rules.json`: L0 content (baselines and reactions per NPC/tag).
  L3 code reads `ledger.npc_state(id)`, which returns a copy.

## Rules enforced (each has a test)
- Duplicate `event_id` rejected; nothing is written.
- Buy-back must link an extraction with the same target, tag and tier that is not already bought back.
- A memory that is currently extracted can't be extracted again (re-extraction after a buy-back is fine).
- A log that breaks any rule, or has a malformed line, refuses to load (error names the line).

## Choices not taken from canon (change if wrong)
- Dahl's baseline dialogue is `personal` (Level Design §13), not the C++ `default`.
- Re-extracting a restored memory removes it from `restored_tags` again.
- `deposited` / `stolen` have no NPC-side effect yet, same as the C++ core.
