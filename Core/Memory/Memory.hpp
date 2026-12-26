#pragma once

#include "Core/Common/Types.hpp"
#include <string>
#include <vector>

namespace LivingRealms {

struct EpisodicEvent {
    uint64_t eventId{0};
    std::string eventType;
    SimTick timestamp{0};
    NPCId primaryActorId{0};
    NPCId targetActorId{0};
    LocationId locationId;

    float importance{0.5f};      // 0.0 (trivial) to 1.0 (life-defining)
    float emotionalImpact{0.0f}; // -1.0 (traumatic/grievance) to +1.0 (profoundly positive)
    float confidence{1.0f};      // 0.0 to 1.0 (direct observation = 1.0)
    std::string description;

    // Recency decay calculation: memory decays logarithmically over sim days
    float CalculateRetention(SimTick currentTick) const;
};

class MemoryBank {
public:
    explicit MemoryBank(NPCId ownerId);

    void RecordEvent(const EpisodicEvent& event);
    void RecordSimpleEvent(const std::string& type, NPCId otherActor, const LocationId& loc,
                          float importance, float emotionalImpact, const std::string& desc, SimTick tick);

    // Query memories ordered by relevance & recency
    std::vector<EpisodicEvent> RetrieveRelevantMemories(
        const std::string& eventTypeFilter,
        NPCId relatedActorFilter,
        SimTick currentTick,
        size_t maxCount = 5
    ) const;

    // Memory consolidation: prunes trivial memories older than 14 days, consolidates major events
    void ConsolidateMemories(SimTick currentTick);

    const std::vector<EpisodicEvent>& GetAllMemories() const { return m_memories; }
    size_t GetMemoryCount() const { return m_memories.size(); }

private:
    NPCId m_ownerId{0};
    std::vector<EpisodicEvent> m_memories;
    uint64_t m_nextEventId{1};
};

} // namespace LivingRealms
