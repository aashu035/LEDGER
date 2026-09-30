# LEDGER — Narrative Bible
### Canonical Source — Story, Lore, and the Story-State Matrix

**Companion to:** LEDGER_GDD.md (pillars, factions, consequence system) and LEDGER_TDD.md (the event-sourcing architecture this bible plugs directly into)

---

## 1. Imara — Arc

### 1.1 Who she is at the start

Imara believes the Ledger is a service, not a theft. Her professional distance is deliberate: *I'm not taking anything they didn't choose to sell.* She hasn't yet had to reckon with what "choice" means for someone with no other option. She's good at her job specifically because she doesn't let herself linger on what a "clean" extraction actually costs the person across the table.

### 1.2 The Locket

Every extracted memory in Arrears is logged — banked, and in principle, buyable back. Imara's locket holds the one memory that was never entered into any vault: her mother's voice, from before her mother sold off pieces of her own memory — including the memories of raising Imara — to cover an inherited debt.

As a child, Imara was next in line to lose that same memory; debts transfer, and a Ledger clerk came to formally assess her for it. Using a technique she was never supposed to have access to, she extracted the memory from her own mind and sealed it herself, manually, into an object rather than a vault — the one act of theft against the system she now enforces.

She doesn't open it because opening it risks reintegrating it into a mind that still, technically, works for the people who could have a legal claim to it. Protecting it forever is easier than testing whether it would survive being remembered.

### 1.3 Arc Beats

**Act 1 — The Trade**
1. A clean, tutorial extraction. Professional distance fully intact.
2. Merchant Dahl's case: her first real crack. What looked like consent reads, up close, like desperation.
3. She notices the buy-back economy's actual price structure — only Assessors' wealthy clients ever use it.

**Act 2 — The Ledger's Debt**
4. A case that mirrors her own childhood almost exactly — someone about to lose a memory to an inherited debt.
5. She intervenes off the books — her first break from Assessor protocol.
6. Internal Assessor investigation opens. She has to choose: protect her position, or start pulling the thread.
7. The Undertow make contact — an alternative to the official system, though not an uncomplicated one; they take their own cut.

**Act 3 — What Remains**
8. The origin of the Ledger is revealed — who built it, and why the founding idea curdled. She has to choose whether to reform, expose, or preserve what remains.
9. Personal climax: does she open the locket? Reclaim the memory publicly as proof against the Assessors, integrate it privately, or keep it sealed forever?
10. The ending is not authored as a branch — it's **computed from her accumulated event log** (faction standings, buy-backs performed, memories she chose not to take). Multiple endings emerge from the same architecture that runs the rest of the world.

### 1.4 Relationships to the Three Factions

- **The Assessors** — her employer. Starts as neutral bureaucracy in her eyes; by Act 2 she can no longer pretend not to see the complicity underneath the paperwork.
- **The Unburdened** — initially dismissed as stubborn, even self-destructive (their principles cost people who suffer for them). Her respect grows, but the story shouldn't make them purely righteous — their rigidity has a real cost too.
- **The Undertow** — starts as "criminals to report," becomes her most functionally useful allies precisely because they operate where the official system can't reach.

---

## 2. Factions

### 2.1 The Assessors
- **Founding history:** formed during the Scarcity, a historical collapse where a council proposed trading intangible surplus — comfort, skill, even joy — as an emergency stand-in for resources that had run out. It worked. Then it got formalized, and formalization became a permanent industry.
- **Philosophy:** memory is an asset like any other. Regulating the trade prevents the chaos and violence a black market would cause.
- **Internal structure:** the Old Guard (founders' descendants, increasingly performative about the founding mission), the Actuaries (younger, purely profit-driven), and a small reform faction quietly pushing for subsidized buy-back — Imara's most plausible internal allies.
- **What they fear losing:** legitimacy. If the public understands how rigged the buy-back economy is, the institution doesn't survive the reveal.
- **Relationship to the Ledger:** they built and control the master vaults; the event-log system itself likely began as their internal audit tool before it became something closer to the world's memory.
- **View of Imara:** prize her efficiency early, grow suspicious the moment she starts intervening.

### 2.2 The Unburdened
- **Founding history:** descendants of those who refused to sell during the Scarcity, choosing poverty over losing pieces of themselves. Survival became identity, identity became creed.
- **Philosophy:** a person *is* their memories. Selling any of them, regardless of price, is self-erasure.
- **Internal structure:** a generationally rigid elder council — capable of real harm to their own vulnerable members through refusal to compromise, even when compromise would materially help.
- **What they fear losing:** cultural continuity. Assimilation into the Ledger economy reads to them as spiritual death.
- **Relationship to the Ledger:** total refusal to interact with it — which creates its own dilemmas (a Stillwater child in medical need can't use Ledger currency because the community won't touch it).
- **View of Imara:** complicit, by default. Trust has to be earned scene by scene, not granted.

### 2.3 The Undertow
- **Founding history:** former Assessor employees and desperate debtors who broke off to steal rather than buy, redistributing (for a cut) to people the legitimate buy-back economy prices out.
- **Philosophy:** the official process is already theft with better paperwork. Operating outside the law is just honesty about what's already happening.
- **Internal structure:** decentralized — several independent "Fences" running their own micro-economies, occasionally in conflict with each other rather than one unified leadership.
- **What they fear losing:** the anonymity that lets their informal economy function at all.
- **Relationship to the Ledger:** parasitic but symbiotic — they need the vault system to exist, since it's the thing they steal from.
- **View of Imara:** target first, potential source later, ally only if she proves herself.

### 2.4 Faction Standing — Mechanical Note

Standing is not a hand-set variable. It's a `FactionStanding` projection (TDD §3.2) aggregated from tagged events — every extraction in `district: stillwater` shifts Unburdened standing down; every `bought_back` action shifts it up; every event routed through an Undertow contact shifts Undertow standing up and Assessor standing down if discovered. Narrative and architecture are the same system, not two tracks that have to be kept in sync by hand.

---

## 3. Memory System Lore

- **Why memories became currency:** born from real necessity during the Scarcity — trading comfort and skill-memories when material resources ran out. It worked well enough to survive the crisis. Someone realized afterward that it could be formalized permanently, and the founding idea curdled into an industry over generations.
- **Who controls the Ledger:** originally a survival-council record system, centralized and formalized by the first Assessors. A founding figure — working title **Aldric Vane** — and a hidden **Vault Zero**, holding memories from before the system was monetized, are held in reserve as a late-game revelation and a strong climax location.
- **Why "core" memories weigh more:** weight isn't just emotional intensity — a memory is "core" if removing it measurably changes behavior (mechanically: it flips a state in the NPC projection). Mundane memories are texture; significant sit in between.
- **What extraction feels like:** not a felt gap. The person experiences the downstream effects without knowing why — a merchant goes cold without remembering he ever had warmth to lose. Unsettling by design, without tipping the game into horror.
- **Why buy-back can't perfectly restore:** the content returns, but the psychological absence during the time it was gone doesn't fully reintegrate. This is the narrative justification for the TDD's `restored_but_changed` state — one clean answer serving both systems.

---

## 4. Story-State Matrix

The bridge between this document and the event-sourcing architecture. Every scripted consequence in the game should be expressible as a row in this table.

| Event | Immediate human consequence | Dialogue change | Quest mutation | Faction reaction | Later payoff |
|---|---|---|---|---|---|
| Extract Dahl's wife-grief (core) | Colder, more efficient merchant | → `cold_efficient` | "Grief errand" chain removed | Assessors approve; Unburdened distrust deepens | Buy-back later possible only via a wealthy-patron sidequest — reinforces the inequality theme |
| Refuse to extract from a Stillwater elder | Elder remains whole, guarded | no change | Unlocks a trust-gated Unburdened storyline | Unburdened standing rises | Access to a hidden Unburdened archive later |
| Route a theft through an Undertow contact instead of official extraction | Owner keeps public dignity, loses the memory regardless | ambiguous suspicion dialogue | Opens a Fence relationship track | Undertow rises; Assessors fall if discovered | A Fence later offers to steal back a memory for someone priced out of legitimate buy-back — mirrors Imara's own history |
| Buy back Rees's memory of his first kill | Regains impulse control, but now guilt-ridden (scar) | → `restored_but_changed` | Redemption quest resolves; opens a smaller closure quest | Neutral for others | Rees becomes a recurring ally who warns Imara about Assessor politics |

---

## 5. Next: Level Design Doc

The Assessor's Quarter should now be built directly *from* this bible rather than alongside it: district layout mapped to which beats occur here, which NPCs carry which story-state rows, and which extraction opportunities are load-bearing versus flavor. Ready when you are.
