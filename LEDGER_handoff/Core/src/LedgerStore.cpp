#include "LedgerCore/LedgerStore.h"

#include <fstream>

namespace ledger {

LedgerStore::LedgerStore(std::filesystem::path path) : path_(std::move(path)) {}

bool LedgerStore::Append(const MemoryEvent& event) {
    std::error_code ec;
    if (path_.has_parent_path()) {
        std::filesystem::create_directories(path_.parent_path(), ec);
        if (ec) return false;
    }

    std::ofstream out(path_, std::ios::app);
    if (!out) return false;
    out << event.ToJsonLine() << '\n';
    return static_cast<bool>(out);
}

std::vector<MemoryEvent> LedgerStore::ReadAll() const {
    std::vector<MemoryEvent> events;
    std::ifstream in(path_);
    if (!in) return events;

    std::string line;
    while (std::getline(in, line)) {
        if (line.empty()) continue;
        const auto parsed = MemoryEvent::FromJsonLine(line);
        if (parsed) events.push_back(*parsed);
    }
    return events;
}

std::size_t LedgerStore::Size() const {
    std::error_code ec;
    if (!std::filesystem::exists(path_, ec)) return 0;
    return ReadAll().size();
}

} // namespace ledger
