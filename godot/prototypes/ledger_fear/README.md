# LEDGER: The Open Account

A standalone Godot 4.7 first-person horror prototype. The player repossesses one memory in a dark assessment chamber, then has to get past the Auditor that heard the extraction.

## Run

Open this folder's `project.godot` in Godot 4.7.2 and run the project. It has its own user-data directory and no `LedgerService` autoload. The event ledger exists only in memory; this prototype never opens LEDGER's save.

## Controls

- **WASD** move, **mouse** look
- **Shift** sprint; sprint lasts 3.2 seconds and recovers while walking
- **C** crouch to make quieter footsteps
- **E** hold to extract the memory or spend it at the seal for a fast exit
- **F** hold to force the seal slowly while keeping the memory
- **Q** spend the memory at close range to stun the Auditor for 1.25 seconds
- Reach the open gate to escape. Two hits end the run.
- **Esc** release the mouse; click to capture it again. **R** restarts after an ending.

The gold memory lamp helps the player see. The Auditor sees farther while it is lit. The Auditor investigates sound, pursues only with line of sight, searches the last place it saw or heard the player, and telegraphs an attack before it can connect.

The Dahl and Auditor cutouts are rendered as in-game `Sprite3D` billboards in a procedural stone archive. The soundscape is synthesized at runtime; no external audio files are needed.
