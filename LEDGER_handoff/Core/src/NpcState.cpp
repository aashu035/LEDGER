#include "LedgerCore/NpcState.h"

namespace ledger {

NpcState MakeDahlBaseline() {
    NpcState state;
    state.npc_id = "npc.dahl_merchant";
    state.dialogue_state = "default";
    state.available_quests.insert("grief_errand");
    return state;
}

} // namespace ledger
