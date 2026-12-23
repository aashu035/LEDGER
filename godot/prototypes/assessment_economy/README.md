# Assessment economy prototype

A standalone Godot sandbox for the economic-pressure beat. It contains no autoloads and does not open the main game's save.

## Launch

Open `godot/prototypes/assessment_economy/project.godot` as its own Godot project and press Play. The default scene is now the interactive 3D Assessment Chamber.

Controls: **WASD** move, **mouse** look, **E** interact, **Shift** sprint, **Esc** release/capture cursor, **R** reset the sandbox.

## Play flow

1. Walk to Dahl and press **E** to extract his core memory. Imara's articulated hand performs a reach, grasp and pull gesture.
2. Carry the memory to the brass counter and press **E** to deposit it for **12 prototype marks**.
3. Return to the counter and press **E** to settle the **6-mark prototype account**.
4. Choose one path:
   - buy a **4-mark capacity service**, ending with 2 marks and 2 capacity slots; or
   - keep all 6 marks toward a **36-mark prototype buy-back**, with 30 still needed.

All prices are demo tuning only, not canonical prices.

## Alternate UI sandbox

`assessment_economy_demo.tscn` is a compact transaction-panel version of the same model. It remains available for focused UI review.

## Safety boundaries

- `assessment_economy.gd` is process-local: no file access, persistence, or calls to the main game's autoload.
- The extraction and deposit are simulated inside this standalone sandbox. They do not write a real memory event or save.
- Receipts disappear when the sandbox process ends or the Reset key is pressed.
- The buy-back is not executed; the savings path only shows progress and shortfall.
- The procedural hand has articulated pivots and keyframed gesture timing. It is not a mocap retarget and is not yet attached to a final Imara skeleton.
- The room uses rounded meshes and a circular stone layout rather than a blockout of box primitives.

## Checks

- The main project protected test runner includes 18 assessment economy model tests (146 minimum total).
- `demo_selfcheck.gd` checks the alternate UI.
- `chamber_selfcheck.gd` checks the 3D scene, hand actions, account flow, both choices, and interrupted-reset handling.
- GitHub Actions runs all three checks using Godot 4.7.2.
