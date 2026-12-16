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

- Gravity is read from `PhysicsBody3D.get_gravity()` every physics tick. This includes the world gravity and active `Area3D` gravity overrides, so jump launch speed is recalculated from the local gravity vector while preserving the same target rise.
- Jump velocity is calculated from the requested jump height using `v = sqrt(2gh)`. The controller projects the active gravity vector onto its up axis; area overrides change the launch impulse without changing the target jump height. Gravity is integrated as a vector and terminal fall speed is clamped along the up axis.
- Gravity stays constant. A short-hop is produced by cutting upward velocity once when jump is released, not by changing gravity.
- Ground acceleration, ground braking, air control and air drag are separate. Slide entry preserves the current horizontal speed and friction only removes speed.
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


## Root-motion measurements used for the controller calibration

CMU documents that its ASF/AMC root positions are captured at 120 Hz and that raw length values must be multiplied by `(1.0 / 0.45) * 2.54 / 100 = 0.056444` to convert to metres. I downloaded the corresponding ASF/AMC motion data, converted each root-position sample to metres, and measured displacement between consecutive frames.

| Reference motion | Measured from root track | Controller setting informed by it |
|---|---:|---:|
| Subject 2, Trial 2 — walk | About 1.63 m/s average | Walk speed: 1.65 m/s |
| Subject 2, Trial 3 — run/jog | About 2.59 m/s average | The walk-to-run sample below informs the 4.55 m/s upper speed; this jog sample is the intermediate running pace. |
| Subject 127, Trial 4 — walk to run | Half-second mean speed rises from near 0 to 4.55 m/s over about 3.7 s | Ground acceleration is deliberately reduced to 3.5 m/s² rather than snapping to top speed. |
| Subject 127, Trial 5 — run to quick stop | About 4.52 m/s at the start, then roughly 0.6 m/s by 1.5 s | Ground braking is 3.0 m/s², retaining momentum through the stop. |
| Subject 2, Trial 4 — jump/balance | About 0.74 m vertical root displacement | Jump target height: 0.74 m. |

These are measurements from the captured subjects, not universal human limits. The selected game speeds are rounded control targets, not claims that every real person moves at these exact values. The 4.55 m/s upper speed is the observed walk-to-run sample's endpoint, while the jog sample gives the intermediate running pace.

### Resulting movement model

- Walk 1.65 m/s; crouch 1.05 m/s; sprint 4.55 m/s.
- Ground acceleration 3.5 m/s²; braking 3.0 m/s²; air acceleration 1.5 m/s²; air drag 0.25 m/s².
- Jump rise target 0.74 m. Launch velocity is calculated as `sqrt(2 * g * h)`; gravity remains the project gravity value each physics step.
- Releasing jump early applies one velocity cut. It does not switch to a fake stronger-gravity phase.
- Slide starts at the speed the player actually has. It cannot grant a free boost at slide entry.
- Echo Step remains a deliberately supernatural burst, separate from ordinary human locomotion.

The CharacterBody3D is still code-driven. Godot does not apply gravity or friction to a CharacterBody3D automatically; this controller integrates acceleration and then calls `move_and_slide()` for floor, wall and slope collision. Rigid props can receive impulses from the player. This is the standard controllable-player trade-off, not a full ragdoll simulation. See the [Godot 4.7 CharacterBody guide](https://docs.godotengine.org/en/4.7/tutorials/physics/using_character_body_2d.html) and [CharacterBody3D class reference](https://docs.godotengine.org/en/4.7/classes/class_characterbody3d.html).

CMU measurement references: [ASF/AMC unit conversion and 120 Hz capture FAQ](https://mocap.cs.cmu.edu/faqs.php), [Subject 2 index](https://mocap.cs.cmu.edu/search.php?subjectnumber=2), and [Subject 127 index](https://mocap.cs.cmu.edu/search.php?subjectnumber=127). CMU allows use in research and commercial products, but not resale of the motion data itself. The downloaded source clips are for research only and are not runtime game assets.
