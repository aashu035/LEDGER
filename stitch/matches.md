# Match the screenshot backlog before suggesting fixes

These are proposed matches from visible titles. Verify the full task text, build and failure before combining anything. P = Product Excellence, C = Competitor Parity, A = Accessibility, I = CI/CD, H = Code Health. Numbers indicate the order in each supplied screenshot.

| Stable key | Candidates | Test before linking |
|---|---|---|
| district/dahl/dialogue | P1, C1 | Trace the shawl request, then separately check whether the player can perceive the loss of the quest. |
| district/camera/look | P2, C2 | Test yaw and pitch separately from uneven movement. |
| district/target/focus | P3, C5 | Turn away in range. Check the reticle, input owner and the target that actually changes. |
| district/sound/feedback | P4, C6 | Distinguish missing ambience from missing extraction or refusal cues. |
| district/session/pause | P5, C9 | Test Escape, focus loss, resume and whether the world keeps moving. |
| district/light/readability | P6 | Compare exposure on the actual walk. |
| district/hud/clipping | P7, C7 | Reproduce with the same line and resolution. |
| district/dahl/consent | P8, C3, A1 | Check one E press, repeated presses, confirmation and cancellation. A separate keyboard barrier needs its own example. |
| district/save/refusal | P9, C8 | Distinguish silent startup failure from an unreadable runtime error. |
| district/spawn/wayfinding | P10, C4, C9 | Separate first-run instructions from navigation after a return. |
| district/journal/recall | C10 | Identify a player who cannot recover a needed clue before prescribing a journal. |
| district/input/devices | C11 | Gamepad support and sprint are separate requests. Check intended platform and accessibility. |
| district/hud/contrast | A2 | A fully visible label can still be illegible. Keep distinct from clipping. |
| district/hud/semantics | A3 | Verify the actual native or browser accessibility tree. |
| repo/ci/coverage | I1 | Verify Windows test job coverage at the target SHA. |
| repo/ci/preflight | I2 | Check the actual credential and JSON safeguards without exposing secrets. |
| repo/ci/style | I3 | Establish lint baseline and impact. |
| repo/tests/fixtures | H1 | Compare helper semantics. Keep independent failure oracles. |
| repo/handoff/provenance | H2 | Check references before any recommendation to remove the C++ handoff. |
| repo/parser/errors | H3 | Demonstrate inconsistent handling of the same invalid input. |

## Counterexample

On master at 0062065, godot/scenes/dahl.gd lines 27 and 56 pass only lines[0] to the HUD. The shawl request is the third personal line in godot/content/dialogue/npc.dahl_merchant.json line 5. This is static evidence for P1 and C1. Reproduce by entering, leaving and re-entering the trigger before any extraction in a scratch build. Check for a separate way to advance the line before opening a task.

On game/after-hours at 53f0794 the terms screen exists. The pause and resume timing defect has a different key, after-hours/terms/resume. Reuse the four-route probe to check the candidate fix. An unrelated confirmation feature on another branch cannot close the district issue.
