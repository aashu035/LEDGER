#pragma once

#include "LedgerCore/MemoryEvent.h"

#include <filesystem>
#include <vector>

namespace ledger {

class LedgerStore {
public:
    explicit LedgerStore(std::filesystem::path path);

    bool Append(const MemoryEvent& event);
    [[nodiscard]] std::vector<MemoryEvent> ReadAll() const;
    [[nodiscard]] std::size_t Size() const;
    [[nodiscard]] const std::filesystem::path& Path() const noexcept { return path_; }

private:
    std::filesystem::path path_;
};

} // namespace ledger
