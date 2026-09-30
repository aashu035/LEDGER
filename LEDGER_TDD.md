# LEDGER — Technical Design Document
### System: World-State Persistence & Memory Ledger Architecture

**Companion to:** LEDGER_GDD.md — implements Pillar 3 ("the world remembers what you take") and the Consequence System (GDD §7)

---

## 1. Problem Statement

The hardest engineering problem in LEDGER isn't combat or open-world streaming — it's a save system that must:

- Track **permanent, branching** state changes across potentially hundreds of NPCs and objects
- Support a **buy-back economy** that looks like "undo" to the player but must never actually delete history (Pillar 3)
- Stay query-fast at runtime for dialogue, AI behavior, and quest gating — without replaying a growing log every frame
- Remain debuggable and testable independent of the game engine

A naive "boolean flag per NPC" save system breaks down almost immediately — it can't represent partial buy-backs, can't be audited, and turns into unmanageable flag soup by M3.

---

## 2. Architectural Approach: Event Sourcing

Instead of storing *current* state, store every extraction/deposit/theft/buy-back as an **immutable event**. Current state for any NPC, object, or quest is a *projection* — computed from the relevant slice of events.

This maps directly onto the design pillar: the Ledger event log **is**, literally and mechanically, the thing that "remembers." Nothing is ever deleted — a buy-back is a new event, not a rollback.

```
Event Log (source of truth, append-only)
        │
        ▼
   Projections (derived, cached, rebuildable)
        │
        ▼
Game Systems (dialogue, AI, quests, world dressing)
```

---

## 3. Data Model

### 3.1 MemoryEvent — the atomic unit everything else derives from

```json
{
  "event_id": "uuid",
  "timestamp": "game_time_or_realtime",
  "actor": "player",
  "target_id": "npc.dahl_merchant",
  "memory_tag": "grief.wife_death",
  "weight_tier": "core",          // mundane | significant | core
  "action": "extracted",          // extracted | deposited | bought_back | stolen
  "district": "assessors_quarter",
  "related_event_id": null        // links a buy-back to its original extraction
}
```

### 3.2 Derived Projections — rebuilt from the log, never hand-edited

```json
{
  "npc_id": "npc.dahl_merchant",
  "active_extracted_tags": ["grief.wife_death"],
  "restored_tags": [],            // bought back, but scar remains — see §7
  "mood_modifier": -0.4,
  "dialogue_state": "cold_efficient",
  "available_quests": []          // "grief errand" chain removed
}
```

`WorldFlags` (quest gating) and `FactionStanding` (aggregated from event tags across a district) follow the same pattern — sparse, derived, never authoritative on their own.

---

## 4. System Layers

| Layer | Contents | Mutability |
|---|---|---|
| L0 — Static content | base NPC data, dialogue trees, level geometry | fixed at ship |
| L1 — Ledger (event log) | every MemoryEvent ever recorded | append-only, source of truth |
| L2 — Projections | NPCState, WorldFlags, FactionStanding | derived, cached, rebuildable anytime |
| L3 — Presentation | dialogue selection, NPC schedules, art swaps | reads L2 only, never writes state |

Keeping L3 strictly read-only against L2 is the rule that prevents the "flag soup" failure mode — nothing mutates world state directly; everything goes through an event.

---

## 5. Query & Performance Strategy

- **Index events** by `target_id`, `district`, and `quest_id` so a projection rebuild only replays the relevant slice, not the full log.
- **Snapshot + delta replay:** periodically (e.g., every district transition or N events) snapshot all projections. On load, restore the snapshot and replay only events after it — avoids replaying a 40-hour log on every boot.
- Projections update **incrementally** per event rather than full-rebuilding — standard CQRS pattern, keeps runtime cost O(1) per event instead of O(n) per query.

---

## 6. Save File Structure

Two parts:
1. **Latest snapshot** of all projections (fast load)
2. **Event tail** — events since that snapshot (small, since snapshots happen regularly)

Bounds save size and load time regardless of playthrough length, while the *full* event history stays reconstructable for debugging or a future "memory journal" feature.

---

## 7. Buy-Back / Reversibility

A buy-back is a new `bought_back` event, `related_event_id` pointing at the original extraction. Projection logic then:
- Removes the tag from `active_extracted_tags`
- Adds it to `restored_tags` — **not** identical to "never taken"; this is where the scar lives
- NPC dialogue can reference it (`dialogue_state: "restored_but_changed"`) — extraction leaves a mark even after the debt is repaid

This delivers the buy-back redemption quests from the GDD without ever violating Pillar 3.

---

## 8. Integration Points

| System | Reads from |
|---|---|
| Dialogue | `NPCState.dialogue_state` |
| Combat AI | `active_extracted_tags` on enemies (behavior modifiers) |
| Quest gating | `WorldFlags` + specific `target_id` projections |
| Faction reputation | aggregated `FactionStanding` across a district's events |

No system queries the raw event log directly at runtime — always through a projection. The log is for writing and auditing, not live reads.

---

## 9. Engine Notes

- **Unreal 5:** a `GameInstanceSubsystem` owning the event log, backed by SQLite (via plugin, gives free indexing) or a flat append-only binary log.
- **Unity:** a persistent `ScriptableObject`-backed event bus, or the same SQLite approach via plugin.
- Keep the event log format **engine-agnostic plain data** (JSON/binary, no engine types) — makes it testable in a headless script outside the editor, which matters a lot for a solo dev.

---

## 10. Testing Strategy (before writing any content)

Because this is the highest-risk system, build a **headless test harness** first:
- Feed it synthetic event logs, assert the resulting projections are correct
- Good place to use an AI model well: have one generate large synthetic event sequences (extract → buy-back → extract again → theft) to stress-test projection logic before a single line of quest content depends on it

---

## 11. Build Order

1. Define `MemoryEvent` schema + flat append-only log
2. Build one projection type (`NPCState`) + the test harness above
3. Wire into a single NPC in a grey-box scene — no art, no quest content
4. Only once this is provably correct → move to GDD Milestone M1

---

## 12. Open Risks

| Risk | Note |
|---|---|
| Save bloat over very long playthroughs | Mitigated by snapshot + tail; tune snapshot frequency early |
| Determinism of projection recompute across sessions | Needs a unit test suite, not manual QA |
| "Scar after buy-back" scope creep | Keep it to a dialogue-state flag; resist giving it its own subsystem |

---

*Companion doc to LEDGER_GDD.md — implements GDD §7 (Consequence System) and Milestone M1.*
