#pragma once

#include <optional>
#include <string>

namespace ledger {

enum class MemoryAction {
    Extracted,
    Deposited,
    BoughtBack,
    Stolen,
};

std::string ToString(MemoryAction action);
std::optional<MemoryAction> MemoryActionFromString(const std::string& value);

struct MemoryEvent {
    std::string event_id;
    std::string timestamp;
    std::string actor = "player";
    std::string target_id;
    std::string memory_tag;
    std::string weight_tier;
    MemoryAction action = MemoryAction::Extracted;
    std::string district;
    std::optional<std::string> related_event_id;

    [[nodiscard]] std::string ToJsonLine() const;
    static std::optional<MemoryEvent> FromJsonLine(const std::string& line);
};

} // namespace ledger
