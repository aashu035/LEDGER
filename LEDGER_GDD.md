# LEDGER
### Game Design Document — v0.1 (Vertical Slice Scope)

**Genre:** Action-RPG / Systemic Open World
**Platform:** PC (primary), console-portable later
**Tone:** Mature, melancholic sci-fantasy — weight without nihilism
**One-line pitch:** In a city where your past can be pawned like currency, a debt collector who repossesses memories for a living can't bring herself to open the one locket holding her own.

---

## 1. Vision & Pillars

Every design decision gets checked against these three. If it doesn't serve at least one, cut it.

1. **Every mechanic touches memory.** Combat, economy, traversal, dialogue — all route through the same system.
2. **No morality meter — only consequence.** Taking a memory isn't "evil." It's a transaction with a permanent, visible cost.
3. **The world remembers what you take.** NPCs, environments, and quest availability shift permanently. Nothing resets.

---

## 2. Protagonist — Imara

- **Role:** Licensed Assessor (memory debt collector) for the city of Arrears
- **Core ability:** Sees and extracts memories from people, objects, and places
- **Personal hook:** Wears a locket she's never opened — the one memory she refuses to touch. Unlike every extracted memory in the city (banked, theoretically buyable back), this one exists nowhere else. Lose it, and it's gone for good.
- **Visual direction:** plain, tired, slightly hunched under the weight of others' pasts. One bare "extraction hand," scarred and faintly translucent at the fingertips. Asymmetric coat — heavy wool / unraveling static-fabric — as the visual metaphor for a fraying identity.

---

## 3. Core Gameplay Loop

```
Explore → spot memory-bearing target → extraction choice moment
   → spend/trade the memory → world state mutates → new paths/quests open or close
```

Runs at every scale: one fight, one conversation, or a whole district's arc.

---

## 4. Core Mechanics

### 4.1 Extraction (the one verb)
- **Combat:** pull a defining memory from an enemy mid-fight to weaken or reshape them (a golem loses the memory that gives it form; a guard loses his training and panics).
- **Dialogue:** extract a memory to unlock information — the NPC loses it forever *in their experience*, even though it now sits in a Ledger vault.
- **Environment:** "read" memories left in objects/walls — doubles as the environmental puzzle and lore-delivery system.

### 4.2 The Ledger (currency + capacity system)
- Extracted memories become currency, tiered by weight (mundane / significant / core).
- Imara has a **capacity limit** — carrying too many degrades her own sense of self (soft debuff + narrative flavor), forcing regular spending over hoarding.
- Memories in the vaults are **technically buyable back** — but usually only by the wealthy. This is the game's central social tension and quietly justifies most side-quest structures.

### 4.3 Unmaking (combat frame)
- No traditional weapon progression. Power comes from *which* memories you've learned to extract and how skillfully.
- Ability tree branches by memory *type* (Grief / Joy / Fear), not generic skill points.

---

## 5. World — The City of Arrears

Three districts map directly onto the faction system. **Vertical slice = one fully-built district** — recommend The Assessor's Quarter, since it teaches the core loop most directly.

| District | Faction | Visual identity |
|---|---|---|
| The Vaults | The Assessors | cold, bureaucratic — marble and brass |
| Hollowmarket | The Undertow | cramped, neon-lit black-market sprawl |
| Stillwater | The Unburdened | quiet, poor, deliberately memory-rich |

---

## 6. Faction System

| Faction | Philosophy | Reaction to your extractions | What they offer |
|---|---|---|---|
| **The Assessors** | Memory is an asset — bank it, trade it | Rewards clean, "official" extraction | Vault access, buy-back questlines |
| **The Unburdened** | Refuse to sell any memory | Hostile if you extract from their people | Unique lore, resistance to your ability |
| **The Undertow** | Steal rather than buy | Approves theft, distrusts "official" extraction | Black-market shortcuts, fencing |

---

## 7. Consequence System (world-state mutation)

Sample pattern every scripted NPC follows:

| NPC | Memory taken | Immediate change | Quest impact |
|---|---|---|---|
| Merchant Dahl | His late wife | Cheaper prices, colder personality | Loses the "grief errand" chain permanently |
| Guard Captain Rees | His first kill | More reckless in combat | Opens a "buy it back" redemption quest later |

**Technical flag:** this is the hardest engineering problem in the project — not combat, not open-world streaming, but a save system tracking permanent, branching mutation across dozens of NPCs. Full spec belongs in a separate Technical Design Doc.

---

## 8. Quest Design Framework

**Main arc (3-act shape):**
1. Learn the trade, take a "clean" first extraction — don't yet understand the cost.
2. Discover the buy-back economy is rigged toward the wealthy — moral complication.
3. Decide whether Arrears' entire memory-economy should exist — and what to do with your own locket.

**Side quest template (repeatable):**
`Hook → extraction dilemma (no "correct" choice) → visible world consequence → optional buy-back redemption arc later`

---

## 9. Scope & Roadmap

| Milestone | Deliverable |
|---|---|
| M0 | Pillars locked, one-page pitch |
| M1 | Grey-box prototype: extract → spend → one NPC visibly changes |
| M2 | Vertical slice: The Assessor's Quarter, full art pass, one full quest chain |
| M3 | Second district + faction reactivity |
| M4 | Content scale-up |
| M5–M7 | Alpha → Beta → Polish |

---

## 10. Risk Register

| Risk | Mitigation |
|---|---|
| Scope creep past vertical slice | Hard content freeze — one district only until M2 |
| Save/world-mutation complexity | Prototype the save architecture *before* writing quest content |
| Consequence fatigue (too many deep NPC trees) | Deep trees for ~20–30 key NPCs only; rest use lightweight tags |
| Multi-model content drift | Single source-of-truth doc + human approval gate before merging any drafted content |
| Solo-dev burnout | Milestone cadence with hard stops, not open-ended "keep building" |

---

## 11. Next Documents to Build

This GDD is the spine. Natural next artifacts, in priority order:
1. **Technical Design Doc** — save/world-state architecture (the actual hard problem)
2. **Narrative bible** — full lore, faction histories, Imara's arc beat-by-beat
3. **Level design doc** — The Assessor's Quarter, room by room
4. **Art bible** — palette, material language, the gold "memory glow" rule

---

*Working draft — built to be edited, not treated as final.*
