# The price of being believed

## Independent check of the research

I rechecked the saved full texts and recomputed the television counts from the eight season files using a separate SQLite query. I grouped the endpoints in alphabetical order, summed weights within each season, joined each season to its predecessor and used an earlier-season existence check for returns after a gap. The source networks were compiled from fan-generated scripts. [Beveridge’s source description and licence](https://github.com/mathbeveridge/gameofthrones/blob/068e0af18cc6b71e064472e34da1aa5c27c9de8d/README.md) lists five ways to connect two characters, including mentions, shared stage directions and co-presence.

| Quantity | Independent result |
|---|---|
| Recurring pairs across seven season transitions | 1,095 of 3,559 current pair appearances, 30.8% |
| Weight those recurring pairs carried | 20,125 of 40,640, 49.5% |
| Returns following an absence in the previous season, seasons 3–8 | 376 of 2,135 current pair appearances absent in the previous season, 17.6% |
| When both people appear in the next season, previous weight 2–3 | 271 of 717 links recur, 37.8% |
| When both people appear in the next season, previous weight at least 10 | 526 of 716 recur, 73.5% |

Both directional comparisons hold separately across all seven transitions. There were two duplicate unordered pair records, one each in seasons 5 and 6. No aggregated pair had weight one. The repeated unit is a pair within a season. Prominence, survival and ensemble scenes can all bias recurrence. These counts say nothing about audience enjoyment, minutes watched or causality. Keep the noncommercial network material separate from game assets. The accompanying research table credits Andrew Beveridge and carries [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

### Could the stars alone explain the result?

For a separate exploratory check, I ranked characters by total weight attached to them across all eight seasons, removed every link touching the ten highest-ranked characters and repeated the comparison. The remaining recurring links accounted for 459 of 2,057 pair appearances (22.3%) and 5,238 of 15,562 interaction weight (33.7%). The weight share still exceeded the pair share in each transition. The same direction held at exclusions of one, three, five and twenty characters. This retrospective test weakens the simplest star-only explanation. It does not remove confounding by other prominent roles or by how scenes were annotated. In LEDGER this suggests trying a second meeting between two working characters while Imara listens. Compare it with introducing two strangers on that visit. Reproduce the exploratory calculation with `check_prominence.py`.

### What can the experiments support?

- [Melcer et al., FDG 2020](https://doi.org/10.1145/3402942.3403005), §§4.1–5.3 and tables 1–2. The randomized game and web-reading groups each had 14 students. The immediate engagement means were 30.1 and 23.4 (p = .029). Written reasoning scores were 23.1 and 16.4 (p = .004). The authors used different tests for these outcomes. One knowledge quiz yielded p = .23. A whole-format comparison cannot tell us which single design choice helped.
- [Grasse et al., 2022](https://doi.org/10.3389/frvir.2022.847120), §§4–5. Of 99 registered students, 77 completed the study. Two written answers each gave 154 responses. Counts of 11 praising story control, 12 criticizing insufficient control and 8 criticizing harsh or unclear feedback are supported. Codes can overlap. Avoid treating these as a cross-tab of voters or an explanation of the 22 noncompletions.
- [Kreminski et al., 2019](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/publications/EvaluatingViaRetellings.pdf), section on Prom Week. The corpus of 100 community stories and the two-student version comparison had different purposes. Both students found social reasoning more supportive of coherent retelling than random actions. This is a promising way to test what players understood. Its sample is far too small to predict how a market will respond.
- [Dickinson et al., 2017](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/refs/SocialSim_SocialJustice.pdf), Decentered Voices. A prototype models interruptions and the floor in meetings. No reported audience trial establishes that it changes prejudice. In particular, an example about rank cannot by itself stand in for a history of racism.
- [Abir et al., 2026](https://doi.org/10.1073/pnas.2529176123), Fig. 3 and Methods. The Methods report 445 and 5,376 analyzed participants. These sum to 5,821, while the abstract gives 5,831. Use the two study counts. In experiment 2, surprisingly satisfying answers more strongly predicted subsequent waiting when the questions were semantically similar. The authors report an interaction coefficient of .09, 95% posterior interval .03–.16. Prior engagement averaged a negative association with subsequent waiting. The engagement-by-similarity relationship varied by block. These are trial-level trivia decisions. They cannot establish that a cliffhanger increases game retention.

## Scene readings for the writers’ room

**Spoilers.** These are original readings from knowledge of the released works, with scene or quest locators for review. I did not replay the episodes or game builds in this session. The proposed LEDGER variations are design sketches, outside established canon. No claim about audience response or authorial intent follows from the readings.

### House of the Dragon · S1E7, Driftmark

Locate the interrogation after the children’s fight. The injured boy, the accusation of illegitimacy and the king’s demand for the source of that accusation all occupy the same room. Attention shifts away from a visible injury because a spoken claim threatens the succession. Alicent responds by moving the conflict into physical space. Track which adult can redirect the room and which person pays when they do.

**LEDGER variation.** A mechanic sets a hollow weight down. The inspector asks who let her touch a certified instrument. The clerk draws a fresh page. The player sees the physical evidence remain on the table while the official question changes. Let Imara either get the instrument into the record or give its finder time to leave. If the player does neither, the mechanic must still have a plan of her own.

### House of the Dragon · S1E8, The Lord of the Tides

Locate the petition over Driftmark’s succession, especially the king’s walk to the throne. A vulnerable body changes the available outcome simply by arriving. When the crown falls, Daemon’s assistance changes the meaning of a gesture that could have read as rivalry. The judgment depends on the presence of a visibly failing source of authority. The audience can already imagine the next hearing without him.

**LEDGER variation.** Establish one official who will countersign a dockworker’s calibration. Stage the labor of getting that person across the Exchange. Let the player spend precious time clearing a path or take a quicker route that leaves the witness behind. When the official is absent later, repeat the same procedure with unchanged evidence. Different access to a witness explains the different outcome.

### Game of Thrones · S1E2, The Kingsroad

Locate the hearing after the riverside confrontation and the sentence against the available direwolf. The dangerous animal is absent. A different animal can be delivered. Authority treats substitution as closure. A parent must perform the consequence. The viewer already knows enough to feel the injustice before anyone describes it.

**LEDGER variation.** Make the substitution explicit in the player’s hands. One brass weight is deficient. A clerk offers to make the books balance with a human memory. The player should be able to point to both assets and explain why a balance sheet equates them. Keep the transaction voluntary under pressure, with a viable refusal. Preserve the consequences of delay and avoid losing the player’s decision to an incidental click.

### The Witcher 3 · On Death’s Bed

Locate the White Orchard herbalist’s hut. Giving Lena a witcher potion carries a warning about the effects on an ordinary human. A later encounter with her soldier partner can supply an unsettling report after the treatment. The second account complicates how the first action should be judged. Hearing it requires another encounter.

**LEDGER variation.** Issue the correct receipt immediately. Later, let a regular customer place the same ordinary order. The merchant delivers it quickly and correctly, yet an established extra courtesy has vanished. A player who missed the first encounter can ask the customer what usually happened. This preserves the optional discovery without hiding the financial outcome.

### The Witcher 3 · The Whispering Hillock and Return to Crookback Bog

Use the common route in which the Crones have directed Geralt to the hillock. Freeing the spirit can spare the children while devastating Downwarren. Destroying it can spare the village while the children remain in the Crones’ hands. The regional fallout and Anna’s fate develop across connected quests. Encountering the spirit earlier complicates this mapping. Avoid publishing a two-row truth table for every possible quest order.

**LEDGER variation.** Different people own different parts of the consequence. The merchant knows his obligation. The mechanic can explain the instrument. The next customer recognizes the lost gesture. Test all six possible visit orders. If a witness is unavailable, another character can supply independent evidence only if they plausibly observed it. The unseen outcome stays unknown when nobody could have seen it.

## A scene-level acceptance test

After a playthrough, privately ask each player to describe who benefited, who signed and what the next customer would expect. Record the first object or action the player cites. If everyone remembers the sad line but nobody can explain the changed transaction, move the missing evidence closer to the player’s hand. In a separate test remove the line and see what the physical action carries. Retain the quiet version only if the causal account survives.
