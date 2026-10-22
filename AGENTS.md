# LEDGER — rules for every AI agent in this repo

Read this whole file before doing anything. It applies to Claude Code, Antigravity, Freebuff (GLM) and any other tool.

Owner: Aashu (solo dev). LEDGER is a narrative action-RPG (18+ tone): in the City of Arrears memories are currency, and the protagonist Imara repossesses them. Scope is an honest vertical slice: one district (The Assessor's Quarter), stylized indie quality. Not GTA/RDR scale.

## Canon
Source of truth, in this folder: `LEDGER_GDD.md`, `LEDGER_TDD.md`, `LEDGER_Narrative_Bible.md`, `LEDGER_Level_Design_Assessors_Quarter.md`.
Anything called a "patch", "handoff" or "proposal" (including `LEDGER_handoff/`) is NOT canon until Aashu says so.

## Design rules (non-negotiable)
1. Pillars: every mechanic touches memory; no morality meter, only consequence; the world remembers what you take.
2. Event sourcing (TDD): the Ledger is an append-only event log (L1). NPC state, quests and faction standing are projections derived from it (L2). Presentation only reads projections (L3). Never add a separate flag for a fact the Ledger already records.
3. A buy-back is a NEW event linking to the original extraction. It never deletes history. Result: `restored_but_changed`.
4. Dahl: extracting `grief.wife_death` (core) gives `dialogue_state = cold_efficient`, adds the tag to `active_extracted_tags`, and the `grief_errand` quest disappears with no failure message.
5. Beat A (clean tutorial extraction) happens in the Assessment Chamber inside Assessor Hall, NOT Ledger Row. West side going north: South Gate -> Memory Exchange -> Ledger Row.
6. Tone: violence, dark themes and emotional weight are fine. No explicit sexual content; intimacy only by implication.

Imara: plain, tired, slightly hunched. Asymmetric coat (heavy wool one side, sheer "unravelling static" the other). One bare, scarred extraction hand with memory-gold fingertips (gold is reserved for memory; the world is grey/rust). A sealed locket she never opens (her mother's voice).

## Working rules
- Done means verified by running: `./run_tests.ps1` passes (exit 0), or a render/screenshot was actually inspected. Show the output. A tool saying "PASS" or "succeeded" is a claim, not evidence.
- Commit after each working step, and commit only your own paths (`git add <your folder>`). Never `git add -A` / `git add .`, never rewrite history (no amend, rebase or force-push).
- Write code, tests and short notes. No governance or audit documents.
- Design decisions (story, tone, what an NPC does) belong to Aashu. Ask; don't decide.
- Don't mutate frozen or shared assets. Propose the change and wait for approval.
- Never commit or print credentials (`higgsfield's.txt` is gitignored for that reason).
- Hardware is limited (RTX 2050 4GB, 12GB RAM, C: nearly full). Don't install large tools or SDKs without asking.
- Karpathy-style rules (from his Jan 2026 notes, as condensed by the community file): think before coding (state assumptions; ask when unsure instead of guessing), simplicity first (no extra abstractions or speculative features), surgical changes (touch only what the task needs), goal-driven (define the check that proves it's done, then run it). Plan before any multi-file change.
- When explaining code or trade-offs to Aashu, write about 80% of the way to ASD-STE100 (short sentences, one idea each, common words; identifiers unchanged). Not for canon or dialogue.
- Visual checks, in stages: numbers-only tests first; from the district import on, scripted low-resolution (960x540 or less) screenshots against approved golden images; live MCP or computer use only when nothing else can reach the problem, and never while the real save is open.

## Who works where (from 2026-10-02)
Claude Code writes and commits all code, scenes, tests and dialogue. Antigravity and Freebuff are **reviewers only**.

| Role | Who | May do |
|---|---|---|
| Author | Claude Code | Edit and commit everything under `godot/`, `AGENTS.md`, `run_tests.ps1`. Dialogue text still needs Aashu's tone approval. |
| Reviewers | Antigravity, Freebuff (GLM) | Read files, run `./run_tests.ps1`, run the game. **No edits, no commits, no installs.** Report findings to Aashu as text. |
| Owner | Aashu | Canon docs, `godot/content/npc_rules.json` (Claude edits it only with approval), every design decision. |

### Hands off the real save (everyone, reviewers especially)
`%APPDATA%\Godot\app_userdata\LEDGER\ledger.ndjson` (and its `.torn`, `.tmp`, `.lock`) is Aashu's real save. Never create, edit, move, delete or "plant" anything there, not even a sentinel. To prove isolation, record its MD5 before and after and compare; `run_tests.ps1` already does this and fails (exit 3) if anything in it changed. To test against a save, copy it elsewhere or set `$env:APPDATA` to a scratch folder for that process. (2026-10-06: a reviewer overwrote it with a sentinel line; it was restored byte-for-byte, MD5 `3B6FA21FDAA2F8810BA982F57156E27C`.)

### What reviewers check
Report each finding as: file:line, what is wrong, how to reproduce, severity (high / medium / low). A finding without a way to reproduce it is a guess; say so.
1. **Security:** anything that reads or writes files (`LedgerLog`, `LedgerService`, dialogue loading), path handling, JSON parsing of save data, anything that could run code from data, credentials in the repo.
2. **Ledger rules:** can any input write to the log without passing `Ledger.validate()`? Can history be rewritten or deleted? Can a scene keep its own copy of a fact the Ledger records?
3. **Tests:** run `./run_tests.ps1` and paste the RESULT line. Point out any rule that has no test.
4. **Play:** open `godot/project.godot`, press F5, and report what you actually saw.

## Engine
Godot 4.7.2, GDScript. Project root is `godot/`. Unreal is dropped; don't port the Unreal adapter from `LEDGER_handoff/`.
Tests: run `./run_tests.ps1` from the repo root. The core lives in `godot/ledger_core/` (see `godot/README.md`).

## Task 2 contract (grey-box room with Dahl)
`LedgerService` is built and tested (autoloaded; call it from any scene):
- Autoload `LedgerService` (`godot/autoload/ledger_service.gd`):
  - `extract(npc_id: String, memory_tag: String, weight_tier: String) -> String` ("" on success, else the reason it was refused). The memory must be declared for that NPC in `npc_rules.json` under `memories`, with exactly that tier. Tags are matched exactly (no trimming or case-folding).
  - `buy_back(npc_id: String, memory_tag: String) -> String`
  - `npc_state(npc_id: String) -> NpcState` (a copy; read `dialogue_state`, `available_quests`, `active_extracted_tags`)
  - signal `npc_changed(npc_id: String)`
  - `dialogue_lines(npc_id: String) -> PackedStringArray` (lines for the NPC's current `dialogue_state`; empty if none written yet)
  - The save log is `user://ledger.ndjson` (`%APPDATA%\Godot\app_userdata\LEDGER\`) and persists between runs. It is an append-only NDJSON event log, not a database; one save, no slots, no versioning yet.
  - Tests run with `-- --ledger-test` (done by `run_tests.ps1`), which points the autoload at a per-process temp save. Never run tests or scratch scripts against the real save.
- Input: use the `interact` action (E). `ui_accept` is Space/Enter and is also jump. Movement actions `move_forward` / `move_back` / `move_left` / `move_right` are bound to WASD and the arrow keys.
- Dahl's memory: `memory_tag = "grief.wife_death"`, `weight_tier = "core"`.
- Dialogue files: `godot/content/dialogue/<npc_id>.json`, keyed by `dialogue_state`, each a list of lines. For Dahl the keys are `personal`, `cold_efficient` and `restored_but_changed`.
- Scenes choose what to show from `npc_state(id)` only. No scene keeps its own "was extracted" flag.
- One extraction per memory: a tag in `active_extracted_tags` can be bought back; a tag in `restored_tags` can never be extracted again, so show no extract prompt for it.

## Decisions (Aashu)
- 2026-09-30: one extraction per memory, enforced in Ledger validation.
- 2026-09-30: Dahl's errand object is his late wife's grey shawl, left folded on the bed at their house. No lockers, no debt seizure.
- 2026-09-30: district Rev 35 is the LOCKED baseline for the vertical slice. On import, drop the `ReviewLabel`, `REV5` and `LD` debug groups, the stray `deco_street_lamp` at the origin, and (added same day) the five review cameras `Camera_DistrictStreet`, `Camera_EyeLevel_R4`, `Camera_TopDown_LD`, `Camera_TopDown_R4`, `Camera_VerticalSlice`. The district contains no cameras. Also dropped (same day): `Block_5`, an old massing block that enclosed Dahl's stall and the street in front of it. Known issues left as-is until one tidy-up revision after the walkthrough: `Block_0` blocking the west road north of z -50, and the `WestCorridor_SouthGuideR` post mid-road; the tidy-up should also remove `Block_5` from the district itself (currently only removed on import). No district edits before then.
- 2026-10-02: Claude does all authoring; Antigravity and Freebuff only review (see "Who works where").
- 2026-10-03, persistence contract (Q1-Q5, approved):
  1. An event is saved only when the whole line + "\n" was written, `flush`/`close` reported no error, and the file grew by exactly that many bytes. Order: persist -> verify -> apply state -> notify scenes. "Saved" means handed to the OS, not proof against a power cut (Godot has no fsync).
  2. Single writer: one running game owns the save; anyone else is read-only. (Mechanism replaced 2026-10-06, see below; the heartbeat lock allowed two writers after a pause longer than 10 s.)
  3. A last line without "\n" is never history, even if it is a valid event: it goes to `ledger.ndjson.torn` as raw bytes plus one \n separator.
  4. Memories are declared per NPC in `npc_rules.json` (`memories: {tag: {weight_tier}}`), populated only from approved canon. Undeclared, malformed or near-duplicate tags are refused, never normalized.
  5. Three cases: a write failure during play turns saving off for the session (no repair); a torn last line is quarantined at startup; any other damage is refused and left byte-for-byte untouched. Recovery checks every complete line before changing anything, never promotes an unconfirmed tail, and is idempotent.
- 2026-10-06, write outcome (refines Q1/Q5): after every append the log reads back what is on disk, so the running game and the next load always agree on whether an event exists. Whole line + "\n" on disk = saved (applied and announced; if the OS reported an error on the way, saving still turns off). Nothing or a fragment without "\n" = not saved (saving off; the next load sets the fragment aside). Anything else, or unreadable = unknown: not applied, saving off, the player is told to restart. Return codes alone never decide.
- 2026-10-06, single-writer mechanism (approved; Windows-only for this phase): each copy that wants the save creates its own claim file in `ledger.ndjson.lock/` and keeps it open all session. Windows won't let another process delete (or rename the folder around) a file a live process holds open, and frees it when that process exits or is killed. So a claim can be cleared only once its owner can no longer write; suspended, sleeping or clock-skewed owners keep it; no timestamps. After claiming, a copy lists the folder again and backs off if any other claim is there. Godot opens files with read/write sharing, so holding the save open would not exclude writers. Linux and macOS allow deleting open files, so there the save always opens read-only.
- 2026-10-06, camera: keep first person for the whole game. Dahl's counter is lowered only in the planned tidy-up revision of the frozen district, keeping the stall's design and proportions as far as practical. Until then Dahl being hidden behind the counter is expected, not a code defect.
- 2026-10-06, Beat A: unresolved. Target NPC, memory tag, weight tier and whether Dahl is locked until Beat A are all TBD. No Beat A data in `npc_rules.json`, no Dahl gate, no Beat A event until Aashu approves canonical values. The non-canon state/trigger docs are not implementation authority. Reviewers should not block other work on this.
- 2026-10-06, gate: no new implementation on top of `7e1385a` until Antigravity and Freebuff have each reviewed it independently and it is approved. **Cleared 2026-10-07**: Antigravity approved; Freebuff approved with one medium test gap (path aliases of the real save) and one low caveat (it couldn't rerun the child-process tests from its workspace); Aashu approved the persistence work for development to continue, with the path-alias check as a hardening item.
- 2026-10-07, test saves: script and test runs may only open saves that are plain files under `user://test_tmp/` (an allowlist, `LedgerService.is_test_save()`). A denylist of the real save's spellings can't work on Windows: `\\?\` and `//?/` prefixes, the volume-GUID path, the `C$` share, `::$DATA`, junctions and hard links all open the same file (shown in `tests/test_isolation.gd`). Remaining gap: a hard link to the real save planted inside `test_tmp` itself would pass (Godot can't see link counts). The game (F5) is unaffected.
- 2026-10-07, save layer CLOSED: the persistence bundle is approved as is, and the hard-link gap above is accepted for this solo game. No further save hardening, Windows edge-case handling or lock-folder cleanup unless an actual gameplay test exposes a real defect.
- 2026-10-19, save layer REOPENED for one defect only (Codex finding 1): an existing save that could not be read loaded as empty, and the next write added a second `evt-000001`, after which the save refused to load. Fix: a failed or short read refuses the load with "could not read the existing save"; writing stays off; nothing is written, renamed, truncated or repaired; an append refuses while the expected size is unknown (-1); a missing save still starts a new game and saves. Tests: the `fault_read_fails` seam, plus a Windows test where a child process holds the scratch save open with no sharing and signals before the load is tried. No other save changes. The layer stays open until Antigravity/Freebuff have reviewed this fix and the outcome is recorded here.
- 2026-10-07, district: never edit district geometry inside Godot. Anything that blocks traversal (e.g. `Block_0` at the west road's north end) is reported to Aashu and fixed in Higgsfield, so the map stays the single source of truth. On import, drop the debug groups (`ReviewLabel`, `REV5`, `LD`).
- 2026-10-07, Rev 36 import rule (replaces the Rev 35 exact-name list): (1) drop every CAMERA object (Rev 35 has 11: five `Camera_*` and six `REV5_Cam_*`, including `REV5_Cam_WestCorridor`); (2) drop objects whose names start with `ReviewLabel`, `REV5_`, `Aim_REV5`, `Focus_REV5`, `Path_REV5`, `LD_`; (3) `LD_GroundBand`, `LD_MidBand`, `LD_UpperBand` are level-design guide strips, not walkable geometry; (4) log every dropped object by name, with a total; nothing is dropped silently; (5) drop no other mesh: `Block_5`, `deco_street_lamp`, `WestCorridor_SouthGuideR` and the counter fix are done in Higgsfield for Rev 36; (6) if the log shows an unexpected name, stop and report it. Review cameras and debug objects stay in Higgsfield for QA. Checked against Rev 35: `WP_1`..`WP_6` are the west camera's waypoints, children of `Path_REV5_Cam_WestCorridor`, so they go with it and appear in the log. Animation rule (refined same day): (7) remove only the west camera's animation; if the `AnimationPlayer` is then empty, drop it and log it; if it holds other animations, keep it and stop and report their names. In Higgsfield that animation is the action `Path_REV5_Cam_WestCorridor` on `REV5_Cam_WestCorridor`, but checked in the Rev 35 import, Godot names it `REV5_Cam_WestCorridor` (after the object; length 6.97 s, both tracks target `REV5_Cam_WestCorridor`), so matching the action name finds nothing. Open, waiting on Aashu: match by that Godot name, or by "every track targets a dropped node".
- 2026-10-08, Rev 36 tidy-up adds: remove `SouthGate.001` and `SouthGate_Arch.001` in Higgsfield. They are exact duplicates of `SouthGate` and `SouthGate_Arch` (same transform, mesh, bevel and material: `RB_Stone` and `RB_Dark`; checked read-only on Rev 35). `WestCorridor_SouthGuideL` stays; only `SouthGuideR` (mid-road) goes. Future Higgsfield audits sent to reviewers must include `AGENTS.md`.
- 2026-10-10, Rev 36 manifest (Aashu). Removed: `Block_5`, `deco_street_lamp`, `WestCorridor_SouthGuideR`, `SouthGate.001`, `SouthGate_Arch.001` (320 -> 315 objects, before the changes below). Kept, exactly one each: `SouthGate`, `SouthGate_Arch`, `WestCorridor_SouthGuideL`. Hall access: `AssessorHall_Forecourt` lowered to ground level, so the chamber floor and `AssessmentChamber_Threshold` are exposed; no step higher than 0.3 m from the plaza through the portal to the plinth (Rev 35 has a 3.7 m wall up to the forecourt and a 3.6 m drop into the chamber). `Bridge_North` no longer passes through the Hall interior. Every level change on a walking route is a ramp of 30 deg or less, no stepped stairs. Stall: the pillars stay; Dahl (`DahlMarker`) moves sideways, clear of the middle pillar (x -58), behind the lowered counter on open floor; `Dahl_StallBase` only under the counter front; `Dahl_MemoryCase_*` and `Dahl_MemoryGlow_*` move to the backboard and keep their size. Still open: counter top about 1.05 m and the 1.40 m limit for stall pieces between the player and Dahl (from Aashu's 2026-10-08 list, not yet confirmed); the animation match rule (see 2026-10-07). Not yet authorized: the Higgsfield edit itself and who builds it. The district stays frozen until Aashu says so.
- 2026-10-07, Task 3 on Rev 36 (after Aashu's manual F5 and sleep tests pass, and only once the Rev 36 asset with the approved tidy-up exists): import it, keep the first-person camera, make the district traversable, place Dahl at his stall, and make sure the Assessment Chamber is inside the Hall and reachable. No Beat A values, and no changes to camera design, Beat A rules, memory tags, target NPCs or progression gates.

## Task 3 contract (district)
- `res://assets/district/assessors_quarter_rev35.glb` is the locked Rev 35 district (byte-identical to Higgsfield; MD5 `f6ca09a7...`). Its import script already drops the debug groups and stray lamp and gives every mesh static collision. Instance it; never edit or re-export it.
- Coordinates are metres, Y up, north = -Z, west = -X.
- Anchors inside it (use their mesh bounds' centre): `PlayerStart` (-10, 83), `DahlMarker` (-58, -9), `AssessmentChamber_ExtractionPlinth` (0, -56.5). `PlayerStart` and `DahlMarker` are placeholder boxes with no collision; hide them in the game scene.
- The district has 13 lights but no sky or environment; the game scene adds its own WorldEnvironment.

## Where we stopped (update at the end of every session)
- 2026-10-06: Antigravity's review of `7e1385a` found the heartbeat-lock race (real), a write-verification gap (real) and test isolation relying on a flag (real). `7e1385a` stays NOT approved. A reviewer also overwrote the real save; it was restored byte-for-byte. Fixes, each its own commit, each guard broken on purpose and caught by a test, real save MD5 unchanged after every run:
  - `17f5050` real-save guard in `run_tests.ps1` + reviewer hands-off rule;
  - `54c5e1c` (C) tests and tools fail closed, never open the real save;
  - `558be93` (B) every append read back; game and next load always agree;
  - `f223cc6` (A) held claim files replace the heartbeat lock (see Decisions).
- 2026-10-07: both reviews in, gate cleared (see Decisions). Freebuff's path-alias gap was real: seven alias spellings opened the planted save past the old guard. Fixed by the test-save allowlist, with alias tests run in child processes against a planted save.
- 2026-10-07: save layer closed (see Decisions). Waiting on Aashu's manual checks: an F5 play-through (walk to Dahl, press E twice), and sleep/hibernate while the game owns the save, then start a second copy (expected read-only).
- 2026-10-10: Rev 36 manifest decided (see Decisions), with two items open. E0.1 still has no PASS/FAIL report; run both checks with a scratch `APPDATA` (both copies for the sleep check). Tests: 89 passed, exit 0, real save MD5 unchanged. No Rev 36 asset exists yet.
- Next: once those pass and Rev 36 exists, Task 3 on Rev 36 (see Decisions). Nothing before that. Beat A stays open until Aashu sets its values.
- 2026-10-19 (session 2026-10-22): `run_tests.ps1` now fails on a missing Godot, a failed import, a missing or malformed `RESULT` line, any failed test, or fewer passes than its baseline (`runner_selfcheck.ps1` proves each case). Unreadable-save fix in (see Decisions): 93 passed, exit 0, real save MD5 unchanged. Review of the fix: not done yet (Antigravity/Freebuff). E0.1 must be run against this code.
- For reviewers: the repo is `C:\Users\Harsh\OneDrive\Desktop\AI_Lab\LEDGER`, the Godot project is its `godot/` folder (run Godot with `--path` pointing there, or tests can't find `res://tests/...`).

## Open questions (waiting on Aashu)
- Beat A canonical values (see Decisions, 2026-10-06).
- Choices made in the core without canon: Dahl's baseline dialogue is `personal`; `deposited`/`stolen` don't change NPC state yet.
- Open, unverified (2026-10-19): if moving a torn tail fails after it was already appended to `.torn` (e.g. the repaired copy can't be written), each later start may append the same fragment to `.torn` again. Needs a regression test before any fix; not fixed.

## Higgsfield 3D projects (connector; free plan, 0 credits)
- District `070beb6b-1d45-4d85-ab8e-e42e2263cdc8`: FROZEN. No edits without Aashu's explicit approval. Rev 35 is the locked baseline.
- Imara `5a48b560-7202-41f4-9435-b12832882f21` "Imara Character Study": Rev 6. Source of truth is `LEDGER_handoff/imara_v6_build.py`.
- Other projects (Asset Forge, AAA Realistic Character Asset Forge, Scratch 3D Character Reference) were made outside the Claude chat. Inspect before assuming anything.
- Never spend credits without a `get_cost` preflight and Aashu's OK.
- Local `.blend` files are read-only until Aashu asks otherwise.
