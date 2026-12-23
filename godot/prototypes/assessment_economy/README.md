# Assessment economy prototype

This is an isolated Godot sandbox for the economic-pressure beat.

## Run it

Open `godot/prototypes/assessment_economy/project.godot` as its own Godot project, then press **F6/F5** or use the project Play button. It has no `LedgerService` autoload and does not open the main game's save. From the repository root, the headless UI smoke command is `godot --headless --path godot/prototypes/assessment_economy --script res://demo_selfcheck.gd`.

## Demo flow

1. The first button simulates a successful extraction of Dahl's `grief.wife_death` core memory and deposits it for **12 prototype marks**.
2. Settle the **6-mark prototype account**.
3. Choose one path:
   - buy a **4-mark capacity service**, ending with 2 marks and 2 capacity slots; or
   - keep all 6 marks toward a **36-mark prototype buy-back**, with 30 still needed.

These values are demo tuning only. They are not canon prices.

## Boundaries

- `assessment_economy.gd` is process-local: no file access, persistence, or calls to the main game's autoload.
- The deposit button is explicitly a simulation. It does not extract Dahl's memory or create a real event.
- Receipts disappear when the sandbox process ends or the Reset button is used.
- The buy-back is not executed. This slice only shows savings progress and shortfall.

The model's 18 tests live in `godot/tests/test_assessment_economy.gd` and are registered in the main project's protected runner. `demo_selfcheck.gd` separately exercises the screen's buttons and both financial branches. Neither suite has been executed in this environment; a real Godot 4.7.2 run is still required.
