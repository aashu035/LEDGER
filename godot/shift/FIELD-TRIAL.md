# The Appeal

Standalone first-person vault encounter for the After Hours sentry. The encounter uses the existing directive, in-memory Ledger and articulated hand. It has no dialogue cards or save. The locked district remains separate.

Use WASD or arrows to move, mouse to look and Shift to run. Inside the ring, put a column between you and the bailiff before impact. Outside the ring the strike cannot reach you. During recovery get close, aim at the glass and hold E. A broken line of sight, releasing E or pausing interrupts the pull. Carry the directive to the clock. Aim at a socket to see the consequence. E commits the delivery once.

- The blue circle on the right files the order quietly. The ward loses its appeal. The gate stays open.
- The diamond beneath the bell on the left warns the ward. The Ledger records the diversion as theft. Run through while the gate is up. If you miss it, wait for the next toll. The bell repeats every six seconds.

## Bait the bailiff

Use the same pillar to block two consecutive blows inside the ring. The first block gives a hint. The second is still safe. If you take the order during that recovery the fight ends as usual.

Wait for the next windup and the pillar lights up at eye level. A gold trail retraces your recent steps. For this blow the large ring goes dark. Only the small dial centred on your last hiding place can hurt you, even behind cover. Step clear and move towards the glass. Stay out until impact, then hold E. Returning too soon costs a wound. Switching pillars or waiting outside the ordinary ring for a blow breaks the pattern.

The room keeps at most 24 positions in memory and takes no screenshots or video of your play. Restarting clears the trail.

Both deliveries link to the extraction in this attempt’s in-memory Ledger. A retry clears the attempt. Two strikes end the attempt. Esc pauses, R restarts and Q quits when paused or finished. M toggles sound.

## Run from the repository root

Use Godot 4.7.2 and an isolated user data directory. Keep both flags. The Field Trial Linux and Field Trial Windows presets launch the room without flags. The original After Hours presets still select the illustrated story.

```sh
godot --headless --path godot --import
godot --path godot res://shift/field_trial.tscn -- --after-hours --ledger-test
```

## Replay

This is an offline scripted input benchmark. It reads results for assertions. It never sets position, state, RNG or winning inputs from live answers. The normal route loses, retries, hides behind the left column, extracts and exits. The appeal route rings the bell. Late pauses and misses the gate, clearance stops under it, and restart checks the new attempt. Other routes change or omit combat inputs. No human playtest or performance claim follows from a replay.

```sh
for route in normal release turn pause miss range appeal late clearance restart; do
  godot --headless --fixed-fps 20 --path godot --script res://shift/checks/field_route.gd -- --after-hours --ledger-test "--$route" || exit 1
done
godot --write-movie /tmp/appeal.avi --fixed-fps 20 --path godot --script res://shift/checks/field_route.gd -- --after-hours --ledger-test --appeal
```

The eight echo routes use the same isolation flags and fixed frame rate. The bait route makes an approach that would take a hit during a normal sweep. It then steals the directive, rings the bell and escapes. Other routes stay, step back into the marked circle, swap pillars, retreat, extract early, pause or restart.

```sh
for route in bait stay return swap outside early break reset; do
  godot --headless --fixed-fps 20 --path godot --script res://shift/checks/echo_route.gd -- --after-hours --ledger-test "--$route" || exit 1
done
godot --write-movie /tmp/echo.avi --fixed-fps 20 --path godot --script res://shift/checks/echo_route.gd -- --after-hours --ledger-test --bait
```

The vault uses the city illustration as a material behind wet glass and inside the orb. See CREDITS.txt for the hand, typeface and engine.

To test shutdown with a display, run the command below and repeat it with `--window-close` after the other user flags. Expect “Exit requested”, exit 0 and no leaked audio objects in the log.

```sh
godot --path godot --fixed-fps 20 --audio-driver Dummy --verbose --script res://shift/checks/field_exit.gd -- --after-hours --ledger-test
```
