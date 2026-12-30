# LEDGER · The Appeal

In the City of Arrears, a memory can pay a debt. Imara has taken a mechanical bailiff’s last order. She can file it quietly or use it to ring the ward’s appeal bell. Either way she needs to get past the gate.

**Playable on this branch** · A first-person vault encounter in Godot 4.7.2. The proposed campaign surrounds this encounter in job 06. The vault keeps its own history in memory and clears it on restart.

[Play and replay the encounter](godot/shift/FIELD-TRIAL.md) · [Read the campaign](research/the-appeal/Hours.md) · [Review the changes](stitch/README.md)

## Reckoning

Three clockwork birds guard the bailiff’s glass. Shoot a bird three times or catch its bolt and turn it back. Break all three seals, then step into the swing. Only a counter in the open gives you the 2.3 seconds to pull the directive free.

## Make the bailiff miss in practice

Hide behind the same pillar for two strikes. Let the recovery window close. The bailiff replays your steps and attacks your last hiding place. When the pillar lights up, leave the small dial. For that blow you can stand in the open. Step back into the dial and the pillar will not protect you.

![Three matched pairs of play frames. The revised pillar warns the player, a dial marks the old position and the player escapes a hit.](research/the-appeal/echo-comparison.jpg)

*Same scripted inputs with sound muted.* On the left, the earlier build at 9b5b680 wounds Imara in the open. On the right, the new cast misses her at the same coordinates. The [eight input routes](godot/shift/FIELD-TRIAL.md#replay) include standing still, returning to danger and breaking the pattern.

## Inside the vault

![Three matched camera views. Left shows the original hall, bailiff and gate. Right shows the new lighting, articulated mask and appeal bell.](research/the-appeal/vault-comparison.jpg)

*Original on the left, updated on the right.* These are staged Godot renders. The [replay instructions](godot/shift/FIELD-TRIAL.md#replay) reproduce a loss, a retry, a successful extraction and an escape using scripted player inputs.

## Run from source

Install Godot 4.7.2 and run these commands from the repository root with an isolated user data directory. The default editor scene opens the district. Use the explicit scene and both flags below for the vault.

```sh
godot --headless --path godot --import
godot --path godot res://shift/reckoning.tscn -- --after-hours --ledger-test
```

Move with **WASD**, look with the **mouse** and sprint with **Shift**. Fire with **left click**, face incoming bolts and tap **right click** to reflect. Parry the bailiff or dash through impact with **Space**. Aim at the glass and hold **E**. Press **Esc** then **F2** for the original practice room. Aim at either socket to preview its consequence. Press **E** to commit. **Esc** pauses the game.

## Explore the proposed case

Open [index.html](research/the-appeal/index.html) locally with [reading.js](research/the-appeal/reading.js) beside it. The reader lets you change witness testimony, custody of the roll and the handling of the evidence. It computes one of four mornings without touching a game save.

- [The Hours We Owe](research/the-appeal/Hours.md) contains nine main jobs and five optional encounters.
- [The review workflow](.github/workflows/ledger-review.yml) checks gameplay routes and captures paired views on relevant branch pushes. Inspect the images to judge the result.
- [Credits and licences](godot/shift/CREDITS.txt) cover the artwork, hand, typeface and engine.
