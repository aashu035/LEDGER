# LEDGER — Level Design Document
### The Assessor's Quarter — Vertical Slice District

**Companion documents:** LEDGER_GDD.md · LEDGER_TDD.md · LEDGER_Narrative_Bible.md

**Status:** Vertical-slice design
**District:** The Assessor's Quarter
**Primary purpose:** Teach the game's core loop while introducing the central contradiction of the memory economy.

---

## 1. District Role

The Assessor's Quarter is the player's first substantial open-world district. It must establish five ideas simultaneously:

1. Memory is a commodity.
2. Imara's extraction ability is useful, precise, and morally uncomfortable.
3. Every extraction changes a person rather than merely producing loot.
4. The official system is orderly because it is powerful, not because it is necessarily just.
5. The city is systemic: NPC state, dialogue, quests, faction standing, and future access all derive from what the player does.

This district is not a conventional tutorial zone. It's a controlled social experiment in which the player is allowed to experience the Ledger's benefits before being forced to confront its cost.

---

## 2. Player Experience Target

Intended emotional progression:

> Professional confidence → curiosity → discomfort → complicity → doubt

The player should initially think: *"This is simply how the city works."*
By the end of the district: *"I understand how the city works. I am no longer sure it should."*

Imara begins in the same mental position. Her arc advances through gameplay, not exposition — the Narrative Bible establishes her starting belief as professional distance: she sees the Ledger as a service because people technically choose what they sell.

---

## 3. District Identity

**Visual character** — wealthy without being luxurious; clean without feeling humane; monumental without becoming fantastical spectacle; bureaucratically maintained; visibly older than the institution currently occupying it. Contrasts deliberately with Hollowmarket and Stillwater.

**Dominant materials:** weathered marble, dark brass, iron, concrete, smoked glass, aged paper, mechanical accounting instruments, memory-vault glass, oxidized copper.

**Environmental color:** the established desaturated city palette holds throughout. Warm gold is reserved exclusively for memory phenomena and memory-related interfaces — grey/rust reads as the ordinary physical world, gold reads as memory. That rule holds for the entire game.

---

## 4. Spatial Structure

The Quarter is a compact vertical open-world district, not a corridor. The player should see major landmarks from multiple positions and build a spatial mental model gradually.

```
                    NORTH
                      │
              ┌───────────────┐
              │  MASTER VAULT │
              │     GATE      │
              └───────┬───────┘
                      │
              ┌───────┴───────┐
              │ ASSESSOR HALL │
              └───┬───────┬───┘
                  │       │
        ┌─────────┘       └─────────┐
        │                            │
   LEDGER ROW                   CIVIC STEPS
        │                            │
        │                      ┌─────┴─────┐
        │                      │ DEBTORS'  │
        │                      │ DISTRICT  │
        │                      └─────┬─────┘
        │                            │
   MEMORY EXCHANGE             LOWER ALLEYS
        │                            │
        └──────────────┬─────────────┘
                        │
                   SOUTH GATE
                        │
                 TOWARD HOLLOWMARKET
```

Design abstraction, not final architecture — exact geometry gets established during grey-boxing.

---

## 5. Major Areas

### 5.1 South Gate
First entry point. Teaches city navigation, environmental memory cues, faction visibility, district landmarking.

*Environmental storytelling:* a public debt board lists citizens scheduled for assessment. Some names are crossed out; others carry gold notation indicating recovered or transferred memories. Presented as normal municipal administration — that's the point.

### 5.2 Ledger Row
The commercial spine — stores, brokers, minor assessors, licensed memory traders. Low-risk transactions, flavor extractions, the equipment/service economy, first optional NPC consequences, tutorialized memory categories. Deliberately full of non-load-bearing extraction opportunities: the player should learn that extraction isn't always a quest action — sometimes a memory is simply there.

### 5.3 Memory Exchange
A public-facing financial institution — where the player first sees the gap between "memories are technically buyable back" and "not everybody can afford to." A large transparent vault holds hundreds of softly glowing memory capsules; the wealthy enter private rooms while poor citizens wait outside. No exposition required — the architecture tells the story.

### 5.4 Debtors' District
Residential streets around Assessor administration — narrower, darker, less maintained, more improvised. NPC density increases; extraction becomes personal rather than transactional.

### 5.5 Assessor Hall
The institutional center — Imara's professional home. Assessment chambers, clerk offices, training rooms, records archive, disciplinary offices, secure elevator access. Should feel safe to Imara initially; its later transformation depends on player progression and story state.

### 5.6 Master Vault Gate
The district's northern end. Not meaningfully accessible in the vertical slice — the point is controlled mystery. The player sees security layers, sealed elevators, inaccessible vault doors, references to restricted archival material, and should come away understanding: *there is something beneath this institution that ordinary Assessors aren't allowed to see.* Plants the later Vault Zero reveal from the Narrative Bible.

---

## 6. Verticality

Three traversal bands that carry social meaning, not just navigation:

| Level | Contents | Social reading |
|---|---|---|
| Ground | markets, debtors, civic services, public assessment rooms | people being assessed |
| Mid | balconies, Assessor offices, bridges, clerk archives, rooftops | people administering the system |
| Upper | restricted administration, vault infrastructure, surveillance, ceremonial architecture | people controlling the system |

---

## 7. Traversal Philosophy

Traversal should reward observation — the player frequently sees an NPC from another street, a memory event from a balcony, an inaccessible vault door from a rooftop, a side route through an office, a faction contact hidden below an official location. The district should feel like overlapping systems, not a collection of mission rooms.

---

## 8. Core Story Beats

### Beat A — Clean Extraction
**Location:** Assessment Chamber · **Purpose:** tutorialize extraction · **Narrative state:** Imara sees the transaction as legitimate professional work

Loop: `Observe → identify memory → extraction → receive payment`. No dramatic consequence yet — the target explicitly consents, the extraction feels clinical and precise. This establishes the baseline everything later gets judged against.

### Beat B — Merchant Dahl
**Location:** Ledger Row / Memory Exchange boundary · **Story role:** first major crack in Imara's worldview

*Pre-extraction:* Dahl remembers his wife, is emotionally distracted, runs slightly inefficiently, offers a grief-related side quest.

*Extraction:* `memory_tag: grief.wife_death · weight_tier: core · action: extracted`
*Projection:* `dialogue_state → cold_efficient` · `active_extracted_tags += grief.wife_death`

His warmth disappears, prices improve. The system should never say *"you made the bad choice"* — it should demonstrate *"you made a useful choice."* The discomfort has to come from the player, not a judgment overlay.

**Quest mutation:** before extraction, Dahl asks Imara to retrieve an object connected to his late wife (the Grief Errand). After extraction, the quest simply disappears — no failure message, no notification. The player discovers Dahl no longer needs it. This is the district's core lesson: **quest disappearance can be a consequence, not a bug.**

### Beat C — The Buy-Back Discovery
**Location:** Memory Exchange

The player watches a wealthy patron buy back a significant memory, effortlessly. Later, Dahl's memory appears in the same system — priced far beyond what he could ever afford. Shown through visual comparison, not exposition.

### Beat D — Stillwater Contact
A small Unburdened presence exists inside the Quarter — first faction contrast. They refuse to treat memories as assets.

Player choices: extract / refuse / talk / return later with more information.

Canonical row: *"Refuse to extract from a Stillwater elder"* → elder remains whole, dialogue turns guarded, an Unburdened storyline unlocks, `FactionStanding(Unburdened)` rises.

### Beat E — Undertow Contact
Not a conventional quest-giver — first contact should feel accidental (possible placement: a service alley behind the Memory Exchange). Imara discovers a shadow economy running beneath an apparently legitimate transaction. The offer: *someone can steal a memory instead of buying it back.* Introduces official theft vs. unofficial theft as a real distinction, not a "join the criminal faction" quest.

### Beat F — Internal Pressure
After enough irregularities accumulate — repeated unusual extractions, an Undertow-linked event, a Stillwater refusal pattern, buy-back anomalies, intervention in a protected case — Assessor behavior shifts: different dialogue, more observation, restricted doors, suspicious clerks, altered patrols. Triggered through event projections, not a linear scripted flag. First proof that the institution remembers Imara too.

### Beat G — Childhood Mirror
The Quarter eventually presents a case structurally identical to Imara's own childhood — someone about to lose a memory to inherited debt. This is the Act 2 transition where she intervenes off the books. The level should mirror the geography of her childhood assessment visually — same chair, same brass instruments, same paperwork — different person. Imara recognizes the pattern; the player understands why it matters without a line of dialogue explaining it.

---

## 9. NPC Matrix

Load-bearing NPCs — their states materially affect the district.

| NPC | Initial state | Memory | Extraction effect | Quest effect |
|---|---|---|---|---|
| Merchant Dahl | Warm / distracted | `grief.wife_death` | `cold_efficient` | Grief Errand removed |
| Captain Rees | Disciplined | `fear.first_kill` | reckless | Redemption pathway |
| Stillwater Elder | Guarded | core cultural memory | trust/hostility branch | Unburdened archive access |
| Assessor Clerk | Neutral | professional memory | procedural shift | access/restriction changes |
| Undertow Fence | Suspicious | identity-related memory | relationship change | Fence track |

Only Dahl and Rees are currently ratified by the Narrative Bible. The remaining three are level-design placeholders pending narrative ratification before implementation.

---

## 10. Extraction Taxonomy

Three layers, deliberately separated to prevent the consequence fatigue flagged in the GDD's risk register:

- **Load-bearing** — modifies NPC projection, quest availability, faction standing, future access (`grief.wife_death`, `fear.first_kill`)
- **Supporting** — modifies dialogue, schedules, local behavior (a first day at the Hall, a memory of a former colleague, a neighborhood fire)
- **Ambient** — lore, environmental texture, optional world-building; removing these never produces systemic branches

Keeps the "world remembers everything" fantasy intact without giving every NPC a full consequence tree.

---

## 11. Combat Placement

Limited combat — the Quarter isn't a combat arena, it's a demonstration of Unmaking. Example encounter: an Assessor security construct blocks an unauthorized route. Rather than destroying it conventionally, Imara extracts the memory that gives it purpose (`directive.protect_vault`) — aggression collapses, the route opens, the memory adds to her capacity, and the security network registers an anomaly. Establishes the combat philosophy (memory type over weapon progression) without a single new system.

---

## 12. Faction Space Ownership

Each faction occupies a different spatial layer, so players read faction identity spatially before they understand the ideology behind it:

- **Assessors** — visible / official / elevated (Hall, Vault, Exchange)
- **Unburdened** — peripheral / residential / communal (debtor streets, gathering spaces, hidden archive access)
- **Undertow** — invisible / substructural (alleys, maintenance tunnels, forgotten basements, service routes)

---

## 13. World-State Examples

**Dahl, extracted:**
```
before: mood=warm/distracted · quest=grief_errand · dialogue=personal
after:  active_extracted_tags += grief.wife_death
        dialogue_state = cold_efficient
        quest_available(grief_errand) = false
```
A projection rebuild produces the state — no quest system independently "remembers" the player took Dahl's memory; it's all derived.

**Dahl, bought back:**
```
event: action=bought_back · related_event_id=original_extraction
projection: active_extracted_tags -= grief.wife_death
            restored_tags += grief.wife_death
            dialogue_state = restored_but_changed
```
Dahl remembers her again — but doesn't behave exactly as before. The player should be able to tell the difference without a system notification.

---

## 14. District State Escalation

Not authored as separate "levels" — presentation of the underlying event state.

| Suspicion | Presentation |
|---|---|
| Low | normal patrols, ordinary clerk dialogue, open public areas |
| Moderate | clerks recognize Imara, guards inspect transactions, some conversations turn guarded |
| High | restricted routes, surveillance, Assessor investigation scenes, more Undertow opportunities, hostile institutional dialogue |

---

## 15. Quest Architecture

Every major quest in the district follows the same shape:

```
Hook → Choice/Extraction → MemoryEvent → Projection update
     → Visible world consequence → New/lost access or altered relationship → Later payoff
```

---

## 16. Exploration Rewards

Memory traces in architecture, hidden memories embedded in objects, alternate routes, overheard faction conversations, inaccessible vault mechanisms, records foreshadowing Vault Zero, NPCs alterable before a quest formally introduces them. The best rewards are information and systemic leverage — not generic loot.

**Environmental memory language:**
- *A former assessment room* — extracting its historical memory triggers a brief visual reconstruction: chairs occupied, clerks working, a debtor waiting, a memory being catalogued.
- *A sealed vault corridor* — fragmented gold impressions from memories deliberately removed from official history. Groundwork for Vault Zero, without naming the answer.

---

## 17. Landmark Visibility

Three landmarks stay visually legible at all times: **Assessor Hall** (central institutional silhouette), **Master Vault** (largest secure structure), **South Gate** (transition toward the broader city). Orientation should come from landmarks, not minimap dependency.

---

## 18. Vertical Slice Boundary

The slice ends at a deliberate threshold: the **Master Vault Gate**. The player can reach it, inspect it, and discover evidence that something exists beneath the official archive — but can't meaningfully enter Vault Zero yet. The gate is both a spatial boundary and a narrative promise.

---

## 19. Grey-Box Implementation Order

1. **Spatial prototype** — South Gate, Ledger Row, Assessor Hall, Memory Exchange, Debtors' District, Master Vault Gate. No art polish — movement, scale, sightlines, traversal only.
2. **NPC state prototype** — Dahl, Rees, one Unburdened NPC, one Undertow contact. Each must produce a real event and projection change.
3. **Extraction prototype** — perception, extraction, capacity, memory inventory, event creation.
4. **Consequence prototype** — Dahl visibly changes after extraction; the quest disappears through projection, not a hand-written flag.
5. **Faction prototype** — `AssessorStanding`, `UnburdenedStanding`, `UndertowStanding` as derived projections.
6. **Art pass** — only after the systemic slice survives testing.

---

## 20. Technical Contract

The level may not invent independent state variables where an existing Ledger event already represents the same information.

**Correct:** `MemoryEvent → Projection → NPC / Quest / Faction / Presentation`
**Incorrect:** separate NPC flags, quest flags, faction flags, dialogue flags, level flags

This is the TDD's source-of-truth rule, applied at the level-design layer.

---

## 21. Vertical Slice Success Criteria

The district succeeds when a player can complete this sequence, unassisted by tutorial text:

```
Enter Quarter → receive a legitimate assessment → perform an extraction
→ watch the memory enter the Ledger → observe the NPC change
→ discover a quest mutation → run into a faction reaction to their own choices
→ reach the Master Vault Gate and register that something larger exists beneath it
```

If that whole chain reads clearly without a single system telling the player what just happened, the vertical slice has done its job.

---

*Companion doc to LEDGER_GDD.md, LEDGER_TDD.md, and LEDGER_Narrative_Bible.md.*
