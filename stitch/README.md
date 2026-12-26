# LEDGER review tools

[Set up Stitch Loops](START-HERE.md) · [Match existing tasks](matches.md) · [Individual skills](skills/)

The local watcher reads Git objects with Python 3 and Git. No package install, model API, Stitch token or network required. Fetch the desired refs in advance. Without a base it lists the baseline once.

```sh
python3 -B stitch/test_watch.py
python3 -B stitch/watch.py --head HEAD
python3 -B stitch/watch.py --base HEAD~1 --head HEAD
```

The report lists relevant skills and a few static patterns. Read the diff even if the counts match. A changed condition surrounding the same call can change its meaning without changing the count. The watcher ignores line shifts and does not inspect closed tasks or interpret footage. It cannot configure Stitch, run the engine or verify a release. Use the head SHA to match the report with the loop review.

## Independent After Hours check

Use a trusted checkout containing godot/shift/after_hours.tscn with Godot 4.7.2 imported and the review script on disk. Run from that checkout, replacing the script path if the skills live in another worktree. The probe requires the in-memory demo and both flags. Never use a real save.

```sh
godot --headless --fixed-fps 60 --path godot --script "$PWD/stitch/checks/after_hours_input.gd" -- --after-hours --ledger-test
```

Exit 0 means both early presses were ignored and both deliberate choices worked. Exit 1 means a mismatch. Exit 2 means a missing precondition. Inspect the log for engine errors and a complete result. The pause case fails on 53f0794 and is fixed on 0cde2d5. This probe has no authority over the district or the Windows persistence suite.

## GitHub runs

On a branch carrying .github/workflows/ledger-review.yml, a push runs the diff review and Windows suite. For a pull request into an equipped branch, review uses the base branch watcher and reads the candidate as data. The Windows job runs on pushes and manual runs only. Open the run summary for suggested skills. The Windows log separates the protected suite from any installed After Hours and Field Trial probes. The workflow has read-only repository permissions and does not file issues.

A manual dispatch is a baseline inventory. The workflow must reach the default branch before GitHub offers manual dispatch there. Installing this workflow on a feature branch cannot activate it on master. A new branch push has no prior SHA and lists baseline signals. A missing prior commit on a rewritten branch fails the comparison instead of inventing a baseline.
