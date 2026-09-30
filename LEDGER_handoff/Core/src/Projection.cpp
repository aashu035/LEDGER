#include "LedgerCore/Projection.h"

#include <utility>

namespace ledger {

NpcProjection::NpcProjection(NpcState initial) : state_(std::move(initial)) {}

void NpcProjection::Apply(const MemoryEvent& event) {
    if (event.target_id != state_.npc_id) return;

    switch (event.action) {
        case MemoryAction::Extracted:
            state_.active_extracted_tags.insert(event.memory_tag);
            if (event.target_id == "npc.dahl_merchant" && event.memory_tag == "grief.wife_death") {
                state_.mood_modifier = -0.4;
                state_.dialogue_state = "cold_efficient";
                state_.available_quests.erase("grief_errand");
            }
            break;

        case MemoryAction::BoughtBack:
            state_.active_extracted_tags.erase(event.memory_tag);
            state_.restored_tags.insert(event.memory_tag);
            if (event.target_id == "npc.dahl_merchant" && event.memory_tag == "grief.wife_death") {
                state_.dialogue_state = "restored_but_changed";
            }
            break;

        case MemoryAction::Deposited:
        case MemoryAction::Stolen:
            break;
    }
}

} // namespace ledger
