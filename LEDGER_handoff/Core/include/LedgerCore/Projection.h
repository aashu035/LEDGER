#pragma once

#include "LedgerCore/MemoryEvent.h"
#include "LedgerCore/NpcState.h"

namespace ledger {

class NpcProjection {
public:
    explicit NpcProjection(NpcState initial);
    void Apply(const MemoryEvent& event);
    [[nodiscard]] const NpcState& State() const noexcept { return state_; }

private:
    NpcState state_;
};

} // namespace ledger
