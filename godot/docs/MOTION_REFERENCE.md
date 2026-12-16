# Ledger — movement reference and controller notes

## Reference material reviewed

The locomotion update was informed by downloadable motion-capture examples from Carnegie Mellon University's Graphics Lab Motion Capture Database and its rendered-movie page. The reference clips were downloaded locally for frame-by-frame timing review and packaged separately for development reference.

| Clip | Observed action | Applied movement lesson |
|---|---|---|
| `16_11.mpg` — Subject 16, Trial 11 | Walk with a left veer | Turn and lateral corrections should retain a short acceleration ramp instead of snapping velocity instantly. |
| `ClownAcrobat2Trial55mpeg4.mov` | Forward jump and fall | Treat take-off, rising, apex, descent and landing as separate phases. |
| `ClownAcrobat2Trial59mpeg4.mov` | Slip on an oil slick | A traction-loss action should retain momentum and bleed speed through friction, rather than stopping immediately. |
| `SamuraiAcrobat1Trial23mpeg4.mov` | Moving around | Keep camera and body response subtle during ordinary movement; do not use a constant large shake. |

CMU source pages:
- https://mocap.cs.cmu.edu/
- https://mocap.cs.cmu.edu/search.php?subjectnumber=16&trinum=11
- https://mocap.cs.cmu.edu/movies.php

CMU's home page describes the motion dataset as free for all uses and says the data may be included in commercial products but not resold directly as data. The downloaded clips are for controller study and are not packaged as runtime game assets.

A second implementation reference was GDQuest's Godot 4 character-controller tutorial and its downloadable demo project. Its code is MIT-licensed; the demo's game assets are CC BY-NC-SA, so those assets were not copied into Ledger. The useful controller ideas were camera-relative movement, acceleration, a ballistic jump impulse, and separate jump/fall states.

Reference: https://www.gdquest.com/library/character_movement_3d_platformer/

## Physics model now used by Ledger

The player remains a `CharacterBody3D`, rather than becoming a free `RigidBody3D`. This is deliberate for an input-driven first-person action character: Godot's `CharacterBody3D` supplies grounded wall/floor/slope collision handling, while the controller computes physically scaled velocity. Rigid-body props receive impulses when the player collides with them.

- Gravity comes from the project physics setting (metres per second squared).
- Jump velocity is calculated from the requested jump height using `v = sqrt(2gh)`.
- Held, released and falling jump phases use different gravity multipliers.
- Ground acceleration, ground braking, air control and air drag are separate.
- Jump buffering and coyote time make input tolerant without changing the ballistic arc.
- Crouch changes the capsule height and eye height. A ceiling-clearance test prevents standing up into geometry.
- Sprint + crouch initiates a momentum-preserving slide; slide friction reduces speed over time.
- Landing uses a damped camera spring. Sprint/dash changes FOV slightly; ordinary footsteps use a restrained head-bob.
- Collision response gives rigid props a small central impulse; Echo Step remains a short, collision-respecting burst.

The helper functions that define these rules are covered by `tests/test_player_physics.gd`. The controller's runtime still needs a full interactive playtest in the Godot editor to tune feel against the actual scene.


## Additional downloaded reference clips reviewed

These CMU samples were downloaded and inspected as frame sequences during the controller review. They are source footage only; none is a runtime game asset.

| Sample | Motion recorded | What the frames show |
|---|---|---|
| [Subject 2, Trial 2 — walk](https://mocap.cs.cmu.edu/subjects/02/02_02.mpg) | Walking | Alternating support and swing legs, opposite arm swing, modest vertical motion. |
| [Subject 2, Trial 3 — run/jog](https://mocap.cs.cmu.edu/subjects/02/02_03.mpg) | Run/jog | More forward pitch and stronger arm drive than walking; stride has a flight phase. |
| [Subject 2, Trial 4 — jump/balance](https://mocap.cs.cmu.edu/subjects/02/02_04.mpg) | Vertical jump and balance recovery | Load through hip/knee flexion, take-off, air phase, then balance recovery. |
| [Subject 16, Trial 5 — forward jump](https://mocap.cs.cmu.edu/subjects/16/16_05.mpg) | Forward jump | The trajectory carries forward; landing needs a bent-knee absorption rather than a vertical snap. |
| [Subject 16, Trial 8 — run/jog, sudden stop](https://mocap.cs.cmu.edu/subjects/16/16_08.mpg) | Sudden stop | Strides shorten and the torso counter-leans as momentum is absorbed. Horizontal velocity must decay over time. |
| [Subject 127, Trial 23 — run/dive/roll/run](https://mocap.cs.cmu.edu/subjects/127/127_23.avi) | Dive, shoulder roll, recovery | Lower the centre of mass, tuck through the roll, plant and recover before accelerating again. |
| [Subject 127, Trial 29 — run/duck underneath](https://mocap.cs.cmu.edu/subjects/127/127_29.avi) | Duck-under | The torso drops and folds while the run continues; this is not just a camera-height change. |
| [Subject 127, Trial 13 — run side-step](https://mocap.cs.cmu.edu/subjects/127/127_13.avi) | Side-step | A lateral push and weight transfer; avoid instant 90-degree velocity changes. |
| [Subject 139, Trial 16 — get up from ground](https://mocap.cs.cmu.edu/subjects/139/139_16.avi) | Ground recovery | Support through an arm and leg, raise the hips, then bring the torso upright. |

The CMU subject indexes identify the trials and their action labels: [Subject 2](https://mocap.cs.cmu.edu/search.php?subjectnumber=2), [Subject 16](https://mocap.cs.cmu.edu/search.php?subjectnumber=16), [Subject 127](https://mocap.cs.cmu.edu/search.php?subjectnumber=127), and [Subject 139](https://mocap.cs.cmu.edu/search.php?subjectnumber=139).

## Humanoid animation library inspected

I also downloaded the [KinemIQ CC0 GLB pack](https://github.com/Kinemiq/free-game-animations/releases/tag/v1.0) for rig/clip compatibility review. It contains a 66-bone humanoid mannequin and separate GLB clips for walk, jog, sprint, jump take-off, air, landing, crouched walk, dodge roll and getting up. Its README declares CC0 1.0. The clip set is suitable as a retargeting/test source.

**Important integration limit:** godot/scenes/player.tscn currently uses a capsule mesh and capsule collision shape. It has no Skeleton3D, skinned Imara mesh or AnimationTree. The new controller can make the physical body/camera respond, but it cannot yet play a real humanoid walk/run/jump/roll animation. Do not replace Imara with the generic mannequin as final art. Retarget the CC0 clips only to an approved Imara rig, or keep the mannequin in a separate test scene.
