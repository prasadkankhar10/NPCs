#include "Core/Memory/Memory.hpp"
#include <algorithm>
#include <cmath>

namespace LivingRealms {

float EpisodicEvent::CalculateRetention(SimTick currentTick) const {
    if (currentTick <= timestamp) return confidence;
    SimTick ageMinutes = currentTick - timestamp;
    float ageDays = static_cast<float>(ageMinutes) / 1440.0f;

    // Ebbinghaus forgetting curve modified by emotional impact and importance
    float decayFactor = 0.05f / (importance + 0.1f);
    float retention = std::exp(-decayFactor * ageDays);
    return std::clamp(retention * confidence, 0.05f, 1.0f);
}

MemoryBank::MemoryBank(NPCId ownerId)
    : m_ownerId(ownerId) {}

void MemoryBank::RecordEvent(const EpisodicEvent& event) {
    EpisodicEvent e = event;
    if (e.eventId == 0) {
        e.eventId = m_nextEventId++;
    }
    m_memories.push_back(e);
}

void MemoryBank::RecordSimpleEvent(const std::string& type, NPCId otherActor, const LocationId& loc,
                                   float importance, float emotionalImpact, const std::string& desc, SimTick tick) {
    EpisodicEvent e;
    e.eventId = m_nextEventId++;
    e.eventType = type;
    e.timestamp = tick;
    e.primaryActorId = m_ownerId;
    e.targetActorId = otherActor;
    e.locationId = loc;
    e.importance = std::clamp(importance, 0.0f, 1.0f);
    e.emotionalImpact = std::clamp(emotionalImpact, -1.0f, 1.0f);
    e.confidence = 1.0f; // Direct eyewitness observation
    e.description = desc;
    m_memories.push_back(e);
}

struct MemoryScoreCandidate {
    const EpisodicEvent* event;
    float totalScore;
};

std::vector<EpisodicEvent> MemoryBank::RetrieveRelevantMemories(
    const std::string& eventTypeFilter,
    NPCId relatedActorFilter,
    SimTick currentTick,
    size_t maxCount
) const {
    std::vector<MemoryScoreCandidate> scored;
    scored.reserve(m_memories.size());

    for (const auto& mem : m_memories) {
        float relevance = 0.0f;
        if (!eventTypeFilter.empty() && mem.eventType == eventTypeFilter) {
            relevance += 0.5f;
        }
        if (relatedActorFilter != 0 && (mem.targetActorId == relatedActorFilter || mem.primaryActorId == relatedActorFilter)) {
            relevance += 0.5f;
        }

        // Even with no filter match, general salience score applies
        float retention = mem.CalculateRetention(currentTick);
        float score = (mem.importance * 0.35f) + (retention * 0.35f) + (relevance * 0.30f);

        scored.push_back({&mem, score});
    }

    // Sort descending by score
    std::sort(scored.begin(), scored.end(), [](const MemoryScoreCandidate& a, const MemoryScoreCandidate& b) {
        return a.totalScore > b.totalScore;
    });

    std::vector<EpisodicEvent> results;
    size_t count = std::min(maxCount, scored.size());
    for (size_t i = 0; i < count; ++i) {
        results.push_back(*scored[i].event);
    }
    return results;
}

void MemoryBank::ConsolidateMemories(SimTick currentTick) {
    // Prune trivial memories (importance < 0.2) older than 14 simulated days (20,160 minutes)
    SimTick fourteenDays = 14 * 1440;

    m_memories.erase(
        std::remove_if(m_memories.begin(), m_memories.end(), [currentTick, fourteenDays](const EpisodicEvent& e) {
            return (currentTick > e.timestamp + fourteenDays) && (e.importance < 0.25f);
        }),
        m_memories.end()
    );
}

} // namespace LivingRealms
