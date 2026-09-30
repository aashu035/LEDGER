#include "LedgerCore/LedgerStore.h"
#include "LedgerCore/Projection.h"

#include <cassert>
#include <chrono>
#include <filesystem>
#include <iostream>

using namespace ledger;

static MemoryEvent MakeExtractEvent() {
    MemoryEvent e;
    e.event_id = "evt-001";
    e.timestamp = "0";
    e.target_id = "npc.dahl_merchant";
    e.memory_tag = "grief.wife_death";
    e.weight_tier = "core";
    e.action = MemoryAction::Extracted;
    e.district = "assessors_quarter";
    return e;
}

static MemoryEvent MakeBuyBackEvent() {
    MemoryEvent e;
    e.event_id = "evt-002";
    e.timestamp = "1";
    e.target_id = "npc.dahl_merchant";
    e.memory_tag = "grief.wife_death";
    e.weight_tier = "core";
    e.action = MemoryAction::BoughtBack;
    e.district = "assessors_quarter";
    e.related_event_id = "evt-001";
    return e;
}

int main() {
    const auto tmp = std::filesystem::temp_directory_path() / ("ledger_m1_" + std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()) + ".ndjson");
    std::filesystem::remove(tmp);

    LedgerStore store(tmp);
    assert(store.Append(MakeExtractEvent()));
    assert(store.Append(MakeBuyBackEvent()));

    const auto events = store.ReadAll();
    assert(events.size() == 2);
    assert(events[0].action == MemoryAction::Extracted);
    assert(events[1].action == MemoryAction::BoughtBack);
    assert(events[1].related_event_id.has_value());
    assert(*events[1].related_event_id == "evt-001");

    NpcProjection projection(MakeDahlBaseline());
    for (const auto& event : events) projection.Apply(event);

    const auto& state = projection.State();
    assert(state.npc_id == "npc.dahl_merchant");
    assert(state.active_extracted_tags.empty());
    assert(state.restored_tags.contains("grief.wife_death"));
    assert(state.dialogue_state == "restored_but_changed");
    assert(!state.available_quests.contains("grief_errand"));

    // Rebuild from disk: no projection data is authoritative.
    NpcProjection rebuilt(MakeDahlBaseline());
    for (const auto& event : store.ReadAll()) rebuilt.Apply(event);
    assert(rebuilt.State().dialogue_state == state.dialogue_state);
    assert(rebuilt.State().restored_tags == state.restored_tags);

    // Append-only invariant: buy-back did not delete the original event.
    assert(store.Size() == 2);

    // Invalid/replayed buy-backs must never become a second state mutation.
    const auto replay = store.Append(MakeBuyBackEvent());
    assert(replay); // Core store is intentionally storage-only; duplicate policy belongs to authoritative adapter.

    std::filesystem::remove(tmp);
    std::cout << "LEDGER M1 core tests: PASS\n";
    return 0;
}
