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
- Persistence contract (see AGENTS.md "Decisions", 2026-10-03): an event is applied only after its write is verified; any failed write turns saving off until restart; a last line without "\n" is always moved to `ledger.ndjson.torn` (raw bytes), never kept; complete lines are validated before any repair and never rewritten.
- Write outcome (2026-10-06): every append is read back; the event joins the state exactly when the next load would see it. Unknown outcomes (unreadable, unexpected bytes) refuse all writes with "restart required". Tested case by case in `test_ledger_persistence.gd`.
- One writer at a time (2026-10-06): the owner keeps a claim file in `ledger.ndjson.lock/` open all session; Windows won't let anyone delete it until that process exits or dies, so a suspended or sleeping owner keeps the save and no timestamps are involved. Other copies are read-only; so is every copy on Linux/macOS (Windows-only for this phase). Tested with real child processes: simultaneous starts, an owner suspended for 11 s, a killed owner.
- `extract()` accepts only memories declared for the NPC in `content/npc_rules.json`, with the declared tier.
- `tests/test_ledger_random.gd`: random events vs a separate model of the rules and of NPC state; exact crash-cut comparison; random hostile calls through `LedgerService`. `tests/test_ledger_persistence.gd`: failed writes at every byte position, byte preservation, blocked repairs, idempotent recovery.
- Run tests only via `./run_tests.ps1` (it passes `-- --ledger-test`, so the real save is never touched).
- Test isolation fails closed (`tests/test_isolation.gd`): any `--script` run without `-- --ledger-test` gets no save at all; in script and test runs `setup()` accepts only plain files under `user://test_tmp/` (an allowlist, because `\\?\`, volume-GUID, `C$`, `::$DATA`, junction and hard-link spellings all reach the real save; each is tested); `run_tests.gd` refuses to start without the flag. `run_tests.ps1` also fails if the real save changed during the run.

## Choices not taken from canon (change if wrong)
- Dahl's baseline dialogue is `personal` (Level Design §13), not the C++ `default`.
- `deposited` / `stolen` have no NPC-side effect yet, same as the C++ core.
