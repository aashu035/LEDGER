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
