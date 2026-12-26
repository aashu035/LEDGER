# LEDGER · After Hours

A standalone Godot 4.7.2 story prototype. Imara can follow her former girlfriend’s tip, try a wager, spend the night, or walk away. The case continues after a lost bet, a bad inspection or a fight. The sentry and tabletop props render in real time. The dialogue scenes use illustrated stills. There is no voice acting.

Run from the repository root after importing the project.

```sh
godot --headless --path godot --import
godot --path godot -- --after-hours
```

Click choices or press their numbers. You can also click the cups. Escape pauses, M toggles sound and F11 toggles fullscreen. During a sweep, step away from the raised chain with A or D. Hold Space through the recovery to pull the directive. R retreats. The buttons support mouse play throughout.

The three **After Hours** export presets set the `after_hours` feature. This short game uses a fresh in-memory Ledger and resets on exit. The security encounter has its own temporary Ledger and trial rule file. Normal project launch still starts in the quarter. No original map assets, production rules or persistent logs are required for the story.

## Why these decisions are playable

| Reference | Decision under pressure | What can go wrong |
| --- | --- | --- |
| [The Seventh Pear](../../research/the-seventh-pear/The-Seventh-Pear.md) §§17–18, 30–31 | Swap the loads, check the empty hanger and lift the collar. Or call a clerk without a timer. | One reading cannot isolate fraud. A patrol can seize proof. Filing a witness summons needs a separate signature. |
| §39 and [Quarter design §11](../../LEDGER_Level_Design_Assessors_Quarter.md) | A shorter variant of Last Touch lets you replay the same permutation once. A win buys time. The sentry exposes its directive after a missed sweep. | Lose the bet and answer a personal question or refuse. Release early in combat and the pull resets. The Vault stays shut. |
| *Death Note* and *The Apothecary Diaries* | The player tests who knows a false detail. The compromised channel is chosen before the letters go out. The player can compare carbon copies. | Raiding the wrong office gives the other one time to burn its register. |
| *Monster* and *Psycho-Pass* | A professional can follow a rule and still hurt someone. Decide whether to publish twelve private records. | An injunction saves the Sunday leases. The buyers’ victims lose their privacy. Keeping the records sealed leaves the price intact. |

The last two rows are original design interpretations of the premises. I checked the MyAnimeList summaries in [AniChu.DB 1.1.1](https://www.npmjs.com/package/anichu.db/v/1.1.1), entries *Death Note*, *Kusuriya no Hitorigoto*, *Monster* and *Psycho-Pass*. These summaries do not measure player preferences. The [Steam archive used by the study](../../research/the-seventh-pear/Replication/verify.py) includes interest in club activities and adult content (lines 42, 81, 7938) and reservations (10916, 12986). This is why intimacy requires an invitation and a second decision. A bet never buys access to Nessa.

## Replay the audit

```sh
godot --headless --path godot --script res://shift/checks/routes.gd -- --after-hours --ledger-test
godot --headless --fixed-fps 30 --path godot --script res://shift/checks/screen.gd -- --after-hours --ledger-test
godot --path godot --write-movie /tmp/night.avi --fixed-fps 12 --script res://shift/checks/capture.gd -- --after-hours --ledger-test
```

The first check explores decisions and the second feeds input through a viewport. Capture is a scripted, spoiler-heavy playthrough. The checks are excluded from the exports. For a public playtest, record whether first-time players distinguish the bad reading from its cause, detect the leaked word, and discover a way to protect Nessa. Human playtests and sales remain unmeasured.
