# The Seventh Pear · LEDGER research files

Prepared for Aashu. This folder is a design study. It does not require editing the LEDGER checkout. There are no player data from new playtests. The evidence consists of historical sources, selected published reviews, analysis scripts, a source audit and proposed exercises. The study adds no canon. The workbook routes remain unrun until separately observed.

## Play the follow-up

[**The Seventh Pear · playable chapter**](Studio/Pear/README.md) follows Imara from an inspection to a public hearing, a private sale and a later visit. Try it before reading the study if you want to make the decisions blind. The original isolated bench remains available below.

[![The market on Ledger Row](Studio/Pear/cover.png)](Studio/Pear/README.md)

The [new review analysis](Evidence/recognition.md) examines which people could plausibly identify the player. The [verification notes](Studio/Verification.md#the-playable-chapter) distinguish simulated paths from human evidence.

## Read or run

| Start here | What it contains |
| --- | --- |
| [The illustrated study](LEDGER-The-Seventh-Pear.pdf) | 56 pages, including production evidence, comparative readings, research and a proposed hour with Imara. Use Download raw file on GitHub if the PDF viewer times out. |
| [Read on GitHub](The-Seventh-Pear.md) | Searchable text with source locators and the season graph table. |
| [The City Measure](Studio/The-City-Measure.html) | Download the HTML and open it locally. Try the deduction before reading the paper. |
| [Blind rehearsal](Studio/LEDGER-Blind-Rehearsal.pdf) | Hand out page 1 only. The remaining pages are for the facilitator. |
| [Khadabal workbook](Studio/LEDGER-Khadabal.xlsx) | 54 counter scenarios, 22 alternate routes, blank observation forms and a proposed 12-day study. |
| [Source table](Sources.csv) · [Methods](Studio/Verification.md) | Evidence limits, source links and replication notes. |
| [Optional Google brief](Studio/Google-research-brief.md) | Prompts and admission criteria for primary papers and live reactions. |

## Start blind

For a first attempt, open Studio/The-City-Measure.html in a modern browser if local documents are permitted. There are three independent cases. The instrument records actions in memory. At debrief the player can explicitly save a local JSON file. It sends nothing. The page has no persistent history. A fresh load starts a new exercise.

The five-page rehearsal PDF supports a facilitated version. Hand over only page one. Its facilitator section also includes the Tuesday and Friday story exercise. The offline bench isolates the instrument. It omits the hearing, patrol, financial transaction, first-person staging, partner controls and the production save system. It is a research aid. Do not show the manuscript or key to a participant before the blind round.

## Contents

- The-Seventh-Pear.md is the editable paper with page identifiers. The illustrated PDF includes the concept art, district figure and network bars.
- Sources.csv links 45 entries, including a licence and explicitly unverified leads. It is not a list of 45 peer-reviewed papers.
- Evidence contains the working research notes. Some early suggestions address an older prototype. For the present recommendation, follow the main paper. The source links are intended for independent checking.
- Replication contains Python files and aggregate outputs. No review corpus, transcripts or third-party paper PDFs are redistributed.
- Studio contains the blind exercise, the Khadabal workbook and an optional Google research brief. Keep all session records local unless the player consents to sharing.

## Reproduction

Run the following with Python 3.10 or newer from Replication. The archive and measurement scripts use the Python standard library. The chapter browser test requires Playwright and Chromium. The first four commands require public access to the pinned GitHub files. Write to fresh output names to preserve reference results.

```
python measure.py > new-results.csv
python check_prominence.py > new-sensitivity.csv
python verify.py > new-verification.tsv
python rituals.py > new-rituals.tsv
python district.py /path/to/LEDGER/godot/assets/district/assessors_quarter_rev35.glb > new-dimensions.txt
```

Compare with results.csv, sensitivity.csv, verified.tsv, ritual-codes.tsv and dimensions.txt respectively. verify.py validates archive hashes, row structure and short locating terms. rituals.py uses the same parser, with a one-reader interpretation specified by ID. The scripts verify counts and matching text windows. They cannot establish whether a reader’s interpretation is fair. Lines beginning with # in the ritual output give aggregate statistics. The geometry script reads known nodes in the unmodified Rev 35 asset at commit 0062065.

The optional test_exercise.py requires Playwright for Python, an installed Chromium binary and a temporary directory for screenshots. Run it from Replication. It renders the supplied HTML directly in a headless browser. It does not validate opening local documents on restricted devices or test Godot. The verification notes describe the scope.

## Rights and limits

Andrew Beveridge created the television networks at https://github.com/mathbeveridge/gameofthrones/tree/068e0af18cc6b71e064472e34da1aa5c27c9de8d . The chart, adapted aggregate tables and network sensitivity figures are shared under CC BY-NC-SA 4.0 at https://creativecommons.org/licenses/by-nc-sa/4.0/ . Changes include merging unordered edges, measuring recurrence across seasons and repeating with exclusions. Keep this material in noncommercial research and out of game assets. Other linked works retain their own rights. No future production result, participant response, success metric or development timeline follows from this package.
