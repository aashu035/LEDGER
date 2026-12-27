# LEDGER review tools

[Set up Stitch Loops](START-HERE.md) · [Match existing tasks](matches.md) · [Individual skills](skills/)

The local watcher reads Git objects with Python 3 and Git. No package install, model API, Stitch token or network required. Fetch the desired refs in advance. Without a base it lists the baseline once.

```sh
python3 -B stitch/test_watch.py
python3 -B stitch/watch.py --head HEAD
python3 -B stitch/watch.py --base HEAD~1 --head HEAD
```

The report matches paths and added or removed source terms against the skills. A district GLB triggers geometry review. A hand mesh or rig also triggers character review. A new GPUParticles3D in an otherwise generic script triggers effects review. Baseline inventory uses paths only. Terms are hints, including when they occur in strings. Only the five specific static patterns in RULES can produce review candidates. Read the diff even if the counts match. A changed condition surrounding the same call can change its meaning without changing the count. The watcher ignores line shifts and does not inspect closed tasks or interpret footage. It cannot configure Stitch, run the engine or verify a release. Use the head SHA to match the report with the loop review.

## Independent After Hours check

Use a trusted checkout containing godot/shift/after_hours.tscn with Godot 4.7.2 imported and the review script on disk. Run from that checkout, replacing the script path if the skills live in another worktree. The probe requires the in-memory demo and both flags. Never use a real save.

```sh
godot --headless --fixed-fps 60 --path godot --script "$PWD/stitch/checks/after_hours_input.gd" -- --after-hours --ledger-test
```

Exit 0 means both early presses were ignored and both deliberate choices worked. Exit 1 means a mismatch. Exit 2 means a missing precondition. Inspect the log for engine errors and a complete result. The pause case fails on 53f0794 and is fixed on 0cde2d5. This probe has no authority over the district or the Windows persistence suite.

## GitHub runs

On a branch carrying .github/workflows/ledger-review.yml, a push runs the diff review and Windows suite. For a pull request into an equipped branch, review uses the base branch watcher and reads the candidate as data. The Windows job runs on pushes and manual runs only. Open the run summary for suggested skills. The Windows log separates the protected suite from any installed After Hours and Field Trial probes. The workflow has read-only repository permissions and does not file issues.

A manual dispatch is a baseline inventory. The workflow must reach the default branch before GitHub offers manual dispatch there. Installing this workflow on a feature branch cannot activate it on master. A new branch push has no prior SHA and lists baseline signals. A missing prior commit on a rewritten branch fails the comparison instead of inventing a baseline.

## Field Trial technical checks

Use Godot 4.7.2 in a trusted, imported checkout with the Field Trial scene. These commands use a temporary home and the volatile demo. Use a fresh scratch directory on each run. The first check also runs on Windows CI when this mode is present.

```sh
scratch=$(mktemp -d)
export HOME="$scratch" XDG_DATA_HOME="$scratch/data" XDG_CACHE_HOME="$scratch/cache" XDG_CONFIG_HOME="$scratch/config"
godot --headless --fixed-fps 60 --path godot --script "$PWD/stitch/checks/vault_assets.gd" -- --after-hours --ledger-test
godot --audio-driver Dummy --resolution 800x450 --path godot --script "$PWD/stitch/checks/vault_floor.gd" -- --after-hours --ledger-test --frames
```

**Inventory.** A scene node, a mesh resource and a draw call are different. The first script measures the first two. It checks the extraction hand's CPU buffers for malformed lengths, nonfinite values, invalid weighted bind indices and per-vertex sums outside 1 ± 0.001. A count of five wrist children does not establish correct fingers. Check poses and contact using [the character skill](skills/ledger-character.md). Exit 2 indicates a missing precondition.

**Render comparison.** The second command requires a graphical renderer and the original 135-tile layout. It changes a disposable scene in memory and freezes time. Three fixed views compare the original, an unchanged repeat, shared BoxMesh, two material batches, 30 spatial batches and a deliberately missing floor. Optional PNGs go to user://test_tmp/floor in scratch app data. The fixture is a render test only. It is unsuitable as gameplay footage.

For each view inspect the visible-pass counters, submitted primitives, full frame and mean absolute difference of 8-bit RGB channels in the bottom 40 percent. The control fails if any repeated channel changes by more than two levels or if removing the floor changes none by that amount. This tolerance validates the comparison setup only. Check for motion, occlusion and lighting errors before recommending a candidate. Zero reported shadow draws may reflect backend accounting. Do not translate counter deltas to FPS.

### Paired frames for a visual pass

Use the same fresh scratch home and the same inspection script for both builds. Import each project first. Run the command below with `--before` on the prior build, then with `--after` on the changed build. Keep the script outside the older checkout if necessary. A second baseline in the same scratch directory is refused.

```sh
godot --audio-driver Dummy --resolution 960x540 --path godot --script "$PWD/stitch/checks/vault_views.gd" -- --after-hours --ledger-test --before
```

Inspect the seven `*-pair.png` files in the printed directory. Prior build is left. The camera, attack side and simulation are staged, and the exit view raises the gate. Include one adverse view, revisions, visible difference and any regression per agent. Keep the originals with the report. If framing or exposure changed, disclose it and repeat from a control angle. Use the actual input replay for movement and timing.

For branch pushes, the vault-views job compares the previous push with the current commit on a software renderer. The first run uses the pre-architecture Field Trial at 37a8f31 when available in history. The job skips unrelated changes and PR events. Download **vault-views** from the Actions run within seven days. It contains paired images and revision IDs. On Linux with a working graphical display and Godot 4.7.2, run `bash stitch/checks/pair_vault.sh 37a8f31` from the repo root to compare that baseline against your committed HEAD. The harness uses a separate temporary directory and ignores local edits.
