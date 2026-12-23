# Assessment economy prototype

A standalone Godot sandbox for the economic-pressure beat. It contains no autoloads and does not open the main game's save.

## Launch

Open `godot/prototypes/assessment_economy/project.godot` as its own Godot project and press Play. The default scene is now the interactive 3D Assessment Chamber.

Controls: **WASD** move, **mouse** look, **E** interact, **Shift** sprint, **Esc** release/capture cursor, **R** reset the sandbox.

## Play flow

1. Walk to the consenting assessment subject and press **E** to extract the surrendered core memory. Imara's articulated hand performs a reach, grasp and pull gesture.
2. Carry the memory to the brass counter and press **E** to deposit it for **12 prototype marks**.
3. Return to the counter and press **E** to settle the **6-mark prototype account**.
4. Choose one path:
   - buy a **4-mark capacity service**, ending with 2 marks and 2 capacity slots; or
   - hold all 6 marks in reserve without unlocking a buy-back.

All prices are demo tuning only, not canonical prices.

## Canon alignment

This chamber represents the clean, consenting tutorial extraction. The canonical Dahl wife-grief beat belongs at the Ledger Row / Memory Exchange boundary, changes his projected state and removes the Grief Errand. Dahl's eventual buy-back is only possible later through the wealthy-patron sidequest. This prototype does not implement either story-state transition or grant buy-back access.

All currency values in this sandbox (12-mark deposit, 6-mark account, 4-mark capacity service) are experimental tuning only. No canonical buy-back price is asserted.

## Alternate UI sandbox

`assessment_economy_demo.tscn` is a compact transaction-panel version of the same model. It remains available for focused UI review.

## Safety boundaries

- `assessment_economy.gd` is process-local: no file access, persistence, or calls to the main game's autoload.
- The consenting assessment-memory extraction and deposit are simulated inside this standalone sandbox. They do not write a real MemoryEvent or save. Dahl's wife-grief extraction is a separate Ledger Row / Memory Exchange story beat and is not represented here.
- Receipts disappear when the sandbox process ends or the Reset key is pressed.
- The reserve choice only holds marks in this demo. It does not unlock a buy-back or define a price. The canonical Dahl wife-grief buy-back remains gated behind the wealthy-patron sidequest.
- The procedural hand has articulated pivots and keyframed gesture timing. It is not a mocap retarget and is not yet attached to a final Imara skeleton.
- The room uses rounded meshes and a circular stone layout rather than a blockout of box primitives. The floor, assessment subject, counter and pillar shafts have collision; the headless scene check verifies their collision shapes.

## Checks

- The main project protected test runner includes 18 assessment economy model tests (146 minimum total).
- `demo_selfcheck.gd` checks the alternate UI.
- `chamber_selfcheck.gd` checks the 3D scene, hand actions, account flow, both choices, and interrupted-reset handling.
- GitHub Actions runs all three checks using Godot 4.7.2.
