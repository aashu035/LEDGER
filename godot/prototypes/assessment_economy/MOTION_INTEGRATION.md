# Assessment Chamber — motion integration note

## Locomotion basis

The first-person chamber controller reuses the already measured game-control targets in `godot/docs/MOTION_REFERENCE.md`:

| Controller value | Adopted setting | Existing reference |
|---|---:|---|
| Walk speed | 1.65 m/s | CMU Subject 2, Trial 2 walk: about 1.63 m/s average |
| Sprint ceiling | 4.55 m/s | CMU Subject 127, Trial 4 walk-to-run endpoint |
| Ground acceleration | 3.5 m/s² | Chosen below the measured walk-to-run ramp to avoid snapping to speed |
| Ground braking | 3.0 m/s² | Keeps some travel after releasing movement rather than stopping instantly |

These are measured/selected game-control targets, not universal human movement limits.

Source motion videos already catalogued in the project:

- [CMU Subject 2, Trial 2 — walk](https://mocap.cs.cmu.edu/subjects/02/02_02.mpg)
- [CMU Subject 2, Trial 3 — jog](https://mocap.cs.cmu.edu/subjects/02/02_03.mpg)
- [CMU Subject 2, Trial 4 — jump and balance](https://mocap.cs.cmu.edu/subjects/02/02_04.mpg)
- [CMU Subject 16, Trial 5 — forward jump](https://mocap.cs.cmu.edu/subjects/16/16_05.mpg)
- [CMU Subject 16, Trial 8 — run and quick stop](https://mocap.cs.cmu.edu/subjects/16/16_08.mpg)
- [CMU Subject 127, Trial 23 — dive, roll and recover](https://mocap.cs.cmu.edu/subjects/127/127_23.avi)

The chamber currently implements grounded CharacterBody3D movement. Its floor, assessment subject, brass counter and pillar shafts have static collision bodies; the scene smoke test verifies their collision shapes and the player's environment collision mask. Its current slice does not yet include a skinned Imara body, AnimationTree, foot IK, a jump action, a roll action, or a final motion-capture retarget.

## Hand interaction

`memory_hand_rig.gd` builds a visible first-person arm with a forearm, wrist, palm, four articulated finger chains and a thumb. Each phalanx has its own pivot; the memory orb is attached to the palm only after the grasp phase.

| Gesture | Keyframe sequence | Approximate duration |
|---|---|---:|
| Extract | reach → touch → grasp → pull → recover | 1.94 s |
| Deposit | position → release → remove orb → retract | 1.24 s |

These hand gestures are procedural keyframed motions, not CMU hand mocap. The pivot hierarchy is deliberately replaceable: once Imara's approved rig exists, the same gesture phases can be retargeted to its arm/hand skeleton rather than treating this prototype geometry as final character art.

## Review requirements

- Check the hand remains in frame at the camera's near-plane/FOV extremes.
- Interrupt extraction and deposit during every phase, reset, and confirm no stale completion callback can change the economy.
- Verify orb visibility and phase state agree after retries and resets.
- Test interaction at the radius boundary and while moving; no extraction/deposit may occur out of range.
- Verify the assessment subject, counter and pillar collision shapes block player movement.
- A later final-character pass must use a skinned Imara rig and verify wrist/finger joint limits to prevent mesh collapse.
