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
- One extraction per memory (Aashu, 2026-09-30): once a target+tag has been extracted it can never be extracted again, even after a buy-back. The projection itself still handles extract -> buy-back -> extract correctly (tested), so the rule can be relaxed later in validation alone.
- A log that breaks any rule, or has a malformed line, refuses to load (error names the line).
- Exception, crash during a write: a last line with no newline is either completed (if it is a whole event) or moved to `ledger.ndjson.torn` and cut off, so the save still loads.
- `tests/test_ledger_random.gd` replays thousands of random events against a separate model of these rules (fixed seed, so failures reproduce).

## Choices not taken from canon (change if wrong)
- Dahl's baseline dialogue is `personal` (Level Design §13), not the C++ `default`.
- `deposited` / `stolen` have no NPC-side effect yet, same as the C++ core.
