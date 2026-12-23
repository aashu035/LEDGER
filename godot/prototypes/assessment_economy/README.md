# Assessment economy prototype

This is a small, in-memory systems slice for the agreed economic-pressure beat.

## Demo flow

1. After a successful extraction of Dahl's `grief.wife_death` core memory, pass its event ID to `deposit_dahl_core_memory()`.
2. The receipt credits **12 prototype marks**.
3. The player must settle a **6-mark prototype account**.
4. The remaining 6 marks create one mutually exclusive choice:
   - buy a **4-mark capacity service**, ending with 2 marks and 2 capacity slots; or
   - keep all 6 marks toward a **36-mark prototype buy-back**, with 30 still needed.

These values are demo tuning only. They are not canon prices.

## Boundaries

- This class does not read or write files.
- It does not call `LedgerService`, alter the append-only event log, or change NPC projections.
- The caller must only credit a real extraction after `LedgerService.extract()` returned success. This module checks the event-ID shape, not the save log.
- Transaction receipts exist only in memory and disappear when the demo run ends.
- A buy-back is not performed by this slice. The savings path shows the progress and shortfall only.

The next integration step is a UI/interaction scene that calls this model and reads `snapshot()`. Do not wire it to persistent currency or the real buy-back API without an approved save/economy design.
