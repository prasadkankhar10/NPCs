#include "Core/Relationships/Relationship.hpp"

namespace LivingRealms {

RelationshipManager::RelationshipManager(NPCId ownerId)
    : m_ownerId(ownerId) {}

Relationship& RelationshipManager::GetRelationship(NPCId targetId) {
    auto it = m_relationships.find(targetId);
    if (it == m_relationships.end()) {
        m_relationships[targetId] = Relationship(targetId);
        return m_relationships[targetId];
    }
    return it->second;
}

const Relationship* RelationshipManager::FindRelationship(NPCId targetId) const {
    auto it = m_relationships.find(targetId);
    if (it != m_relationships.end()) {
        return &it->second;
    }
    return nullptr;
}

void RelationshipManager::SetRelationship(const Relationship& rel) {
    m_relationships[rel.targetNPCId] = rel;
}

void RelationshipManager::RecordInteraction(NPCId targetId, const std::string& interactionType) {
    auto& rel = GetRelationship(targetId);

    if (interactionType == "FairTrade" || interactionType == "fair_trade") {
        rel.Modify(0.05f, 0.02f, 0.0f, 0.03f); // Increases trust and respect
    } else if (interactionType == "Gift" || interactionType == "gift") {
        rel.Modify(0.08f, 0.12f, -0.02f, 0.05f); // Increases friendship & trust
    } else if (interactionType == "Healed" || interactionType == "healed") {
        rel.Modify(0.15f, 0.10f, -0.05f, 0.15f); // Deep gratitude and respect
    } else if (interactionType == "SharedLabor" || interactionType == "shared_labor") {
        rel.Modify(0.04f, 0.06f, 0.0f, 0.06f); // Comradeship through work
    } else if (interactionType == "PatrolProtection" || interactionType == "patrol_protection") {
        rel.Modify(0.10f, 0.05f, -0.08f, 0.12f); // Sense of safety & guard respect
    } else if (interactionType == "Conflict" || interactionType == "conflict") {
        rel.Modify(-0.15f, -0.20f, 0.10f, -0.05f); // Breakdown of friendship
    } else if (interactionType == "Theft" || interactionType == "theft") {
        rel.Modify(-0.35f, -0.30f, 0.15f, -0.20f); // Severe trust loss
    }
}

void RelationshipManager::AddGossip(const GossipPiece& gossip) {
    // Avoid duplicate gossip
    for (const auto& g : m_gossipKnown) {
        if (g.originNPCId == gossip.originNPCId &&
            g.subjectNPCId == gossip.subjectNPCId &&
            g.eventDescription == gossip.eventDescription) {
            return;
        }
    }
    m_gossipKnown.push_back(gossip);
}

void RelationshipManager::ShareGossipWith(RelationshipManager& listener, SimTick tick) {
    for (const auto& g : m_gossipKnown) {
        // Only share gossip if confidence is above threshold and not too stale
        if (g.confidence > 0.3f && (tick - g.timestamp) < (7 * 1440)) { // 7 days max
            GossipPiece propagated = g;
            propagated.confidence *= 0.85f; // Confidence decays per hop
            propagated.hopCount += 1;
            listener.AddGossip(propagated);
        }
    }
}

std::vector<Relationship> RelationshipManager::GetAllRelationships() const {
    std::vector<Relationship> result;
    result.reserve(m_relationships.size());
    for (const auto& pair : m_relationships) {
        result.push_back(pair.second);
    }
    return result;
}

} // namespace LivingRealms
