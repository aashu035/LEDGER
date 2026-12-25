# The Seventh Pear

*How a city learns what you took*

A research and design study for LEDGER. Prepared for Aashu. All proposed story material is for review. Spoilers ahead.

[Illustrated edition](LEDGER-The-Seventh-Pear.pdf) · [Files and methods](README.md) · [Source index](Sources.csv)

- [Opening scene](#page-2)

- [Reading guide](#page-3)

- [Method](#page-4)

- [Project audit](#page-5)

- [Production evidence](#page-7)

- [Comparative readings](#page-10)

- [Player evidence](#page-17)

- [Player research](#page-20)

- [The writers’ room](#page-26)

- [Making it real](#page-40)

- [Khadabal](#page-46)

- [Studio plan](#page-50)

- [Sources](#page-52)

<a name="page-2"></a>

## 02 · For the walk home

**Opening scene**  ·  *A proposed scene at Dahl’s stall. Read it before the evidence. Decide whose life got better.*

<sub>Original writing for review. The pear, prices, customers and proposed case are outside approved canon.</sub>

*Image, page 2 of the illustrated edition. Two concept frames made for this study. Left, before the transaction. Right, a possible return.*

### Tuesday

A woman sets twelve marks on the counter. Dahl puts six pears in a bag. He works the bad spot out of a seventh with a thumbnail, turns the bruise toward his apron and slips it to her.

> **Woman**<br>
*You’ll go broke.*

> **Dahl**<br>
*I’ve been going broke since March. It’s a long way.*

She pockets it. The girl waiting behind her counts eleven marks, looks up at the board and puts them away. The queue has moved before Imara can get a good look at her face.

### Friday

Imara has taken the grief Dahl offered. The price has come down. The girl from Tuesday gets her six pears. For the first time in the queue, she has to work out how to carry them.

The woman offers twelve marks. Dahl takes eleven and slides one back. She waits. He waits too. There’s a pear with a bruise by his elbow.

> **Woman**<br>
*And one for the walk?*

> **Dahl**<br>
*It’s two for a single. You’re one short.*

He gives her a clean paper bag. He’s good at this now.

> **The first person the player sees on Friday should be the girl who can finally afford to eat.**

<a name="page-3"></a>

## 03 · The case for one street

**Reading guide**  ·  *LEDGER’s best chance at a memorable hour is a profession the player learns to do well enough to become frightened of doing it well.*

<sub>Scope • Design research and a production proposal. No changes to the repository, game assets, saves or canon.</sub>

### The decision

Fund the return to the stall before expanding the map. Give a player a professional reason to extract, a viable reason to delay and a reason to check on the result without a quest marker. Make the competing benefits observable in the same camera frame.

**The finding**<br>
Realism breaks when a witness knows too much, a chore outlives its meaning, or the interface announces a consequence that nobody performs. The written reviews give examples of all three tensions. They do not predict sales.

**The proposal**<br>
One district. One consenting tutorial. One disputed fine. One optional investigation. Two customers with incompatible interests. One absent request. A later return capable of changing the meaning of the original sale.

**The limit**<br>
A solo production cannot underwrite the same quantity of authored content as a large studio. It can be unusually exact about what one person knows, owes, notices and does next.

### How to use this book

**Production and proof** separates the actual project from the cinematic ambition. **Comparative readings** reconstruct decisions in five named works and several adjacent games. **Player evidence** tests those lessons against disagreement.

**The writers’ room** gives the proposed hour, a cast, dialogue and the mechanics of a risky job. **Making it real** gives dependencies, alternate paths, measurement and stopping rules. The final register links evidence. The accompanying research files preserve the calculations.

> **First production question for Aashu. Would you still want to visit this stall if the player earned nothing for coming back?**

<a name="page-4"></a>

## 04 · What counts as evidence

**Method**  ·  *A fan remembering a detail, an engineer describing a system and a player returning seven days later answer three different questions.*

<sub>Source codes in the footers refer to the linked register. Spoilers for all named series and games.</sub>

**Project finding**<br>
Read against LEDGER checkout 0062065, its design documents and data, the frozen district geometry, and the separate V3 sandbox. Measurements below come from asset bounds or source inspection unless a play observation is specifically identified.

**Production source**<br>
Two complete developer slide decks, archived conference descriptions and dated release records. A catalogue abstract documents the advertised subject. It gives us no right to fill in the unseen talk.

**Audience account**<br>
We deliberately selected 15 RDR2 and 9 GTA V written accounts for specific detail and disagreement. We keep their archive IDs so a reader can challenge the interpretation. This is a qualitative sample.

**Original analysis**<br>
We aggregated eight seasons of a published character network, checked the joins independently and repeated the comparison without the ten most connected characters. Graph weights are defined on page 10.

**Close reading**<br>
Named scenes and quests are locators for an interpretive argument. The team did not rewatch every episode or replay every route here. A reading of a scene cannot establish the writers’ intent or the audience’s response.

**Experiment**<br>
Where a study exists, the sample, comparison, outcome and the main limitation travel together. A short laboratory task carries less weight on retention than observed sessions.

**Proposal**<br>
All new names, prices, dialogue, timings, factions’ local procedures and political details remain design choices for Aashu. The concept images are generated illustrations. Builds and human data are identified separately.

> **A proposed experiment has no result yet. A missing source stays missing even if the claim sounds obvious.**

<a name="page-5"></a>

## 05 · Where the illusion breaks

**Project audit**  ·  *The source already contains the seed of the scene. The player can pass through its most important lines without hearing them.*

<sub>Project • godot/scenes/dahl.gd, godot/content/dialogue/npc.dahl_merchant.json, autoload service, V3.</sub>

*Image, page 5 of the illustrated edition. Godot V3 sandbox captures. The chamber is separate from the main district and persistent ledger.*

### A story stranded in the data

The main stall script displays dialogue_lines()[0] on entry and again after an NPC change. The personal dialogue file has four lines. His late wife, the grey shawl folded on their bed and the clerk’s promise about a clean extraction arrive after the first line. This script alone does not advance to them. Verify the entire presentation path before recording new dialogue.

E currently branches on the extracted tag. An active extraction leads straight to a buy-back call in this scene. The service checks for an open extraction and write access. A working prototype shortcut would undercut the intended wealthy-patron gate and skip the period in which the player can notice what Dahl has lost.

### What the sandbox proves

V3 has a consenting demonstration, a moving hand, a transaction and optional deduction. Its money is local. A correct sequence drives camera shots. Nothing in that reconstruction obliges a neighbour to change tomorrow’s behaviour. You can clear it without ever understanding Imara’s occupation.

> **Keep the hand, the evidence split and the actual consequences in the core. Retire the ordering exercise from the critical path.**

<a name="page-6"></a>

## 06 · The counter is a story problem

**Project audit**  ·  *A first-person drama cannot depend on a two-centimetre gesture if the camera sees only the furniture.*

<sub>Project • Read-only GLB measurements in Replication/district.py. Planar distances are lower bounds, not paths.</sub>

West route from south to north, South Gate → Memory Exchange → Ledger Row. See [measured bounds](Replication/dimensions.txt). Forecourt to chamber access requires separate traversal verification.

### Read the blocked view literally

The locked Rev 35 source contains 320 nodes and 287 mesh entries. The stall counter spans Y 1.45 to 2.95 m in the asset. The stall base reaches Y 1.30. The central pillar and the Dahl marker both sit on X -58. A player on the south approach can lose both the face and the hand. These are axis-aligned bounds. A collision walkthrough is still required.

The Hall forecourt reaches Y 4.00 while the chamber floor reaches 0.36. The proposed Rev 36 work addresses access. Block_5 surrounds the stall in the source but the existing import already excludes it. Keep that distinction in a defect report.

### The practical order

Use an isolated table rehearsal. Test looking from a short, typical and tall eye height with one step either side. Mark the wrist, pan, customer palm and sightline to the street. Do this before locking camera staging. The district remains frozen. No proposed dimension in this book grants permission to edit it.

<a name="page-7"></a>

## 07 · What the GTA clock measures

**Production evidence**  ·  *A release gap is a public calendar. A production schedule would require staffing, scope, milestones and changes that the calendar does not contain.*

<sub>P1–P4 • Historical timeline. Official video, Newswire and investor pages are verification leads here.</sub>

**17 September 2013**<br>
Grand Theft Auto V launches on PS3 and Xbox 360. Archived release tables also record a new console edition in November 2014 and another in March 2022. Different platforms create work even when the title stays familiar.

**26 October 2018**<br>
Red Dead Redemption 2 launches on PS4 and Xbox One. The PC release follows on 5 November 2019. This matters because the public calendar contains another enormous project. It cannot tell us how staffing overlapped.

**4 February 2022**<br>
Rockstar’s Community Update publicly acknowledges development of the next entry. This is a dated lead for a primary-source check. The announcement does not date the start of design, preproduction or full staffing.

**4 December 2023**<br>
The first GTA VI trailer premieres in the US. Using that historical date, 3,730 days separate the launch of GTA V and the reveal trailer. That is the roughly ten-year interval many discussions collapse into a single development estimate.

**Subsequent targets**<br>
The trailer’s original 2025 window and later dated announcements about 2026 require a versioned timeline. Compare Take-Two’s May and November 2025 statements with any subsequent official record. Latest launch status is unverified here.

### What we can responsibly conclude

The interval ends at a public reveal. Team effort could overlap, accelerate or pause. Prototype work and a large production team can begin in different years. There is no defensible public breakdown here of years spent on rain, writing, a renderer or a delay. Do not attach an invented budget or a rumoured internal milestone to the answer.

<a name="page-8"></a>

## 08 · How one change creates months of risk

**Production evidence**  ·  *Consider a director’s request that sounds small. Let Imara reach across the counter while the customer is still speaking.*

<sub>P5–P6, G1–G6 • Cross-studio analogy and a dependency analysis for LEDGER.</sub>

### A documented comparison

In his Uncharted postmortem, Richard Lemarchand distinguishes one year of preproduction and two in full production. A change to manual aiming pulled in camera transition, target tracking and the mismatch between a camera sightline and a weapon sightline. A teaser was captured below target performance and played at speed. Those examples belong to Naughty Dog. They illustrate why footage is weak evidence of shipping readiness.

### The same production question in Arrears

**Reach**<br>
Can the shoulder reach the pan from either edge of the interaction area? Does moving a counter invalidate wrist contact, cloth clearance, picking and the camera near plane together?

**Performance**<br>
Where does the speaker look when the player interrupts? Which syllable or breath can be dropped? Is the hand still offering the fruit after the offer has expired?

**Simulation**<br>
Can the queue advance? Can an arriving witness know what happened before arrival? What cancels if the player backs away just as the record is confirmed?

**Release**<br>
Can the crucial sign be translated, the cue captioned and the light reduced on a 4 GB GPU? Can the player reload mid-consequence without creating another gift?

> **A large game multiplies these questions across vehicles, weather, encounters, time of day, hardware and languages. That is a dependency model. It does not reveal Rockstar’s schedule.**

<a name="page-9"></a>

## 09 · What a solo studio should borrow

**Production evidence**  ·  *Reproduce the investigation behind the detail. Build an object once, then prove that it survives the other departments.*

<sub>G1–G6, G9–G10 • Conference abstracts, plus P6 for the production workflow.</sub>

**GTA V audio**<br>
MacGregor’s GDC description highlights synthesis and real-time signal processing building on prior work. Start with source, distance, obstruction and perspective. Move the same patrol from behind glass to open air. The player should hear the approach before a line of dialogue explains it.

**RDR2 horses**<br>
Kleanthous frames the horse as a trusted companion. The useful target for our stall is learned expectation. Dahl must be predictable enough for one missing action to hurt. A high-fidelity idle loop alone supplies no expectation.

**The Witcher 3**<br>
The cinematic-dialogue session describes a system, editor and pipeline for nonlinear delivery. The visibility talk covers occlusion and streaming. A line needs entry conditions and interruption recovery. The setting needs predictable visibility from unscripted approaches.

**Baldur’s Gate 3**<br>
Latino describes tooling and team changes as cinematic scope met reality. Lidstone addresses how performance directors and actors choose physical behaviour. Record a cheap rehearsal of a hand withdrawing before commissioning final performance.

**Phantom Liberty**<br>
Grzegory’s session concerns dependencies. On a one-person game they live in a single calendar. Retiming the bell invalidates an animation contact, a caption, a guard warning and perhaps a test fixture.

### A gate for every expensive feature

Name the human behaviour the feature should change. Provide the cheapest observable version. Remove the feature in a comparison and see whether someone misses the information. A beautiful feature can remain for pleasure, but give it a separate budget and let it compete honestly for time.

<a name="page-10"></a>

## 10 · The people who come back

**Comparative readings**  ·  *Across eight seasons of Game of Thrones, new combinations are plentiful. A disproportionate share of the recorded activity still belongs to relationships we have seen before.*

<sub>N1–N3 • Derived from Andrew Beveridge’s television networks. Chart and figures CC BY-NC-SA 4.0.</sub>

| Seasons | Recurring share of pairs | Their share of weight |
|:--|--:|--:|
| 1-2 | 32.3% | 43.8% |
| 2-3 | 31.3% | 46.4% |
| 3-4 | 26.1% | 49.8% |
| 4-5 | 39.6% | 55.9% |
| 5-6 | 24.6% | 42.2% |
| 6-7 | 29.4% | 48.2% |
| 7-8 | 35.3% | 61.6% |
| pooled | 30.8% | 49.5% |

### What we counted

Each unordered pair counts once in a season. A recurring pair appears in the immediately preceding season too. Links come from fan scripts. They include consecutive speakers, mentions, co-mentions, joint stage directions and co-presence. Even two people who never meet can be linked. Weights are neither minutes nor affection.

Across seasons 2–8, **1,095 of 3,559** pair appearances recur. They carry **20,125 of 40,640** weight units. Pooling gives 30.8% and 49.5%. Of 2,135 pairs in seasons 3–8 missing from the last season, 376 had appeared earlier. A relationship can go quiet and come back.

### Could the stars explain everything?

We removed all links touching the ten highest-weight characters across the series. The shares fall to 22.3% and 33.7%. The difference keeps its direction in all seven transitions. Cast availability and scene coding still matter. An independent SQL calculation reproduced the initial totals.

**Try this.** Spend the second performance budget on the two customers recognizing one another. Compare with two fresh faces in identical blocking. The percentages above have no authority as a casting quota.

<a name="page-11"></a>

## 11 · Who can be made to pay?

**Comparative readings**  ·  *Game of Thrones earns a great deal of its cruelty before the sword comes out. Watch the administrative work that decides whose loss will count.*

<sub>Close readings • Game of Thrones S1E2, S1E9 and S3E9. Episode locators for verification. Spoilers.</sub>

### The Kingsroad  /  season 1, episode 2

The hearing after the riverside fight has a practical problem. The wolf accused of injury is gone. Another wolf can be produced. The room turns what is available into what is liable. The parent who might have protected the household is made to administer the sentence. The unfairness is legible to a viewer with almost no knowledge of dynastic history.

**For Imara.** Put a defective assessment and a perfectly saleable memory within arm’s reach. A clerk can account for them in the same units. Only Imara has the hand that can make the substitution real. A player who objects should be able to leave both where they are.

### Baelor  /  season 1, episode 9

A public concession is negotiated in anticipation of mercy. Once made, it cannot be withdrawn from the crowd. The young king’s unexpected order uses an audience the negotiators have already assembled. The reversal works because we understand the deal that was supposed to hold.

**For the hearing.** Let the player learn how a private objection becomes public testimony before an official demands a name. Give them evidence of the ordinary rule once. Springing an unknown rule after commitment would make the designer the cheat.

### The Rains of Castamere  /  season 3, episode 9

Hospitality is established by behaviour. Doors, music and an unexpected piece of armour turn familiar wedding activity into a warning. The scene gets darker as the witness understands more than she can stop.

> **Build the ritual in daylight. Reuse one of its sounds at the wrong time. Give the player a chance to act on that suspicion.**

<a name="page-12"></a>

## 12 · The room changes its question

**Comparative readings**  ·  *House of the Dragon offers two very different ways to make a political confrontation playable. Watch who controls the subject and who can physically reach the room.*

<sub>Close readings • House of the Dragon S1E7 Driftmark and S1E8 The Lord of the Tides.</sub>

### Driftmark  /  the injury everyone can see

After the children’s fight, Aemond’s injury is undeniable. The king’s attention shifts to the source of the allegation about the boys’ parentage. An eye has been lost. A succession can still be lost. The adults compete over which fact the institution will treat as urgent. Alicent crosses the space when speech fails her.

A weak adaptation gives the player three opinions on justice. A stronger one lets the inspector turn to a fresh page while the crooked standard sits in plain view. He asks who let the mechanic touch a certified instrument. The clerk physically moves the evidence aside to make room for a witness form.

**Player action**<br>
Slide the weight back onto the open record before the clerk closes it. A written objection now exists. You can still decline to expose its finder.

**If you hesitate**<br>
The mechanic can walk. The device may enter custody without a public account of what it did. The player can ask for a receipt. Silence has a visible destination.

### The Lord of the Tides  /  the cost of arriving

Viserys crossing the hall changes the available verdicts. Every step has political weight because his authority might not reach the throne. When the crown falls, Daemon’s help can carry tenderness, allegiance and calculation in a single movement.

**A later variation.** Give a retired certifier time to cross a crowded Exchange. The player can hold a lane or race ahead to preserve the instrument. Repeat the hearing with identical evidence and an absent certifier. If the verdict changes, the player should know whose chair is empty.

> **Record the subject of the hearing before and after each interruption. If nothing changes, the interruption is probably decoration.**

<a name="page-13"></a>

## 13 · The second witness

**Comparative readings**  ·  *The Witcher 3 often lets the first decision finish before another person supplies the fact that makes it difficult to live with.*

<sub>Close readings • On Death’s Bed, The Whispering Hillock, Family Matters and Return to Crookback Bog. G3–G5.</sub>

### White Orchard  /  On Death’s Bed

Lena is gravely hurt. A witcher potion comes with a warning about an ordinary human body. A later meeting with her soldier partner can supply a report on what surviving meant. The player can leave the first scene with a clear professional action and still have an incomplete moral account.

**Borrow the separation.** A successful extraction should issue exactly the receipt it promises. A regular later asks for the fruit Dahl used to add. She has a question about her walk home. She has no special insight into a magical procedure. That limitation makes her testimony useful.

### Velen  /  an order-sensitive region

On the common route after the Crones direct Geralt to the hillock, releasing the spirit can save the children and devastate Downwarren. Killing it can preserve the village while leaving the children in the Crones’ power. Anna’s fate unfolds across related quests. An earlier encounter with the spirit complicates this account.

The Baron’s family story also forces the player to compare a man’s account of loss with the experience of the people who left him. A convincing confession can still be selective. Harm remains consequential even when its author is frightened, useful or funny.

**Route pressure**<br>
Many games would bring the settlement, merchant and mechanic to the player in a fixed explanatory order. Try all six orders of three meetings. Decide what each witness can know before they speak.

**The cheap failure**<br>
Give all three a line about the same hidden transaction. Now every person is a quest log with a face. Preserve some uncertainty if the player elects to leave.

> **Let a professional success stand. Allow someone outside the profession to contest what success means.**

<a name="page-14"></a>

## 14 · A plan worth interrupting

**Comparative readings**  ·  *Grand Theft Auto V makes competence, incompetence and everyday hypocrisy occupy the same space. The joke can be a procedure the player has already used.*

<sub>Close readings • GTA V, The Jewel Store Job, Friend Request and character switches. R2 for player accounts.</sub>

### The Jewel Store Job  /  what preparation buys

The quieter and louder approaches change the equipment and preparations. The crew’s price and skill can matter during the escape. A weaker hire can create a recovery problem when their share of the take ends up on the road. A plan becomes interesting when the player can recognize exactly which assumption broke.

**For the stall.** Asking Nessa to hold the queue saves time. It also makes her conspicuous. Working alone preserves her distance from the incident and gives Imara less warning. Both plans need a sensible recovery after a patrol turns the corner. Do not convert a surprising witness into a mandatory reload.

### Friend Request  /  the errand as satire

An ordinary office visit, irritation with computers and the theatre of a product launch lead into an appalling public consequence. The gap between the mundane work and the use of that work gives the sequence its particular discomfort.

**For the Exchange.** The player has practised stamping the space where a debtor confirms consent. At a much later hearing, a clerk rotates the same stamp to print an inherited liability. The joke belongs to the office that bought a reversible stamp. The pain belongs to a family that has to read both sides.

### Character switches  /  other people have mornings

Arriving in the middle of someone else’s activity suggests a life outside the player’s view. Take the entry point. Keep Imara as viewpoint. Meet the inspector rescuing his lunch from the rain, or Nessa quietly counting out someone’s wages twice.

> **If a funny entrance recurs every time the player crosses a trigger, it advertises the trigger. Spend the line once. Let the ordinary job continue.**

<a name="page-15"></a>

## 15 · A debt has an address

**Comparative readings**  ·  *Red Dead Redemption 2 gives ordinary care and institutional violence room in the same day. Its most useful question for Imara is who has to go back to the house.*

<sub>Close readings • RDR2, Horseshoe Overlook, Money Lending and Other Sins, A Fork in the Road. G2 and R1.</sub>

### A useful man doing an ugly job

Arthur can return food to camp, attend to a horse and collect a debt from Thomas Downes. The debt work gives an institutional reason to cross a threshold a person might otherwise leave alone. A later diagnosis recasts a physical encounter. The game can attach personal history to an action performed as routine employment.

**A dangerous shortcut for LEDGER.** Punishing every extraction with personal illness would settle the moral question for the player. Keep the bodily knowledge. Imara knows exactly how long a hand must stay still. Later she recognizes that trained stillness in a childhood memory. She can know what the other adult was doing before she admits why.

### Camp as a measure of time

A familiar route between food, horses and a bed exposes the player to conversations they did not initiate. Changing membership and a shift in atmosphere acquire meaning because we have a remembered ordinary version. Walking slowly can make that visible. It can also imprison a player who already knows the route.

**Use the queue**<br>
A person arrives needing change, a merchant is short one coin and a third person is late. The player can leave. A line begun out of range gets an ending only if someone was there to hear it.

**Use the return**<br>
The service gets quicker after extraction. Give the player that convenience. It makes the lost courtesy harder to dismiss as a writer’s punishment.

### The boundary

If the only way to notice the change is to repeat a long compulsory walk, improve the staging. A player running through should still see the posted price. Someone who waits can discover who survived the change and who is now one mark short.

<a name="page-16"></a>

## 16 · Four solutions to repetition

**Comparative readings**  ·  *A return can be a rest, a deduction, a performance or a new working relationship. Each has a different production cost.*

<sub>H1, G7–G10 • Hades paper, archived GDC descriptions and close readings of the released games.</sub>

**Hades**<br>
Junius, Kreminski and Mateas read the House as a backstage space inside the fiction. The run ends. The return permits people to interpret what happened. Put a safe place after a case where Imara can stop, attend to her hand or listen. Do not require a second case to receive the first case’s ending.

**Outer Wilds**<br>
The player can leave a discovery with new knowledge of where to look. Beachum’s talk description identifies curiosity and player direction. Once a player understands which side of a beam was loaded, a fresh inspection should take seconds. A knowledgeable player deserves a shortcut.

**Disco Elysium**<br>
Internal voices can disagree about the same mundane fact. Keenan’s session addresses the labour behind dialogue. Give Imara one learned professional phrase she later struggles to finish. Resist writing a full chorus for every prop until one voice survives interruption and repeat visits.

**Baldur’s Gate 3**<br>
A reactive conversation asks where each body is, who might be absent and how the line is performed. Latino and Lidstone describe production and performance work. Rehearse one refusal with the mechanic present, gone and halfway out. Move the eyes before writing a new paragraph.

### What these games can afford to lose

A comparison becomes useful when it leads to a cut. Leave out a second district, voiced internal debate, personalized walk cycles for every passerby and online matchmaking in the first research build. Keep the question each expensive feature served.

> **After an interruption, can the player tell what someone was doing before Imara walked in, what she changed and what they are likely to do after she leaves?**

<a name="page-17"></a>

## 17 · When the world remembers too much

**Player evidence**  ·  *A selection of 15 archived Red Dead Redemption 2 reviews. Each number is the original record ID. The accounts below paraphrase what the writers reported experiencing.*

<sub>R1 • Written accounts. Perceptions can be sincere even when the underlying mechanic works differently.</sub>

**Recognized**<br>
#78521 remembered being thanked in town after helping someone earlier. #77745 valued strangers and shops recalling actions. #77016 objected to a stranger seemingly identifying a masked player. A witness needs a credible way to know a name.

**Tracks**<br>
#79656 admired marks in snow and mud despite a 5/10 verdict. #79965 appreciated the physics but found a footprint in mud unrewarding. A wet circle on the pan can locate a missing weight. The worn groove should also be perceptible by touch.

**Care**<br>
#79077 chose horse care and coffee. #79678 valued care as realism. #79214 remembered brushing while the gang rode away. #78131 gave 10/10 while disliking repeated brushing and gun maintenance. #79846 wanted optional care. Leave Imara’s private hand ritual available between jobs.

**Listening**<br>
#77295 spent time hearing camp stories and songs. #79331 resented compulsory talk during long rides. Give the customer a complete thought under the awning. Let a player walk past without holding the next transaction hostage.

**Hands**<br>
#77470 liked greeting or antagonizing. #76734 meant to greet and fired a weapon. Keep social contact on a different input from extraction. Lose focus, turn, release and retry in testing.

**Intent to quit**<br>
#79992 appreciated books in shops, decay and memory of past rescues. The same writer doubted they would finish. A player can sincerely praise detail and still dread the work of continuing.

> **The requirements contradict each other only if every detail must be compulsory. Design a useful main action and somewhere safe to linger over it.**

<a name="page-18"></a>

## 18 · Who is the joke about?

**Player evidence**  ·  *Nine archived GTA V accounts from 2015. Some concern Online. Line numbers start at one in the pinned Steam review archive.*

<sub>R2 • One writer, line 315, appears twice. No claim about present-day service behaviour.</sub>

**Weather**<br>
315 noticed rain taking time to wet the road and lightning changing the whole scene. A seller can see the rain and move the paper before the first drops hit the counter. A soaked corner that persists after the rain stops tells time.

**Calls**<br>
774 valued pedestrians calling people close to them. A woman waiting in line might practise how to break bad news, then switch to a cheerful voice when the call goes through. In Arrears a passing messenger could fulfil the same role.

**Signs**<br>
315 and 12800 recalled satire outside missions, including commercials, radio and bench advertising. Put the Exchange’s promise of an immediate hearing where everyone queues. Put the six-week booking rule where only the person at the front can read it.

**Doubt**<br>
322 felt stereotypes and slurs had displaced characterization. 2417 questioned the intent behind misogyny despite recommending the game. 12323 liked dark humour and heists while objecting to racism. A declared satirical intent does little to settle where a scene actually lands.

**With friends**<br>
690 suggested tennis and skydiving at sunset. 852 objected to daily tasks hard to meet without partners. 2113 liked being able to play golf protected from disruption despite a negative verdict. A social game needs a way to finish one thing together.

### A useful disagreement

The reader can believe satire works on an advertising bench and fails in an encounter with a person. A bench cannot have a family, a second motive or a future. When someone bears the cost of a joke, write the next morning for them before writing the punchline.

> **Ask separately what made the player laugh, who had the power to refuse and who was made ridiculous. The three answers may surprise the writer.**

<a name="page-19"></a>

## 19 · What a stream would have to show

**Player evidence**  ·  *No named live reaction passed verification here. Two archives supply leads. This is how to turn an attractive anecdote into something another person can check.*

<sub>R1–R3 • Source limitations, candidate search and a prospective observation plan.</sub>

### What was sampled

The RDR2 file contains 3,722 record IDs. The archive marks 2,962 English. After normalizing repeated text, 2,924 remain. The archive was built to study controversial reviews. The GTA V file contains 13,349 rows and 11,158 distinct normalized texts. Its collector applied language and content filters. The games, audiences and years differ.

We searched for possible details, then deliberately chose disagreements. Only seven distinct RDR2 texts contained the literal word footprint or footprints. Thirty-one GTA texts contained satire or satirical. Synonyms, language and the search process limit both figures. Neither is a popularity estimate.

### Why no streamer gets a quote

A scan for YouTube, Twitch or livestream fragments found 26 and 115 rows respectively, repeats included. No matching text carried an obvious clock or start parameter in that scan. Playback was unavailable. The Witcher 3 was outside these archives. A link to a creator’s review cannot establish a spontaneous reaction.

**Sample before looking**<br>
Select two first-play series per game from different channels, then a fixed run of episodes per series. Log every qualifying opportunity, including ignored cues, failed actions and scenes where chat supplied the answer.

**Verify twice**<br>
Watch the preceding minute and following 30 seconds. Record the public URL, date, in and out times, visible action, utterance and next action separately. Have a second viewer locate it without seeing the interpretation.

**Try to refute it**<br>
Find another reaction to the same event. Did the person laugh at a physics error? Had they played before? Could an edit have hidden a prompt? Code uncertainty. A clip supports a specific observation only.

<a name="page-20"></a>

## 20 · A choice someone can explain

**Player research**  ·  *The studies below have much smaller ambitions than a commercial game. Their strength here is the precision of the questions they suggest.*

<sub>S1–S4 • Full papers checked. The qualitative and experimental studies of Academical answer different questions.</sub>

### A real intervention, with limits

Melcer and colleagues randomly assigned 28 students to a game or web reading about research ethics. Immediate engagement scores averaged 30.1 versus 23.4, p = .029. Written reasoning averaged 23.1 versus 16.4, p = .004. One knowledge comparison gave p = .23. Each arm had 14 people. The experiment changed a whole format, including presentation and activity. It cannot tell us whether a second witness alone made the difference.

### What players objected to

In Grasse and colleagues’ study, 77 of 99 students finished. The authors coded 154 written answers. Eleven praised control of the story, twelve objected to insufficient control and eight objected to harsh or unclear feedback. Codes can overlap. The 22 noncompleters did not leave a reliable explanation in those counts.

### A way to hear the missing cause

Kreminski and colleagues used 100 community stories to develop a way of studying retellings. In a separate Prom Week comparison, just two students played coherent and randomized versions. Both found the social reasoning easier to retell. The sample warrants borrowing a method without assuming an effect.

**In the Quarter**<br>
Ask a player to tell a friend what happened while the observer stays silent. Record whether the player mentions the coin, the missing gesture, the owner of the memory and the person who authorized the action.

**Protect disagreement**<br>
Two players can agree on the facts and defend opposite choices. Score causal accuracy separately from preference. If everyone explains the loss by fraud when the memory changed the behaviour, improve the evidence.

> **A test can succeed even when a player hates Imara. A player who cannot say why she was there has found a design problem.**

<a name="page-21"></a>

## 21 · Curiosity after the answer

**Player research**  ·  *A mystery story can settle a debt and still leave a player eager to find the customer. That is a stronger design challenge than withholding the verdict.*

<sub>S5–S8 • Trivia, educational tasks and immediate free play. No estimate of longer-term retention.</sub>

### What travels from one question to another?

Abir and colleagues report 445 and 5,376 participants in the two experiments’ methods. Those numbers sum to 5,821. The abstract gives 5,831. We use the individual counts. In the second experiment, unexpectedly satisfying answers predicted more subsequent waiting when the next question was semantically similar. The interaction estimate was .09, 95% posterior interval .03 to .16. Average prior engagement could also predict less waiting. Similarity, task and order matter.

**A direct test.** After identical closure, let one group discover an application concerning the same obligation. Give another an equally accessible application about someone else. Match distance, reward and visible length. Count voluntary inspection, mistaken causal claims and whether anyone felt the first case was incomplete.

### The right amount of help

Metcalfe and colleagues let people ask for individual letters or a whole answer. Among 22 retained participants in experiment two, curious trials averaged 3.27 hints against 2.02 otherwise. Curiosity was measured. The useful question is how much assistance a person wants once interested. The letter task has no place in the fiction.

### Feedback a player can use

Kao and colleagues’ abstract describes a preregistered game study with 1,699 participants. Success-dependent feedback improved several ratings. Amplification reduced them in that implementation. Curiosity predicted immediate voluntary play in their model. The coauthor’s abstract was available here.

> **On a wrong attempt, the pan moves the wrong way. That movement is the hint. A full demonstration remains available to a player who prefers to move on.**

<a name="page-22"></a>

## 22 · Would you come back tomorrow?

**Player research**  ·  *Separate enjoyment during play, the next decision to play, the time until that decision and the freedom to stop. Those are four different outcomes.*

<sub>S9–S13 • Observational findings. The two PowerWash analyses draw on overlapping material.</sub>

### What actual sessions can tell us

A Ballou and colleagues preprint reports a preregistered 30-day study with 555 US players and a separate exploratory analysis of 101,602 PowerWash Simulator sessions from 8,969 players. In the second sample, higher-than-usual autonomy and competence ratings were associated with a slightly shorter interval to the next session. The coefficient for log hours was −.044 per scale point, 95% CI −.082 to −.005. The session-length estimate was inconclusive.

People who never come back cannot provide the same next-session gap. A study of intervals between observed sessions is a poor excuse to pressure someone into opening a game.

### Other measures answer other questions

**Early pleasure**<br>
Vuorre and colleagues collected 162,325 mood reports from 8,695 PowerWash players across 67,328 sessions. During play the average was .034 higher on a zero-to-one scale. Much of the change occurred early. No randomized comparison sets a universal 15-minute deadline.

**Life outside play**<br>
Six weeks of records and surveys involving 38,935 players across seven games found small average estimates for time played and well-being. A separate study of 703 adult Nintendo players linked perceived value with well-being. Reverse causation is plausible.

### A useful definition for LEDGER

Count a voluntary second case after a clear ending. Keep same-sitting exploration separate from starting another day. Keep players who quit in the denominator and missing observation visible. Ask whether stopping felt easy and what was worth returning for.

> **If longer play comes from hunting a lost exit or fearing a missed reward, that extra time belongs in the defect report.**

<a name="page-23"></a>

## 23 · Friends who can disagree

**Player research**  ·  *A good second player brings a fact, a suspicion and a reason to speak. A friend who reads the answer aloud has been given a poor job.*

<sub>S14–S17 • Drawing and assembly experiments, a shooter preprint and a diary study. Proposed shared-screen exercise.</sub>

### Evidence for common ground

Hawkins and colleagues recruited 69 pairs. One drew and another identified a target among four objects. From pretest to posttest, accuracy improved 14.5 percentage points for repeatedly drawn objects and 7.1 points for controls. One comparison with passive observers failed to replicate under changed rules. This is evidence about communication in a task.

In a collaborative construction workshop paper, one partner saw a target and the other controlled blocks. Instructions shortened as accuracy improved over 12 trials. The methods say 48 pairs and also give an inconsistent individual count of 98. There was no solo comparison.

### An experiment with one controller

**Imara**<br>
Feels the beam move, can hold or release it, sees the shallow line on the brass and decides whether to put evidence into custody. She cannot watch the far end of the road at the same time.

**Partner**<br>
Keeps a separate view of the queue or a paper view of prior readings. Can signal whose hands were free and whether the patrol stopped. The partner never gets a label identifying the culprit.

**Switch**<br>
Swap information duties on the second inspection. Listen for a private shorthand forming around the collar. A player saying “your side again” may convey more shared understanding than a score.

### Protect the solo game

A 21-day diary study of 178 people found no universal optimum balance of solitude and company. A 412-player shooter preprint also illustrates how selected modes differ. Neither identifies a cooperation effect here. Let one player consult both views. When a friend leaves, preserve the last reading and give a fresh safe opportunity to look outside.

> **Compare a pair with itself across attempts. Analyse pairs as pairs. Two people talking through one decision produce one shared route.**

<a name="page-24"></a>

## 24 · A closer look at one chore

**Player research**  ·  *We went back to the full RDR2 archive to see whether selecting a handful of examples had hidden the range of reactions to brushing a horse.*

<sub>R1 • Supplement to the 24 selected accounts. One exploratory reading, overlapping IDs. Replication/rituals.py.</sub>

### A small census inside a narrow search

We took all 33 distinct normalized texts containing brush or brushing as a whole word. We read around the first hit. The unit is a passage. Two pairs differed as whole texts yet shared identical local wording. Removing repeated windows at 50, 75 or 100 characters on each side produced 31 windows in each check. Three concern teeth or a painting metaphor. That leaves 28 horse-related windows.

**16   /   burden**<br>
The passage treats a repeated task or its context as needless work, forced delay or interference with another activity. #79214 supplies a specific competing priority. The gang is riding away. #78131 gives the game a ten despite the complaint.

**4   /   interest**<br>
A writer values the routine, bonding, engagement or realism. #79077 explicitly locates the pleasure in taking time for care when the player wants to.

**6   /   mixed or context**<br>
Descriptions, ambiguities or conflicting readings. #79537 admires the craft and raises a pacing concern. #79180 uses horse care as a comparison in an argument about accidental violence.

**1   /   access**<br>
#79364 wants the brush available earlier. This complaint points in a different direction from removing the activity.

**1   /   redesign**<br>
#80018 wants more skill in the interaction. The request is especially useful beside the objection to LEDGER’s word-order puzzle.

### What this changes

One analyst assigned a single local code after seeing the data. The codebook and IDs ship with the study. Another reader could move borderline cases. The keyword systematically misses many happy and unhappy players. **Prototype a short expert action and a longer elective examination.** Test both before counting this as a victory for either.

<a name="page-25"></a>

## 25 · Where a scene ends

**Player research**  ·  *Games let the player walk away in the middle of a sentence. A scene has to survive that freedom before a writer can depend on its final line.*

<sub>S18 • Baldassano et al., Neuron, 2017. Behavioural rehearsal proposed here. No neural claims about LEDGER.</sub>

### What the brain study actually did

Baldassano and colleagues used a statistical model to identify changes between relatively stable activity patterns. In the primary dataset, 17 people watched the first 50 minutes of a Sherlock episode and recalled it. Patterns operated at different timescales. Hippocampal activity at an event’s end was associated with later reinstatement of event patterns. The same relationship did not hold at its start.

These were scans during narrative perception and recall. A predictive association gives no formula for a camera cut, a sound frequency or an ideal number of seconds. It certainly does not demonstrate that delaying a player at a till improves memory.

### What we can test cheaply instead

**Version one**<br>
The price drops. The camera remains free. A customer takes the new price and leaves. The hearing starts immediately behind Imara as the stall is still clearing.

**Version two**<br>
Keep the same total activity and waiting time. Place the hearing invitation earlier. Let the final exchange of money finish with the counter briefly clear. The player can move throughout.

**Observation**<br>
Ask the player where they thought the job ended. Have an observer mark the first look away, the final piece of information visible and the first event mentioned in a free retelling. Keep condition labels hidden from the retelling scorer.

### A reason to drop the idea

If a short gap makes players wait for a trigger, remove it. Test an object instead. One coin left between two people can mark a completed payment while an unanswered social question is still open. That object can stay in view without taking control.

> **The player may walk away at any moment. Make the last thing they could have seen worth remembering.**

<a name="page-26"></a>

## 26 · The job Imara is good at

**The writers’ room**  ·  *A story proposal for the existing City of Arrears. Everything introduced here, including the mechanic, the fraud and the prices, awaits creative approval.*

<sub>Project • Narrative Bible §§1–4 and level design §§8–9. Original scene work is separate from canon.</sub>

### What stays true

During the Scarcity, trading memories helped people survive. A temporary measure became an industry. Imara is a licensed Assessor who believes a carefully handled sale can be a service. If that belief is absurd at the start, there is no story about losing it.

Her mother sold memories of raising her to cover inherited debt. As a child facing assessment, Imara manually sealed her mother’s voice outside the system. Her own security rests on an exception she refuses other people. The locket stays shut throughout this district. Never use it as an evidence scanner.

### The first hour’s opposing arguments

**Dahl**<br>
He would like to open his front door again. The shawl on the bed is more difficult to face than the price of bread. Removing the crooked charge would still leave him with a genuine reason to want help.

**Nessa**<br>
A proposed independent scale mechanic. She wants the city contract and enough leverage to stop taking casual work from inspectors. A documented fraud helps her. A quiet refund leaves the same person hiring her tomorrow.

**Imara**<br>
She can stop one injustice, do exactly what Dahl requests and come home with something she wishes she had never touched. The player must be able to defend all three decisions separately.

### Who gets to be right?

The clerk who believes a regulated sale is safer than a street theft has a point. The Unburdened can correctly name the cost while having no means to settle a particular bill. The Undertow can solve an immediate problem while creating another creditor.

> **Keep one choice alive after every obvious villain has left the room. If exposing the inspector solves Dahl, the case is too simple.**

<a name="page-27"></a>

## 27 · An hour on Ledger Row

**The writers’ room**  ·  *Target durations for a first rehearsal. A returning player may move much faster. Nothing here has been timed with players.*

<sub>Proposal • Beat A remains in Assessor Hall. B belongs at the Row. C belongs at the Exchange.</sub>

**00–05   /   trust**<br>
Inside the Assessment Chamber, an unnamed adult explicitly consents. Observe, identify, extract and receive payment. The seller leaves able to finish an ordinary errand. Give the player a clean reason to value the trade.

**05–10   /   appetite**<br>
Reach Ledger Row on the west side. Witness Tuesday’s sale. If the player heads to the Exchange first, preserve the geography. Save the particular wealthy-client comparison for the relevant case. Never teleport Dahl into the Hall.

**10–16   /   nuisance**<br>
Dahl is ready to sign. The inspector finds a short measure in the sealed inspection lot. A clerk starts taking down the stall number. Let the player keep talking, intervene openly or inspect the device once it moves under the awning.

**16–28   /   risk**<br>
Optional entry to the sealed inspection bay. Test the instrument against its own earlier loading. A patrol can interrupt. The player can return to public procedure at any time. Exiting the bay carries what the player learned.

**28–35   /   hearing**<br>
The issue shifts from the weight to the witness. File a limited objection, offer a willing witness or withdraw. Each leaves a different record. The inspector can still be employed tomorrow.

**35–41   /   a sale**<br>
Return to Dahl. The fine and the choice to sell are separate. Give him room to finish. The player can decline, delay or explicitly confirm after hearing what is being bought.

**41–50   /   price**<br>
At the Exchange the wealthy patron gets a memory back. On a later market shift, Friday’s sale answers who benefits. A player who stops has a complete case. The next question is available when they want it.

> **One fast route must bypass the investigation. One slow route must reach a satisfying ending without taking a human memory from Dahl.**

<a name="page-28"></a>

## 28 · Three ways to walk in

**The writers’ room**  ·  *Write the first ten minutes as a set of actions the player can disturb. Keep exposition short enough to survive someone looking at the furniture.*

<sub>Original blocking and dialogue. Chamber customer has no new named memory. Proposed alternate delivery only.</sub>

### In the chamber

The seller has laid a coat over the back of the chair. They have kept one arm in a sleeve. The clerk tries to take the coat away.

> **Seller**<br>
*Leave it. I’m catching the half past.*

> **Imara**<br>
*You can ask me to stop. Even with my hand on you.*

> **Seller**<br>
*I heard you the first time. Yes. Go on.*

If the player backs away, the seller finishes putting on the coat. When the player returns, ask again. The payment is issued once, after the committed transaction. The seller glances toward the clock and decides there is time to button the coat properly.

### At the stall

**You come early**<br>
The woman has a coin tucked into each finger joint. The last two stick together. Dahl waits until she separates them herself. The extra fruit comes after the official bag has left the pan.

**You come late**<br>
The girl is testing the weight of eleven marks in her hand. The woman gives the bruised side a glance before pocketing the pear. You have a chance to ask what she bought. Missing the moment costs atmosphere, never consent information.

**You hurry him**<br>
Dahl puts a hand over the paper before Imara can take it. He would like someone to fetch a grey shawl folded on the bed at his house. He has been sleeping elsewhere. Let him make that request before the final decision.

> **Dahl**<br>
*Could you do the house first?*

> **Imara**<br>
*I’m only here for what you signed.*

> **Dahl**<br>
*I know. I was trying my luck with what you hadn’t.*

### Exit

A clerk lifts the inspection bag. The beam strikes its stop twice. The girl looks at the scale before anybody in uniform does. It is the first time Imara has seen her look up.

<a name="page-29"></a>

## 29 · What the money means

**The writers’ room**  ·  *These numbers are rehearsal tokens. A financial model should expose a difficult choice before a screenwriter is asked to make it sound difficult.*

<sub>Proposed local case arithmetic. No claim that marks, wages, fees or these prices are present in the current game.</sub>

### Four separate accounts

**Retail**<br>
A six-pear bag costs twelve before extraction and eleven after. Loose fruit costs two each throughout. The extra pear was a gift outside the officially weighed bag. The change from twelve to eleven buys half a loose pear. Friday’s customer leaves one mark short.

**Debt**<br>
Dahl owes the Exchange 30 marks tomorrow. He has 18 in the drawer. Twelve of those are wages due to his porter today. Paying the porter leaves six. His debt shortfall is 24 without a fine.

**Disputed charge**<br>
A false short-measure fine adds eight to the 30. The shortfall becomes 32. Impounding the fine for review only suspends those eight. An objection never quietly pays another bill.

**Offer**<br>
The licensed sale pays 36. With six left after wages, Dahl can clear the debt and an upheld fine and retain four. With the fine struck, he retains twelve. Avoid showing the money twice if the clerk applies it directly to debt.

### A credible reason to wait

Without extraction Dahl can request an extension. Six goes toward the principal, his porter is paid, the remaining 24 plus any outstanding fine goes into a payment plan. A proposed cost is losing the better pitch for the next market. Keep a physical notice at his old counter leading to the temporary one. For the first rehearsal, use a change of sign and queue position.

### Why he still asks

> **Dahl**<br>
*How much less if you leave me Thursdays?*

> **Imara**<br>
*What happened on Thursdays?*

> **Dahl**<br>
*Nothing. We shut early.*

> **He has asked a technical question Imara cannot honestly answer. Let the player put the form down.**

<a name="page-30"></a>

## 30 · Forty grams

**The writers’ room**  ·  *A proposed physical investigation. The city has accused a man of selling short weight. All afternoon the inspector has been carrying the shortage in his pocket.*

<sub>Concept art • Illustrative props. The dimensions and balance logic below govern the rehearsal.</sub>

*Image, page 30 of the illustrated edition. Schematic over concept art. Right hanger carries the extra load. The first reading alone cannot identify the fault.*

### What really happened

An equal-arm balance has empty pans tared to zero. A sealed 600 g inspection bag sits on the left. On the right, a certified 600 g standard brings the pointer to centre. During the official check an inspector seats a 40 g collar on the right hanger, above the pan. The right side falls. The fruit never moved.

An honest bag against a loaded side looks 40 g short. The same beam angle could also come from a 560 g bag against an honest standard. A single freeze-frame proves neither fraud nor innocence. **The player needs a discriminating test.**

### The important affordance

Move the standard to the left and the sealed bag to the right. The collar stays on the right hanger. A light bag would follow the bag. A loaded hanger keeps pulling the same side down. A bent pivot could do that too. Empty both pans and lift the collar. Watch whether zero returns.

> **There is no password. The solution is something the player can demonstrate to another person using a coat hanger, two cups and a small coin.**

<a name="page-31"></a>

## 31 · Get in, leave or get caught

**The writers’ room**  ·  *The inspection bay is a proposed service enclosure at the stall. The street is safe. The officer can see through its half-open shutter. The player can learn the rhythm before crossing.*

<sub>Original stealth and access proposal. Tune timings from observation. No countdown on a personal decision.</sub>

### The public route

Ask for a supervised retest while the standard is still on display. The clerk agrees to move the bag but refuses to dismantle a certified instrument. A persistent rightward bias earns an objection. It cannot identify a culprit. This route can suspend the fine without trespass or Nessa.

### The unauthorized route

**Observe**<br>
From the awning, watch the patrol stop at the posting board. An umbrella crosses the glass, keys strike the rail, a silhouette passes the shutter. For the rehearsal, allow twelve seconds out of sight and four of visible approach. Repeat the cycle before asking the player to act.

**Enter**<br>
Step into the inspection bay when the tray returns. Keep the door in peripheral view. The view through the shutter is reciprocal. Crouching behind opaque shelving breaks sight but costs access to the beam. No luminous guard cone.

**Risk**<br>
An alert officer calls out before reaching the counter. Exit with a partial reading, freeze and answer, or finish the measurement under observation. A visible officer establishes presence. Only line of sight to the hand establishes interference.

**Caught**<br>
The clerk takes custody of the instrument. Imara receives a docket naming whoever was actually seen. A later supervised demonstration can still be requested. The illicit access route closes for this shift. The game continues at the hearing.

### Nessa’s terms

She can keep the officer comparing serial numbers for one extra pass. He will remember speaking to her. Explain that price before accepting. If she declines, a careful solo player still has a route. A slower patrol or turn-based observation mode must preserve the same evidence standard.

> **Leave the street available. Do not start the patrol clock during a caption, a pause, a control remap or a conversation about consent.**

<a name="page-32"></a>

## 32 · A memory you can handle

**The writers’ room**  ·  *Imara sees memories in objects and places. Here, the object remembers force applied to it. It has no eyes, no opinion and no knowledge of the inspector’s intent.*

<sub>Proposed interpretation of object memory. All symbols below are local to the rehearsal.</sub>

### First contact

Rest the scarred hand against the beam housing. The memory-gold trace shows its last settled position before inspection. The physical pointer remains visible against a second, etched witness line. Ease the beam until the two coincide. At the old rest point the bearing stops rattling. A toggle can hold contact. Moving away releases it.

### Second contact

Imara can compare that old rest with the official reading. A faint second impulse arrives on the right after the standard has settled. Looking underneath shows the bag seal intact. On the hanger, a dry strip cuts through the collected rain. The collar could be legitimate hardware. The player can now make a prediction and test it.

**Blank test**<br>
Lift both loose loads. A level empty beam would weaken the fixed-load hypothesis. A persistent right bias suggests the hanger or pivot. A stabilizing detent prevents a swinging pan being mistaken for a settled result.

**Known check**<br>
Swap in two matched service weights. Keep supports and hang points fixed. If the bare beam and matched loads return to zero only with the collar off, the instrument can be demonstrated as loaded. Record the seal numbers.

**Who did it?**<br>
A trace of force establishes a sequence. A human witness, a direct sighting or a signed custody record supplies a different fact. A signature establishes access. It cannot prove intent. Leave the identity unresolved where evidence is weak.

### The expert route

An experienced player can go straight to the empty test when allowed. Imara still needs a valid record if she wants the fine reversed. Skip the lecture. Preserve the proof.

> **Use sound, movement and captioned position together. A player with no audio or fine motor timing must be able to discover the same difference.**

<a name="page-33"></a>

## 33 · What would prove you wrong?

**The writers’ room**  ·  *A good investigation resists both random success and the writer’s preferred answer. The production test should be able to make the player’s favourite theory false.*

<sub>Counterfactual cases for research. These variations are fixtures, not three simultaneous versions of Dahl’s history.</sub>

### Use a signed measurement

Let d be the right load minus the left load in grams, with equal arms. Positive means right down. Record only settled readings. In these fixtures the large weight is 600 g. A hidden load is attached to the right hanger, so it stays put when the loose loads trade places.

**Test A   /   collar**<br>
Bag 600. Fixed right load 40. First d = +40. Swap d = +40. Empty d = +40. Remove collar with pans empty and d = 0. With matched weights back on, d = 0. The fixed bias disappeared.

**Test B   /   short bag**<br>
Bag 560. Fixed load zero. First d = +40. Swap d = −40. Empty d = 0. Someone may have supplied too little fruit. The measurement alone cannot say who. A competent player should abandon the collar theory.

**Test C   /   zero error**<br>
Bag 600. Instrument carries a persistent offset equivalent to +40. First, swapped and empty all read +40. Removing a loose cosmetic sleeve does nothing. Secure a calibrated substitute and retest. Do not file an accusation of deliberate loading.

### A limit on deduction

An uncalibrated reference can mimic a bad bag. Give the public bench a traceable second reference and let the player test the first. A wet bag could change mass. Keep the inspection bag sealed and dry, show the seal at both readings and use the same arms. A real balance needs tolerance and calibration. These are deliberately idealized fixtures.

> **Ask what should happen before the swap. A lucky player can stumble on the collar. Someone who understands the test can solve a different case with no collar at all.**

<a name="page-34"></a>

## 34 · The price of being believed

**The writers’ room**  ·  *A proposed scene about racism in a licensing office. Nessa is a Black mechanic with a city ticket, outstanding invoices and an excellent reason to want the inspector’s contract.*

<sub>Original characters for review. S4 and G11 inform the questions. Neither validates the portrayal.</sub>

### Before the hearing

Nessa and a white mechanic have the same grade of licence and the same current seal. The clerk waves his calibration through. He stops hers, asks who trained her and requests a white guarantor. Keep both tickets visible. Let the two mechanics hear each other. No difference in wealth or technical qualification explains this rule.

> **Clerk**<br>
*I can take his word for it.*

> **Nessa**<br>
*He’s been taking mine since April. Ask him what the little screw does.*

The other mechanic turns the instrument over. For once he has the sense to say nothing.

> **Clerk**<br>
*We need a white man to countersign.*

> **Nessa**<br>
*You can pay one if you like. I’ve already done the work.*

She takes her invoice out of the clerk’s reach. She would like the contract herself. She also charged Dahl twice for a callout because she knew he could not wait until morning. Let him be right about that when he confronts her.

### What the scene needs to cost

If Imara signs as an official, the instrument may be accepted while the office credits Imara with the work. Tell Nessa first. She can refuse to hand it over. If Imara insists on entering the original calibration under Nessa’s name, the bill stalls and a queue gathers. Nessa may decide which risk she prefers.

### A writing check

Give Nessa a scene with no racist official in it. Ask independent Black readers familiar with the setting’s inspirations about her trade, humour, ambition and the specific discriminatory act. Pay for that work. This draft has had no such review. Avoid importing a real history as unexplained scenery.

> **When the clerk is gone, what does Nessa want from tomorrow? If the answer is just justice, she still needs writing.**

<a name="page-35"></a>

## 35 · Immediate hearings

**The writers’ room**  ·  *A playable scene with three exits. Nessa has agreed to appear in this version. If she has declined, the player cannot volunteer her name.*

<sub>Original dialogue. The office’s practices are speculative. The discriminatory procedure needs historical and reader review.</sub>

The clerk puts a card on the sill. IMMEDIATE HEARINGS. He lifts it to let a draught through. Someone has written BOOK SIX WEEKS AHEAD on the back.

> **Imara**<br>
*How much to appeal?*

> **Clerk**<br>
*First one’s free.*

> **Imara**<br>
*This is his first.*

> **Clerk**<br>
*His mother used it.*

Dahl laughs once. It was news to him that his mother had ever won anything.

Nessa lays the collar on the open book. Rain runs into the gutter between the pages. The inspector turns the wet page over before the ring has finished rolling.

> **Inspector**<br>
*Who let her touch a certified instrument?*

> **Nessa**<br>
*There it goes.*

> **Imara**<br>
*What?*

> **Nessa**<br>
*The fucking subject.*

### What the player can do while he is talking

**Keep the book open**<br>
Place the matched weights beside the collar. The recorded objection concerns the device. A retest is scheduled. The inspector’s identity remains unproved. Nessa can leave without a new public statement.

**Ask for testimony**<br>
If she agrees, slide the ledger toward her. Give her the last word on what she actually saw. The filed account can support a later challenge. The office now knows which contractor challenged it.

**Take the receipt**<br>
Let the clerk close the book. Keep a chain-of-custody slip for what was surrendered. Any independent observation survives. Silence alone creates no new evidence and authorizes no sale.

### If the room is empty

Nessa leaves to collect a different invoice. Nobody reads her lines in her place. A ring of damp on the paper and a missing name are the entire scene. A person who left should be gone.

<a name="page-36"></a>

## 36 · The thing he came to buy

**The writers’ room**  ·  *After the shouting, return to a quiet counter. Only Dahl can explain why he might take the deal even if the player has won the hearing.*

<sub>Original dialogue treatment. Keep the existing personal lines and exact grey-shawl location in the authored path.</sub>

### If the fine is suspended

> **Imara**<br>
*That’s eight you can keep.*

> **Dahl**<br>
*And the other thing?*

> **Imara**<br>
*You’ve got time to think about it now.*

> **Dahl**<br>
*I’ve been thinking about it for eleven months. You’ve been here twenty minutes.*

He takes the clean shirt he keeps under the counter and folds it along the same creases. He has been washing it in the sink at the back of the stall.

### If the player asks about the shawl

> **Dahl**<br>
*Grey. Folded on the bed. You’ll think it’s the blanket.*

> **Imara**<br>
*Would you like me to bring it here?*

> **Dahl**<br>
*Could you wear it down the stairs? The banister catches.*

The detail gives Imara a job she can picture. Do not put the shawl in a locker for convenience. If the house is outside the playable slice, the request remains outstanding. Do not pretend the retrieval is playable.

### Before contact

> **Imara**<br>
*They told you the grief would come out clean?*

> **Dahl**<br>
*They’ve got a picture of a splinter.*

> **Imara**<br>
*I can tell you what I’ll take. I can’t tell you what else you’ll stop doing.*

Let him think. He must still consent. A declined or withdrawn offer ends contact. Explicit confirmation after the full terms starts the irreversible operation. A pending ledger write permits no second operation.

### After contact

Dahl refolds the shirt, notices the unused space under the counter and puts the empty bags there. The first evidence of his new efficiency is twelve inches of shelf.

> **Let the player feel useful. No mournful sting, no moral caption, no warning that a side quest has disappeared.**

<a name="page-37"></a>

## 37 · Three Fridays

**The writers’ room**  ·  *Stage the same transaction at the same distance. Keep the woman’s wait identical. Change only what Dahl can now offer her.*

<sub>Original variations on personal, cold_efficient and restored_but_changed. Restored pricing is a proposal.</sub>

*Image, page 37 of the illustrated edition. Illustrations of the same stall. The controlled comparison below needs a matched camera and matching props.*

**No sale**<br>
The price is twelve. The girl counts eleven again. This time the woman notices and asks whether she can have two bags of three. She can share what she buys. Dahl still knows what the shawl is. A debt extension has a cost. Refusal is allowed to be complicated.

**Extracted**<br>
The price is eleven. The girl buys her own bag. The woman gets a mark back. Dahl looks for a single pear he can sell at two. The bruised one goes into the cooking tray. He would quite reasonably describe this as reducing waste.

**Later buy-back**<br>
Only after the wealthy-patron route. Keep the efficient price in this proposal. Dahl remembers the courtesy. The woman has learned to bring thirteen. Before he can give her the extra pear she pays for it. He has no use for the two coins in his open hand.

> **Dahl**<br>
*I used to give you that.*

> **Woman**<br>
*You used to.*

He puts the two coins through the slot in the counter. He has remembered his half of a habit. She has spent weeks learning hers.

### No convenient reset

A linked buy-back restores the memory. The original errand stays gone. The customer’s changed expectation is a proposed consequence of intervening history. If she never experienced a colder sale, let her wait for the old courtesy instead. Do not give an absent witness a false memory.

> **The most expensive thing to animate here is a hand that was ready to give something away and has to find another job.**

<a name="page-38"></a>

## 38 · The long argument

**The writers’ room**  ·  *The district is the opening of a larger story. Its last revelation should change the meaning of the first five minutes, even for a player who walked past the scale.*

<sub>Narrative Bible §§1–4 and Quarter beats C–G. Staging proposals. Faction encounters need author review.</sub>

### Act I   /   The Trade

Behind smoked glass a wealthy client reclines in a chair. The clerk asks whether to keep the appointment open until after lunch. The client buys a significant memory back with less discussion than a change of address. The next window displays the cost of reclaiming Dahl’s grief only if it was actually extracted. Otherwise show a comparable public tariff with no fabricated owner.

### Before Act II   /   two offers

A Stillwater elder refuses the premise that a memory has a price. The player can talk, refuse to take it, return or proceed where the story permits. A refusal earns a guarded opening with the Unburdened. Give the elder an ordinary reason to end the conversation first.

Behind the Exchange, the Undertow can offer a route around a price. Their cut makes tomorrow harder. An unofficial theft still deprives an owner. Avoid a disguised second storefront with better prices. The first contact can be brief. The later relationship requires choices.

### Act II   /   The Ledger’s Debt

Suspicion emerges from an accumulation of irregularities. A clerk who used to wave Imara through now walks her to the door. Another assessment repeats the chamber’s chair, paperwork and brass fittings. The debt is inherited. This is the procedure Imara survived by breaking the rules as a child. Her off-book intervention begins the next act.

### Act III   /   What Remains

The late question concerns the conversion of an emergency service into a permanent institution. Preserve the possibility of reform, exposure or preservation. Determine who can stand beside Imara from past events. Keep the sealed locket and future revelations beyond the first district.

> **The institution can remember what the citizen no longer knows. That is the central asymmetry to keep through every act.**

<a name="page-39"></a>

## 39 · A fight, a wager and a diversion

**The writers’ room**  ·  *Three smaller proposals use the same skill of reading what an object or person used to do. Only the scale belongs in the first experiment.*

<sub>Level design § combat example. The other activities are original proposals. All remain unimplemented.</sub>

### The sentry   /   pressure without a health sponge

The security construct protects a restricted route. Telegraph a sweep by the shifting chain, then a short recovery as it braces. Stay outside reach, slip behind the service partition or take the opportunity to extract its directive. The arm comes down under its own weight. Its route opens. A security anomaly remains. The Vault itself is still inaccessible.

If extraction breaks mid-reach the arm continues its announced travel. Offer a retreat instead of a second invisible hit. Test players who wait, approach from behind or deliberately draw it away from the door. Do not invent a boss, ammunition or a second progression system.

### Last Touch   /   a tabletop bluff

Use three marked brass cups, one chipped and one smooth counter. A dealer hides one counter under each of two cups and leaves one empty. The challenger can inspect the last contact memory of one cup. The dealer can openly exchange two cups once, then secretly exchange the contents of one adjacent pair behind a screen or pass.

The dealer must truthfully name one untouched position from the hidden move. The challenger can bank one point by locating either counter, risk two on the chipped one or pass for zero. A wrong call gives the stake to the dealer. Reveal all and rotate roles. First to five wins. For rehearsal use drawn marks and a folded card. No repeatable currency reward.

### A quiet diversion   /   safe company

Nessa offers to teach a friend to hear whether a pan is empty. In the next round the friend runs the table. Let either player stop with no loss to the main case. If the dealer’s clue gives the game away, revise the information before animating a tavern.

> **A bet needs a decision after the stake is known. A fight needs a decision after the danger becomes visible.**

<a name="page-40"></a>

## 40 · What Blackwater already taught us

**Making it real**  ·  *The supplied playtest notes describe an earlier project. Use its failures as challenges to this one. They are observations about Blackwater, with no independent rerun implied.*

<sub>Attachments • Blackwater World, opening playtest summary and follow-up. Blackwater Divide material research.</sub>

**The runaway**<br>
The earlier chronicle reported that Owen corralled Copper after a crate broke. The tester witnessed neither. At Ledger Row, show who takes the instrument if Imara is there. If she is elsewhere, let a witness tell only the part they saw.

**The wager**<br>
A five-dollar Faro wager deducted the correct amount. A subsequent insufficient-funds path worked. There was little to play between the two. For Last Touch ask players to explain how an observation changed their bet before implementing an economy.

**The shop**<br>
Save and continue restored important state but returned the player outside. Distinguish a successful financial restore from a failed spatial restore. At the Exchange check side of door, line of sight, held prop, witness availability and last committed event.

**The camera**<br>
Foreground objects blocked visibility. Proximity selection was awkward. Stream latency may have contributed. Log input arrival, target acquisition and frame presentation separately. First-person staging must tolerate someone approaching the stall diagonally.

**The rumour**<br>
A repeat interaction originally left trust unchanged. Elsewhere repeated information exposed the risk of stale dialogue. Require a new source or a new fact before confidence changes. Replaying the same witness is no corroboration.

**The weather**<br>
Rain and warm interiors carried mood. Preserve the contrast. Use the direction of wetness to show the history of the inspection device. A perfect mirror on every surface erases that clue.

### What to carry across

The most valuable transferable test is the gap between a correct transaction and an experience somebody can describe. Ask a tester where the money went. Then ask them to show you the last person who touched the object.

<a name="page-41"></a>

## 41 · Direct the hand before the face

**Making it real**  ·  *Imara will spend most of a first-person scene outside the image. Her hand is the lead performer. It must be able to hesitate, work, cancel and settle.*

<sub>Proposed visual development. Generated look study below. This is neither a game capture nor an approved character sheet.</sub>

*Image, page 41 of the illustrated edition. Study of directional light and material contrast. Keep the locket sealed and reserve gold light for memory.*

### Silhouette and restraint

Use the supplied reference for a dark hair mass, a few displaced strands and watchful eyes. Its classroom, occupation, glamour pose and modern wardrobe carry no authority over Imara. Restore the tired forward posture, asymmetrical heavy wool and unravelling fabric. One bare hand is scarred. Give the fingers a slight loss of opacity only where a memory is present.

### A practical animation pass

Author a supported idle with visible forearm weight. Blend shoulder and wrist toward an interaction anchor, then solve the final reach with two-bone inverse kinematics and a stable elbow target. Lock contact in the moving prop’s local space. Make initial contact, commitment and release separate animation events.

If the player cancels early, let the hand slide off the rim. If the player turns after commitment, finish the financial event independently of the wrist. Layer breathing under the reach and reduce it at contact. Keep the thumb clear of the pointer. Check the pose at the near clip plane and at wide fields of view.

> **Test a silent, unlit recording. Can a viewer tell the difference between waiting for permission and recovering from contact?**

<a name="page-42"></a>

## 42 · A wet street with readable evidence

**Making it real**  ·  *Light and sound have jobs here. The player needs to read a scale, hear a person approaching and understand whether another person could have seen the hand.*

<sub>Attachment • Material Design Research. G1, G4, G5 and P6. Hardware figures below are proposed targets.</sub>

### Physically based materials

Store base colour in sRGB. Treat roughness, metallic and ambient occlusion as linear data. Keep bare brass metallic. Separate painted enamel, tarnish and exposed edge wear. Let water darken porous wood and tighten the specular highlight selectively. A dry band underneath the collar should persist briefly after removal. Give that band a geometric or tactile alternative on low settings.

Use grazing light across the etched pointer. Lock or bound exposure around the counter. Moving from the awning into daylight must leave the pointer readable. Decrease haze and reflection complexity before reducing the silhouette of the collar. Keep warm brass distinct from the emission reserved for memory.

### Sound is evidence

Use separate contact events for loaded pan, empty pan and rail strike. Damp a ring immediately when a finger touches metal. Place street footsteps in world space and attenuate the upper frequencies behind the shutter. Crossfade at the opening. Give simultaneous events a priority order so the patrol cue survives the crowd.

A directional caption can report approaching keys and an empty pan settling low on the right. Caption only what the sound supports. A listener should still have to decide who touched the standard.

### A budget to measure

On the intended 4 GB RTX 2050, begin at 1600 by 900 with a 33.3 ms frame target. Capture CPU and GPU times, worst traversals, 95th and 99th percentiles, peak VRAM and texture residency. Repeat cold and warm. These are targets, with no measured result on that device.

> **A high frame rate in an empty chamber tells us little about turning toward a rainy street during a crowded hearing.**

<a name="page-43"></a>

## 43 · One fact, one history

**Making it real**  ·  *The core already projects the merchant from an immutable event history. The proposed case adds new kinds of facts. Keep those additions explicit and reviewable.*

<sub>Project • LEDGER_TDD, godot/ledger_core/npc_projection.gd and godot/content/npc_rules.json.</sub>

**Existing baseline**<br>
npc.dahl_merchant begins personal with grief_errand available. The only ratified memory in his current data is grief.wife_death, tier core. Check the dialogue state and quest set after a full replay and incremental application.

**Existing extraction**<br>
One committed extracted event adds the active tag, applies the rule’s −0.4 mood delta, selects cold_efficient and removes the errand. No alert. Do not expose the mood adjustment as a moral score.

**Linked return**<br>
A bought_back event points to the open extraction via related_event_id. The original stays in the log. Remove the active tag, add the restored tag and render restored_but_changed. Keep the errand absent. Enforce the intended patron gate before accepting a request.

**New proposal**<br>
A measurement, docket, consent to testify and customer observation need distinct factual records if they persist. Model them explicitly in a reviewed case schema. Do not overload a human extraction tag to mean that the clerk saw a ring.

**Presentation**<br>
Select the price, greeting, route and gesture from the projected facts. A temporary animation cursor is disposable. A saved boolean like dahl_is_cold would duplicate an authoritative fact and could drift on load.

### The commit boundary

Use a stable request identity across a retry. Reject a second commit against stale state. A failed write produces no paid receipt and no released memory. If a request committed before interruption, rebuild from the durable log before deciding whether to retry. Never replay the side effect simply because an animation was interrupted.

> **Buy-back is a second event. In this proposed slice, disable another extraction of the restored memory. Verify that restriction at the service boundary as well as in the visible interaction.**

<a name="page-44"></a>

## 44 · The limits of a witness

**Making it real**  ·  *Define what a person could learn. Then write the line. Even impeccable voice acting cannot make a stranger’s impossible knowledge sound believable.*

<sub>Proposed observation rules. G3, S4 and R1. The table is a specification for rehearsal.</sub>

**The customer**<br>
Observed a gift on Tuesday. Can comment on the absence after experiencing Friday. Cannot name an extracted memory unless told. If she missed Friday, remove her claim about learning to bring thirteen.

**The officer**<br>
Saw a coat in the bay through a shutter. Can report an entry. Needs a face, licence or reliable identification before using a name. Needs a clear view of the act to allege tampering. A bell supplies neither.

**Nessa**<br>
Can explain the balance and the falsifiable test. May know the inspector had access from a signed docket. Can testify to an act only if she directly saw it. Her decision to speak is separate from what she knows.

**The clerk**<br>
Can read the filed charge and the status of the appeal. Has no access to a private whispered deal. A missing signature might change the procedure without changing the physical measurement.

**Dahl**<br>
Knows the posted price and his own request while personal. In the cold state he does not experience a named hole. Someone else can notice what he no longer does. A return of the memory does not restore lost time.

### Interruption contract

For every exchange write the prerequisite, body orientation, minimum informative action, safe interruption point and permitted resumption. On re-entry, choose a new line from the current state. A repeated greeting can be short. Never resume a request that an intervening extraction has made impossible.

### A specific test

Play the hearing after leaving Nessa outside. Then repeat with her present but facing away from the scales. Then let her see the same act through an open shutter. Compare the propositions she asserts in each version. The written charges should differ for an intelligible reason.

<a name="page-45"></a>

## 45 · Small details with consequences

**Making it real**  ·  *The point of this list is to decide what deserves a day of work. Each detail carries information that can be lost on an interrupted visit.*

<sub>Original acceptance examples. Test every cue at low settings, with captions and with motion reduced.</sub>

**01   /   the thumb**<br>
Dahl turns the pear’s bruise toward himself before the offer. After extraction he rotates the bruise toward the cooking tray. The fruit, hand and light are unchanged.

**02   /   the tray**<br>
A wet ring stays where the standard used to stand. Its centre records position. Its dryness says nothing reliable about guilt. Give the same clue as a worn edge by touch.

**03   /   the bell**<br>
The official check has a second quiet contact after the pan settles. If the player is looking away the sound can bring them back. An officer outside can hear it without identifying a hand.

**04   /   the paper**<br>
The clerk slides a dry sheet over the wet one. The new heading concerns access to equipment. A player can insist on keeping the original subject in the record.

**05   /   the queue**<br>
When the patrol stops, the front customer stops edging forward. Everyone farther back takes one extra step. The person behind collides with a bag, then apologizes to the bag’s owner.

**06   /   the door**<br>
A wealthy visitor holds the private door open with a polished shoe while finishing a conversation. On the public side an exhausted worker must let it shut to keep their place in line.

**07   /   the change**<br>
A coin sticks to a damp palm. When Dahl gives it back, the woman has to unstick it before she can count it. It buys less than she expected.

**08   /   the shirt**<br>
On a later shift, unused space beneath the counter is neatly filled. If the player saw the folded shirt, they understand what was removed. Others see a very orderly merchant.

> **First cut if performance is poor, the rear of the queue. Last cut, the thumb. The latter carries the entire history of a gift.**

<a name="page-46"></a>

## 46 · Break the story on purpose

**Khadabal**  ·  *Every claim needs a route that could make it false. A passing script is evidence about the conditions it exercised. A case nobody ran is still a question.*

<sub>Test plan • See the Khadabal workbook. No proposed route is represented as a passed game test.</sub>

### The first 54 observations

Cross three projected states with three approach distances, three interruption moments and two entry modes. Rehearse the sale in each. Near, ordinary and edge distances refer to valid contacts inside the interaction volume. Enter from the street or reload a disposable save. Interrupt before the offer, during hand contact or after receipt. Re-enter and compare the result with an uninterrupted visit.

**What counts**<br>
No repeated payment, impossible line, invented witness, lost committed event or unauthorized return. Compare the on-screen gesture with the projection and the ledger. Mark impossible combinations with a reason. A blocked test is no success.

**What is missing**<br>
A full crossing of these four factors omits order, payment errors, frame rate, disability settings, companion departure, substitutions and combinations of failures. Add one path for each real defect. Keep the original failure alongside its retest.

### A genuine environmental blocker

The current single-writer lock in godot/autoload/ledger_service.gd requires Windows file semantics. The lock path returns read-only on non-Windows platforms. A Linux run can check a refusal and projection logic. A successful save claim needs a real Windows run using disposable files. Keep a fake platform fixture in the unit-test column.

### A failure worth finding

Start extraction, alt-tab before release, return to a changed target and tap the same key twice. Then reload. Can a new NPC inherit the pending choice? Can a second press buy the first memory back? Does financial state agree with the dialogue? One error here matters more than dozens of stable camera angles.

> **Capture the build revision, starting log, exact input path, first wrong frame and final log. A test total without those records is a weak argument.**

<a name="page-47"></a>

## 47 · Paths the writer did not choose

**Khadabal**  ·  *The hearing, the human choice and the buy-back are separate decisions. Test the edges where a player wants to change only one of them.*

<sub>Adversarial route examples. Each carries a distinct observable failure.</sub>

**Speedrunner**<br>
Skip Nessa. Demand a public reweigh. Identify the fixed bias. Leave without a name. Return after closing. The objection may exist. No personal witness statement should have appeared.

**Suspicious player**<br>
Accuse the inspector on the strength of one reading. Demand a second reference. Discover a genuinely short bag in a control case. The game must allow correction without quietly attributing intent.

**Helpful player**<br>
Win the hearing, listen to the shawl request and arrange an extension. Come back with no sale. The request persists. The clerk cannot advertise Dahl’s grief as vault stock.

**Opportunist**<br>
Choose extraction without investigating. Later discover evidence about the fine. Reverse the fine if proven. Leave the original sale in history. Removing a charge and restoring a memory are different operations.

**Returning player**<br>
Load after a lawful buy-back. Try the old keyboard shortcut and a second device together. Dahl is changed. The original quest never returns. The ledger contains exactly one valid link to the original extraction.

**Pair in trouble**<br>
The partner watching the patrol leaves while an objection is open. Pause, switch roles, resume solo and use captions. Preserve the measurement, reopen both views and keep a fair warning before exposure.

**Deliberate saboteur**<br>
Stand in the shutter, block the clerk’s route and hold the scale while the patrol enters. End contact without teleporting the evidence. Guard sight, custody and ability to exit must agree.

**Careful skeptic**<br>
Reach the second customer without witnessing Tuesday. Ask what used to happen. A regular can describe her own routine. She cannot tell Imara the contents of a confidential extraction.

<a name="page-48"></a>

## 48 · A blind rehearsal before a build

**Khadabal**  ·  *Two people, the enclosed test sheets, a few coins and a folded piece of paper can expose a weak puzzle before anybody animates it.*

<sub>Protocol • Physical or spoken rehearsal only. Facilitator keeps the answer key away from players.</sub>

### Prepare

Use adults who agree to a short test. Explain that the story involves grief and financial pressure. Make stopping easy. Collect anonymous notes only with permission. Keep the facilitator’s key and the research book away from the participant. Draw one of the six possible orders of A, B and C. Change order across sessions.

### Run the scale

Read the public accusation and offer actions without naming a solution. Before each demonstration ask what the player expects. Show only the reading they requested. Let them stop, report uncertainty, ask for guidance or file a limited objection. First use a neutral pace. Add the guard in a later comparison so timing cannot hide a poor deduction.

### Run the sale

Show Tuesday, collect an intended action and give the matching consequence. Do not ask about the extra pear first. Ask the participant to tell a friend what happened. Separate spontaneous observations from answers after a follow-up. A person declining extraction sees the unchanged path. Never force a sale to make the data convenient.

### Score without leading

**Record once**<br>
First inference, predicted direction after a swap, alternative explanation, help requested, the cause of the new price, who benefited, the lost or retained gesture and whether they understood the option to leave.

**Disconfirm**<br>
A participant who picks the collar every time fails the transfer case. A participant who refuses to identify an unseen culprit may have understood the problem perfectly. If they call the cheaper price proof of a corrected fine, separate the two transactions on screen.

> **The paper test can expose faulty reasoning and weak writing. It cannot measure input feel, stealth readability, acting, GPU cost or actual voluntary return to a game.**

<a name="page-49"></a>

## 49 · A reason to play next week

**Khadabal**  ·  *Agree on what would change the production decision before collecting results. The following is a proposed field study. No participants have been recruited.*

<sub>S1–S19 • Exploratory design. The seven-day observation window begins only after a functional build exists.</sub>

### Stage one   /   observe

Use a small formative group, for example six solo participants and three pairs. Rotate fixture order. Watch the silent approach first. Let everyone tell the story in their own words before probing the scale or the customer. Log confusion, a correct choice made for a wrong reason and the exact moment a partner takes over. Revise before testing a numerical claim.

### Stage two   /   isolate one question

Compare a completed case followed by a related lead with the same case followed by an unrelated lead. Randomize after eligible closure within solo and pair strata. Match length, location, effort, reward and prominence. Choose one primary measure in advance. Keep a separate count of people who never reached eligibility, including refusals. Never compare people who chose to extract with those who declined as if assignment were random.

**Primary**<br>
A voluntary start of a different case between 24 and 168 hours after the first ends. Count randomized units once. Record availability and observation gaps. Report the numerator, all assigned units and known outcomes. Show bounds with all missing counted first as absent and then as present.

**Secondary**<br>
Same-session inspection, correct causal retelling, false attributions, time until leaving and stated ease of stopping. Keep a pair’s shared route together. Have two blinded readers score accounts independently and report disagreements.

**Decision**<br>
Estimate a useful minimum effect, baseline and sample size before a confirmatory trial. Show uncertainty intervals. Treat a tiny pilot as defect discovery. Pause expansion if players feel coerced, misunderstand consent or lose data even when return rises.

> **The first attempt to disprove the design should cost paper. The last should involve a person who can close the game and has no obligation to return.**

<a name="page-50"></a>

## 50 · Twelve working days

**Studio plan**  ·  *A proposed sequence for research and decisions. The days are effort blocks. Human review, build work and follow-up can extend the calendar.*

<sub>Planning assumptions • Requires design decisions, participant consent, production time and access to the relevant hardware.</sub>

**01–02   /   verify**<br>
Check date-stamped Rockstar and investor records. Select creator series before looking at reactions. Archive source locators and rejected candidates. Recode the 28 brushing passages with a second reader. Output a disagreement table.

**03–04   /   table**<br>
Run the blind scale exercise with the three fixtures. Separate mistakes caused by language from mistakes about mechanics. Compare two readings of Friday with the same blocking and different gestures. Record what the observers infer.

**05   /   cast**<br>
Read the inspector, Nessa and Dahl aloud. Bring in a compensated reader familiar with the racial and labour context. Rework the licensing office if the procedure feels imported, the humour lands on the excluded person or Nessa becomes a teaching device.

**06–07   /   space**<br>
In a disposable scene, after creative approval, test the counter from both sides, wide and narrow fields of view and varied eye heights. Verify the door, wrist, signal and way out. Keep a short capture of every failed approach.

**08–09   /   history**<br>
Specify the minimum approved factual records. Rehearse entry, refusal, returned memory and interrupted writes. Check the actual Windows save boundary. Keep the district frozen. A broken persistence test stops polish.

**10   /   pressure**<br>
Test a solo inspection and a pair losing its lookout. Compare a neutral run with patrol pressure. Preserve full solution access and readable warnings with sound off. Cut the patrol if it destroys the deduction.

**11–12   /   decide**<br>
Review free retellings blind. Resolve contradictory codes. List cuts and one claim that remains vulnerable. If a functional build and suitable sample exist, pre-register the return comparison and allow a separate full seven-day follow-up.

> **A schedule becomes evidence only when it produces observed behaviour, reproducible failures and decisions. This calendar is a proposal. No unattended work has been scheduled.**

<a name="page-51"></a>

## 51 · What earns a second street

**Studio plan**  ·  *Spend the next block of development on the smallest scene capable of changing somebody’s mind. Every expensive proposal can still lose its place.*

<sub>Decision brief • Original recommendation. Evidence register follows. No production approval is implied.</sub>

### Keep

Keep the hand, a clear job, an informed refusal and the independent lives of two customers. Keep the ability to fix an accounting error without changing a memory. Keep an expensive later route that can restore content without undoing time. Those ideas fit the existing Ledger.

### Prove

**Sense of place**<br>
A newcomer can find the counter, see the exchange without a forced camera and predict when the officer will arrive with the sound muted.

**Agency**<br>
A player can describe at least one viable alternative, demonstrate the scale on a different case and decline an accusation against an unseen person.

**Drama**<br>
Two players can defend different choices using the same accurate facts. At least one piece of physical behaviour carries meaning after the explanatory line is removed.

**Persistence**<br>
A witnessed fact survives interruption and reload exactly once. An unseen event stays unknown to an absent character. A prior corporate record and an owner’s changed memory can disagree.

### Cut until earned

Defer an expanded population, mounted traversal, an unrestricted capital, expensive crowds, global schedules and online matchmaking. If the shirt beats the hearing in every retelling, spend another day on that shirt. If the scale beats Dahl, shorten the inspection.

### The final image

The woman has paid for the seventh pear. Outside the awning she turns the bruise toward her palm so the girl walking beside her will take the good side.

> **Dahl did teach somebody the habit. It didn’t have to live in him forever.**

<a name="page-52"></a>

## 52 · Production and chronology

**Sources**  ·  *Click any row to open the source. P1 and P2 preserve captures of one underlying release database. Official pages are leads pending direct verification.*

<sub>Source register 1 of 5   /   Studio records and two complete conference slide decks.</sub>

[P1](https://raw.githubusercontent.com/felipen0gueira/metacritic_games_dataset/3328e31d7ebf16494606d5a3a6fa54394c11e76f/metacritic_games.csv) · Metacritic data archived by Felipe Nogueira. GTA V console release rows 12400–12401 and RDR2 rows 18708–18709. Pinned CSV.

[P2](https://raw.githubusercontent.com/naufalzaid17/metacritic_games_2023_dataset/3a5c5a419f91ffd9fadb5a354ca43a580e284e58/metacritic_games_2023.csv) · Metacritic data archived by Naufal Zaid. Platform and re-release calendar. Pinned 2023 dataset. Same underlying service as P1.

[P3](https://www.rockstargames.com/newswire/article/ak73k92o47ko75/grand-theft-auto-community-update) · Rockstar Games, Grand Theft Auto Community Update, 4 February 2022. Check the closing paragraph. Official lead, page unavailable here.

[P4a](https://www.youtube.com/watch?v=QdBZY2fkU-0) · Rockstar Games, Grand Theft Auto VI Trailer 1. Verify original upload, US date and on-screen window. Official lead, playback unavailable.

[P4b](https://ir.take2games.com/) · Take-Two investor relations. Locate results dated 15 May and 6 November 2025 and compare with later filings. Official lead, archive unavailable here.

[P5](https://raw.githubusercontent.com/hww/game_programmer_reading/abd71dc5c67a89850b61db8b5c72e5c5574e91a8/nd/Naughty-Dog-GDC08-Amazing-Feats-of-Daring-Uncharted-Postmortem.pdf) · Richard Lemarchand, Amazing Feats of Daring, Uncharted postmortem. GDC 2008. Archived slides and notes, pp. 15, 26–29, 49–50, 58, 61–75 and 82–83.

[P6](https://raw.githubusercontent.com/hww/game_programmer_reading/abd71dc5c67a89850b61db8b5c72e5c5574e91a8/nd/Naughty-Dog-GDC08-UNCHARTED-Animation-Workflow.pdf) · Judd Simantov and Jeremy Yates, Uncharted Animation. GDC 2008. Archived slides, especially 10 and 60–65 on controls, layers and partial-body animation.

### Project sources

LEDGER 0062065. Read the GDD, Technical Design Document, Narrative Bible and Assessor’s Quarter level design with the current Godot content. Attachment findings are credited on pages 40 and 42. The source project is separate from this study.

<a name="page-53"></a>

## 53 · Conference catalogue

**Sources**  ·  *These links open archived descriptions. The research folder also contains the corresponding GDC Vault locators. No claim of viewing these talks is made.*

<sub>Source register 2 of 5   /   Conference abstracts. GDC Search catalogue snapshot 99a90c8.</sub>

[G1](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2014.js#L475) · MacGregor, The Sound of Grand Theft Auto V. 2014. Real-time sound processing and synthesis.

[G2](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2021.js#L370) · Kleanthous, Making the Believable Horses of Red Dead Redemption II. 2021. Trust and companionship.

[G3](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2016.js#L33) · Tomsinski, Cinematic Dialogues in The Witcher 3. 2016. Tools and nonlinear dialogue.

[G4](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2014.js#L39) · Bushnaief and Czatrowski, Visibility and Streaming in The Witcher 3. 2014. Occlusion and streaming.

[G5](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2017.js#L269) · Niepokolczycki, Building Beauclair. 2017. City design and asset budgets.

[G6](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2025.js#L189) · Grzegory, Managing Dependencies for Phantom Liberty. 2025. Cross-team dependencies.

[G7](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2021.js#L32) · Keenan, Disco Elysium, Meaningless Choices and Impractical Advice. 2021. Dialogue design.

[G8](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2021.js#L388) · Beachum, Sparking Curiosity-Driven Exploration Through Narrative in Outer Wilds. 2021.

[G9](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2024.js#L402) · Latino, Larian Cinematics. 2024. Organizing reactive cinematics for Baldur’s Gate 3.

[G10](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2024.js#L407) · Lidstone, Make a Choice. 2024. Performance direction in Baldur’s Gate 3.

[G11](https://github.com/gdc-search/gdc-search.github.io/blob/99a90c82315d4e34d6a01bc5a14c831441026b4e/datasource/gdcvault2014.js#L286) · Heir, Misogyny, Racism and Homophobia. 2014. Representation and game dynamics.

<a name="page-54"></a>

## 54 · Stories and audience records

**Sources**  ·  *Season and quest names in the text identify scenes for close reading. The linked archives below answer different questions about structure and written reception.*

<sub>Source register 3 of 5   /   TV graph derivatives remain separate, attributed and noncommercial.</sub>

[N1](https://github.com/mathbeveridge/gameofthrones/blob/068e0af18cc6b71e064472e34da1aa5c27c9de8d/README.md) · Andrew Beveridge, Game of Thrones television interaction networks. Eight seasons, pinned README and definitions. The source data and our derived chart and tables are under CC BY-NC-SA 4.0.

[N2](https://raw.githubusercontent.com/mathbeveridge/mathbeveridge.github.io/28e8232bcc73d885128b7e6d4a2e8634a317ac28/files/TheGameOfGameOfThrones.pdf) · Beveridge and Chemers, The Game of Game of Thrones, 2018. Scholarly chapter, pp. 9–10. Distinct communities and absent characters.

[N3](https://raw.githubusercontent.com/mathbeveridge/mathbeveridge.github.io/28e8232bcc73d885128b7e6d4a2e8634a317ac28/files/NetworkofThrones.pdf) · Beveridge and Shan, Network of Thrones, Math Horizons 23(4), 2016, pp. 18–22. Third novel, 15-word proximity measure. Kept apart from the TV data.

[Rights](https://creativecommons.org/licenses/by-nc-sa/4.0/) · Creative Commons Attribution-NonCommercial-ShareAlike 4.0. Adaptations group unordered links, compare adjacent seasons and exclude selected nodes.

[H1](https://doi.org/10.1145/3472538.3472561) · Junius, Kreminski and Mateas, There Is No Escape, Theatricality in Hades. FDG 2021. Interpretive paper on the relationship between play and reinterpretation.

[R1](https://github.com/EllieLockhart/Metacritic---Rotten-Tomatoes-Controversial-Reviews-Dataset/blob/03ad55f9625c28942854552fbfef10407ad6e91e/csv/red_read_redemption_2_reviews.csv) · Ellie Lockhart, archived RDR2 reviews. Use record IDs and the final language field. Pinned CSV and collection notes in the files.

[R2](https://github.com/mulhod/steam_reviews/blob/c2153bf75b683fb86101398744d3ab83954ba6f3/data/Grand_Theft_Auto_V.jsonlines) · Mulhod Steam reviews archive. Grand Theft Auto V. Pinned JSON lines. Use one-based line numbers and retain the 2015 context.

[R3](https://www.youtube.com/watch?v=TZOtlhxwBJE) · Unverified video candidate, identified in R2 line 2931. It may be retrospective. Link for checking only. No opinion or timestamp attributed.

### Access note

An archived text may be reachable when a publisher or playback page is unavailable. Sources.csv includes alternate locators where available.

<a name="page-55"></a>

## 55 · Agency and curiosity

**Sources**  ·  *Papers, abstracts and preprints have different evidentiary weight. The sample sizes and limits appear alongside the findings on pages 20–25.*

<sub>Source register 4 of 5   /   S7 is abstract-level evidence. S8 and S19 add context for the research exercises.</sub>

[S1](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/publications/RCR_FDG2020.pdf) · Melcer et al., Getting Academical. FDG 2020. Tables 1–2 and §§4.1–5.3. Randomized format comparison with 28 students.

[S2](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/publications/RCR_FrVR2022.pdf) · Grasse et al., Using Self-Determination Theory to Explore Enjoyment of Educational Interactive Narrative Games. Frontiers in Virtual Reality, 2022. §§3–5.

[S3](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/publications/EvaluatingViaRetellings.pdf) · Kreminski et al., Evaluating AI-Based Games Through Retellings. AIIDE 2019. Prom Week section. Small exploratory comparison.

[S4](https://github.com/mkremins/mkremins.github.io/blob/f15f82605dbb560fac0cbb195181e5530ddad858/refs/SocialSim_SocialJustice.pdf) · Dickinson, Wardrip-Fruin and Mateas, Social Simulation for Social Justice. AIIDE workshop, 2017. Decentered Voices. Prototype only.

[S5](https://raw.githubusercontent.com/dpmlab/dpmlab.github.io/8e7faa2228df56d618dd3c04daa9ba015a4f3608/papers/abir-et-al-2026-learning-reinforces-curiosity-for-related-information.pdf) · Abir et al., Learning reinforces curiosity for related information. PNAS 123(17), 2026. Figure 3 and Methods. Abstract total differs from study counts.

[S6](https://github.com/mvuorre/mvuorre.github.io/blob/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/KL5NXZH5/metcalfe-etal_2021_curiosity-and-the-desire-for-agency-wai.pdf) · Metcalfe, Kennedy-Pyers and Vuorre, Curiosity and the desire for agency. Cognitive Research 6, 69, 2021. Experiments 1–3 and figure 2.

[S7](https://github.com/nballou/nickballousite/blob/704349d9a6ae15974fb800624effd195b3411ac9/content/publication/2024-kao-et-al-juicy/index.md) · Kao et al., How does Juicy Game Feedback Motivate? CHI 2024. Coauthor’s abstract and bibliographic record only.

[S8](https://github.com/mvuorre/mvuorre.github.io/blob/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/5BQW8WE9/metcalfe-etal_2023_curiosity-the-effects-of-feedback-and-c.pdf) · Metcalfe et al., Curiosity, feedback and confidence. Journal of Experimental Psychology, General, 2023. Experiment 2, figure 3. Confidence varied the association between error feedback and reported curiosity.

[S19](https://github.com/nballou/nickballousite/blob/704349d9a6ae15974fb800624effd195b3411ac9/static/files/thesis.pdf) · Ballou and Deterding, I Just Wanted to Get it Over and Done With. CHI PLAY 2023. Twelve interviews. See thesis chapter 6 for reported experiences of frustration and disengagement.

<a name="page-56"></a>

## 56 · Play, company and recall

**Sources**  ·  *The archive includes stable identifiers or author-hosted copies where available. Full titles and additional methodological notes appear in the research files.*

<sub>Source register 5 of 5   /   The Seventh Pear    •    End of field study 01.</sub>

[S9](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/N3UGW4CS/ballou-etal_2026_all-bang,-little-buck-need-related-expe.pdf) · Ballou et al., All BANG, little buck. PsyArXiv preprint v4, 2026. Studies 1 and 2.

[S10](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/3K5WXM3G/vuorre-etal_2022_time-spent-playing-video-games-is-unlike.pdf) · Vuorre et al., Time spent playing video games is unlikely to impact well-being. Royal Society Open Science, 2022. Figure 6.

[S11](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/MRL8MA6Q/vuorre-etal_2024_affective-uplift-during-video-game-play.pdf) · Vuorre et al., Affective uplift during video game play. ACM Games, 2024. Mood reports in PowerWash Simulator.

[S12](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/S4KGIA5E/ballou-etal_2025_perceived-value-of-video-games,-but-not.pdf) · Ballou et al., Perceived value of video games and well-being in adult Nintendo players. Royal Society Open Science, 2025. §§3.4 and 4.3.

[S13](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/FDMPD7X4/ballou-etal_2025_how-do-video-games-affect-mental-health.pdf) · Ballou et al., How do video games affect mental health? Technology, Mind, and Behavior, 2025. Narrative review, figures 7 and 15.

[S14](https://raw.githubusercontent.com/cogtoolslab/cogtoolslab.github.io/da9149866012a40d6ecdda21cd60d6f6c1c98828/pdf/hawkins_natcomms_2023.pdf) · Hawkins et al., Nature Communications 14, 2199, 2023. Repeated visual communication in pairs. Pages 3–5 and 9.

[S15](https://raw.githubusercontent.com/cogtoolslab/cogtoolslab.github.io/da9149866012a40d6ecdda21cd60d6f6c1c98828/pdf/mccarthy_orlr_2020.pdf) · McCarthy et al., Emergence of compositional abstractions in human collaborative assembly. NeurIPS workshop, 2020. §§3–4.

[S16](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/HTDFPRRY/hakman-etal_2026_not-all-play-is-equal-in-game-player-be.pdf) · Hakman et al., Not all play is equal. PsyArXiv preprint v1, 2026. Shooter play styles, pp. 3–9.

[S17](https://raw.githubusercontent.com/mvuorre/mvuorre.github.io/4d9a3432beab2e79e37762d003a5d1331ed98daf/bibliography/files/PAUD8V8T/weinstein-etal_2023_balance-between-solitude-and-socializing.pdf) · Weinstein et al., Scientific Reports 13, 21160, 2023. Solitude and socializing. A 21-day diary study.

[S18](https://doi.org/10.1016/j.neuron.2017.06.041) · Baldassano et al., Discovering Event Structure in Continuous Narrative Perception and Memory. Neuron, 2017. Sherlock Recall dataset, discussion and supplemental methods.
