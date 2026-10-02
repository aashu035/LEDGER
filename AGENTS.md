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

## Who works where (from 2026-10-02)
Claude Code writes and commits all code, scenes, tests and dialogue. Antigravity and Freebuff are **reviewers only**.

| Role | Who | May do |
|---|---|---|
| Author | Claude Code | Edit and commit everything under `godot/`, `AGENTS.md`, `run_tests.ps1`. Dialogue text still needs Aashu's tone approval. |
| Reviewers | Antigravity, Freebuff (GLM) | Read files, run `./run_tests.ps1`, run the game. **No edits, no commits, no installs.** Report findings to Aashu as text. |
| Owner | Aashu | Canon docs, `godot/content/npc_rules.json` (Claude edits it only with approval), every design decision. |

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
  - `extract(npc_id: String, memory_tag: String, weight_tier: String) -> String` ("" on success, else the reason it was refused)
  - `buy_back(npc_id: String, memory_tag: String) -> String`
  - `npc_state(npc_id: String) -> NpcState` (a copy; read `dialogue_state`, `available_quests`, `active_extracted_tags`)
  - signal `npc_changed(npc_id: String)`
  - `dialogue_lines(npc_id: String) -> PackedStringArray` (lines for the NPC's current `dialogue_state`; empty if none written yet)
  - The save log is `user://ledger.ndjson` and persists between runs. Extract / buy-back can be repeated in any order the rules allow.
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

## Task 3 contract (district)
- `res://assets/district/assessors_quarter_rev35.glb` is the locked Rev 35 district (byte-identical to Higgsfield; MD5 `f6ca09a7...`). Its import script already drops the debug groups and stray lamp and gives every mesh static collision. Instance it; never edit or re-export it.
- Coordinates are metres, Y up, north = -Z, west = -X.
- Anchors inside it (use their mesh bounds' centre): `PlayerStart` (-10, 83), `DahlMarker` (-58, -9), `AssessmentChamber_ExtractionPlinth` (0, -56.5). `PlayerStart` and `DahlMarker` are placeholder boxes with no collision; hide them in the game scene.
- The district has 13 lights but no sky or environment; the game scene adds its own WorldEnvironment.

## Open questions (waiting on Aashu)
- Camera: first person hides Dahl behind his counter (counter top y 2.95 on a 1.3 m base, eye height 1.5). Either third person for the whole game, or keep first person and lower the stall in the tidy-up revision. Not a code defect; don't change the camera until Aashu decides.
- Beat A: canon orders the beats (clean extraction, then Dahl) but defines no Beat A target, memory, or Dahl lock. `LEDGER_Act1_StateMachine_v0.1`, `LEDGER_LDD8_Trigger_Patch_v0.1` and the Rev36 handoff are not in this folder and are not canon. Don't build a gate until Aashu approves a source.
- Choices made in the core without canon: Dahl's baseline dialogue is `personal`; `deposited`/`stolen` don't change NPC state yet.

## Higgsfield 3D projects (connector; free plan, 0 credits)
- District `070beb6b-1d45-4d85-ab8e-e42e2263cdc8`: FROZEN. No edits without Aashu's explicit approval. Rev 35 is the locked baseline.
- Imara `5a48b560-7202-41f4-9435-b12832882f21` "Imara Character Study": Rev 6. Source of truth is `LEDGER_handoff/imara_v6_build.py`.
- Other projects (Asset Forge, AAA Realistic Character Asset Forge, Scratch 3D Character Reference) were made outside the Claude chat. Inspect before assuming anything.
- Never spend credits without a `get_cost` preflight and Aashu's OK.
- Local `.blend` files are read-only until Aashu asks otherwise.
