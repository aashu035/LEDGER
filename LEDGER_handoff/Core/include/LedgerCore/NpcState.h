#pragma once

#include <set>
#include <string>

namespace ledger {

struct NpcState {
    std::string npc_id;
    std::set<std::string> active_extracted_tags;
    std::set<std::string> restored_tags;
    double mood_modifier = 0.0;
    std::string dialogue_state = "default";
    std::set<std::string> available_quests;
};

NpcState MakeDahlBaseline();

} // namespace ledger
