# The vault

Standalone first-person practice room for the After Hours sentry. The encounter uses the existing directive, in-memory Ledger and articulated hand. It has no dialogue cards or save. The locked district remains separate.

Use WASD or arrows to move, mouse to look and Shift to run. Inside the ring, put a column between you and the bailiff before impact. Outside the ring the strike cannot reach you. During recovery get close, aim at the glass and hold E. A broken line of sight, releasing E or pausing interrupts the pull. Carry the directive to the blue socket beneath the clock. Press E, then walk through the gate. Two strikes end the attempt. Esc pauses, R restarts and Q quits when paused or finished. M toggles sound.

## Run from the repository root

Use Godot 4.7.2 and an isolated user data directory. Keep both flags. The Field Trial Linux and Field Trial Windows presets launch the room without flags. The original After Hours presets still select the illustrated story.

```sh
godot --headless --path godot --import
godot --path godot res://shift/field_trial.tscn -- --after-hours --ledger-test
```

## Replay

This is an offline scripted input benchmark. It reads results for assertions. It never sets position, state, RNG or winning inputs from live answers. The normal route loses, retries, hides behind the left column, extracts and exits. The other routes change or omit inputs. No human playtest or performance claim follows from a replay.

```sh
for route in normal release turn pause miss range; do
  godot --headless --fixed-fps 20 --path godot --script res://shift/checks/field_route.gd -- --after-hours --ledger-test "--$route" || exit 1
done
godot --write-movie /tmp/vault.avi --fixed-fps 20 --path godot --script res://shift/checks/field_route.gd -- --after-hours --ledger-test
```

The vault uses the city illustration as a material behind wet glass and inside the orb. See CREDITS.txt for the hand, typeface and engine.

To test shutdown with a display, run the command below and repeat it with `--window-close` after the other user flags. Expect “Exit requested”, exit 0 and no leaked audio objects in the log.

```sh
godot --path godot --fixed-fps 20 --audio-driver Dummy --verbose --script res://shift/checks/field_exit.gd -- --after-hours --ledger-test
```
