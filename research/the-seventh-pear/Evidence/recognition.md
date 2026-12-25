# What can this officer actually know?

The new rehearsal lets a patrol catch Imara at the scale. The officer can describe her hand on the equipment. The officer cannot identify who installed a hidden weight earlier. An action leaves a trace even when the actor is unknown.

## A second reading of the RDR2 review archive

I screened the same [pinned RDR2 archive](https://github.com/EllieLockhart/Metacritic---Rotten-Tomatoes-Controversial-Reviews-Dataset/blob/03ad55f9625c28942854552fbfef10407ad6e91e/csv/red_read_redemption_2_reviews.csv) used for the first paper. Of 2,924 distinct normalized texts, 55 contained at least one selected memory or recognition expression with a social term nearby. I read all 67 matched windows, including subsequent hits in the same text. I used one local code per text. The social vocabulary and 110-character radius on either side of the expression are exploratory choices.

| Reading | Matched texts | What the writer perceived |
| --- | --- | --- |
| A previous action mattered | 76326, 77723, 77745, 77998, 78521, 79992 | A merchant might remember being robbed. A town might react to an earlier act of violence. Someone who received help could recognize the player later. |
| Identity seemed implausible | 77016, 78990, 79078, 79724 | A stranger or officer appeared to know who the player was despite an obstruction, mask, change of clothing or unfamiliarity. |
| Disguise seemed to matter | 79761, 78071 | The writer believed changes to appearance or the circumstances of wearing a mask could affect recognition. |
| Outside this narrow question | 43 other texts | Most commonly the player remembered a character or forgot a task. Others recalled a different game, spoke figuratively or discussed an unrelated issue. |

These are 12 relevant **reports**, including several already cited in the paper. Two contrasting readings of disguise can both be sincere. Witness type, pursuit state, prior exposure and the exact moment at which a player put on a mask may all differ. These accounts cannot tell us which game rule actually ran. No streamer reactions, current game version or audience percentages have been inferred.

## A falsifiable staging test

Run two otherwise identical fictional inspections with fresh participants. One player exits on the last safe move. Another makes one more move as the shutter opens. Independently vary whether Nessa was speaking to the officer. Ask the player to describe what the officer could truthfully put on a docket **before** showing them the field book.

| Opportunity | In scope for the officer | Unsupported claim |
| --- | --- | --- |
| Solo, left on time | No witnessed interference | Imara handled the balance |
| Solo, caught | Saw Imara at the equipment | Imara installed the hidden weight |
| Diversion, left on time | Spoke with Nessa outside | Nessa handled the balance |
| Diversion, caught | Spoke with Nessa and subsequently saw Imara | The two rigged the instrument together |

Run a blind retelling before asking about the officer. Distinguish failure to notice a cue from a mistaken claim that the officer knew the culprit. Record the first sentence or image that led the player astray. Where the officer saw Imara, test whether the player understands the loss of immediate access to the instrument. The retest is still available.

The rehearsal models these opportunities with explicit actions. It does not simulate geometry, stealth visibility, disguise or a full law system. The table is a proposed human check. No participant results have been collected.

## Reproduction

Run `python recognition.py` alongside `verify.py` from Replication. The digest, record parsing and normalization follow the original study. Compare the output with [recognition.tsv](../Replication/recognition.tsv). The script counts windows, lists exactly which texts were included and reproduces one reader's codes. It cannot verify the interpretation. For independent recoding, hide the codes, use the pinned IDs and examine the windows with surrounding context. Search false negatives with other terms such as *thanked*, *knew*, *identified* or *wanted*. Report disagreement before broadening the claim.
