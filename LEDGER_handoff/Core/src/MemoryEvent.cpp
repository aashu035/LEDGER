#include "LedgerCore/MemoryEvent.h"

#include <regex>
#include <sstream>

namespace ledger {
namespace {

std::string EscapeJson(const std::string& input) {
    std::string out;
    out.reserve(input.size() + 8);
    for (const char c : input) {
        switch (c) {
            case '\\': out += "\\\\"; break;
            case '"': out += "\\\""; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default: out += c; break;
        }
    }
    return out;
}

std::string UnescapeJson(const std::string& input) {
    std::string out;
    out.reserve(input.size());
    bool escaped = false;
    for (const char c : input) {
        if (!escaped) {
            if (c == '\\') escaped = true;
            else out += c;
            continue;
        }
        switch (c) {
            case '\\': out += '\\'; break;
            case '"': out += '"'; break;
            case 'n': out += '\n'; break;
            case 'r': out += '\r'; break;
            case 't': out += '\t'; break;
            default: out += c; break;
        }
        escaped = false;
    }
    if (escaped) out += '\\';
    return out;
}

std::optional<std::string> ReadStringField(const std::string& line, const std::string& key) {
    const std::string pattern = "\\\"" + key + "\\\"\\s*:\\s*(?:\\\"((?:\\\\.|[^\\\"])*)\\\"|null)";
    const std::regex re(pattern);
    std::smatch match;
    if (!std::regex_search(line, match, re)) return std::nullopt;
    if (match.size() < 2 || !match[1].matched) return std::string{};
    return UnescapeJson(match[1].str());
}

} // namespace

std::string ToString(const MemoryAction action) {
    switch (action) {
        case MemoryAction::Extracted: return "extracted";
        case MemoryAction::Deposited: return "deposited";
        case MemoryAction::BoughtBack: return "bought_back";
        case MemoryAction::Stolen: return "stolen";
    }
    return "extracted";
}

std::optional<MemoryAction> MemoryActionFromString(const std::string& value) {
    if (value == "extracted") return MemoryAction::Extracted;
    if (value == "deposited") return MemoryAction::Deposited;
    if (value == "bought_back") return MemoryAction::BoughtBack;
    if (value == "stolen") return MemoryAction::Stolen;
    return std::nullopt;
}

std::string MemoryEvent::ToJsonLine() const {
    std::ostringstream out;
    out << "{"
        << "\"event_id\":\"" << EscapeJson(event_id) << "\","
        << "\"timestamp\":\"" << EscapeJson(timestamp) << "\","
        << "\"actor\":\"" << EscapeJson(actor) << "\","
        << "\"target_id\":\"" << EscapeJson(target_id) << "\","
        << "\"memory_tag\":\"" << EscapeJson(memory_tag) << "\","
        << "\"weight_tier\":\"" << EscapeJson(weight_tier) << "\","
        << "\"action\":\"" << EscapeJson(ToString(action)) << "\","
        << "\"district\":\"" << EscapeJson(district) << "\","
        << "\"related_event_id\":";
    if (related_event_id.has_value()) {
        out << "\"" << EscapeJson(*related_event_id) << "\"";
    } else {
        out << "null";
    }
    out << "}";
    return out.str();
}

std::optional<MemoryEvent> MemoryEvent::FromJsonLine(const std::string& line) {
    MemoryEvent event;
    const auto eventId = ReadStringField(line, "event_id");
    const auto timestamp = ReadStringField(line, "timestamp");
    const auto actor = ReadStringField(line, "actor");
    const auto targetId = ReadStringField(line, "target_id");
    const auto memoryTag = ReadStringField(line, "memory_tag");
    const auto weightTier = ReadStringField(line, "weight_tier");
    const auto actionValue = ReadStringField(line, "action");
    const auto district = ReadStringField(line, "district");
    const auto related = ReadStringField(line, "related_event_id");

    if (!eventId || !timestamp || !actor || !targetId || !memoryTag || !weightTier || !actionValue || !district || !related) {
        return std::nullopt;
    }
    const auto action = MemoryActionFromString(*actionValue);
    if (!action) return std::nullopt;

    event.event_id = *eventId;
    event.timestamp = *timestamp;
    event.actor = *actor;
    event.target_id = *targetId;
    event.memory_tag = *memoryTag;
    event.weight_tier = *weightTier;
    event.action = *action;
    event.district = *district;
    if (related->empty()) event.related_event_id = std::nullopt;
    else event.related_event_id = *related;
    return event;
}

} // namespace ledger
