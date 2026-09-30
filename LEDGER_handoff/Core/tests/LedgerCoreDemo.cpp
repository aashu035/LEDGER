#include "LedgerCore/LedgerStore.h"
#include "LedgerCore/Projection.h"
#include <chrono>
#include <filesystem>
#include <iostream>

using namespace ledger;

int main() {
    const auto path = std::filesystem::temp_directory_path() / ("ledger_m1_demo_" + std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()) + ".ndjson");
    LedgerStore store(path);
    NpcProjection projection(MakeDahlBaseline());

    MemoryEvent e;
    e.event_id = "demo-extract-001";
    e.timestamp = "demo";
    e.target_id = "npc.dahl_merchant";
    e.memory_tag = "grief.wife_death";
    e.weight_tier = "core";
    e.action = MemoryAction::Extracted;
    e.district = "assessors_quarter";

    store.Append(e);
    projection.Apply(e);

    std::cout << "Event count: " << store.Size() << "\n";
    std::cout << "Dahl dialogue_state: " << projection.State().dialogue_state << "\n";
    std::cout << "grief_errand available: " << (projection.State().available_quests.contains("grief_errand") ? "yes" : "no") << "\n";

    std::filesystem::remove(path);
    return 0;
}
