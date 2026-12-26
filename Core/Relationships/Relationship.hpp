#pragma once

#include "Core/Common/Types.hpp"
#include <algorithm>
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

struct Relationship {
    NPCId targetNPCId{0};
    float trust{0.5f};      // 0.0 (distrust) to 1.0 (absolute trust)
    float friendship{0.5f}; // 0.0 (animosity) to 1.0 (beloved companion)
    float fear{0.1f};       // 0.0 (no fear) to 1.0 (terrified)
    float respect{0.5f};    // 0.0 (contempt) to 1.0 (deep reverence)

    Relationship() = default;
    explicit Relationship(NPCId target, float tr = 0.5f, float fr = 0.5f, float fe = 0.1f, float re = 0.5f)
        : targetNPCId(target), trust(tr), friendship(fr), fear(fe), respect(re) {
        Clamp();
    }

    void Modify(float deltaTrust, float deltaFriendship, float deltaFear, float deltaRespect) {
        trust += deltaTrust;
        friendship += deltaFriendship;
        fear += deltaFear;
        respect += deltaRespect;
        Clamp();
    }

    void Clamp() {
        trust = std::clamp(trust, 0.0f, 1.0f);
        friendship = std::clamp(friendship, 0.0f, 1.0f);
        fear = std::clamp(fear, 0.0f, 1.0f);
        respect = std::clamp(respect, 0.0f, 1.0f);
    }
};

struct GossipPiece {
    uint64_t gossipId{0};
    NPCId originNPCId{0};
    NPCId subjectNPCId{0};
    std::string eventDescription;
    SimTick timestamp{0};
    float confidence{1.0f}; // 1.0 (eyewitness) down to 0.1 (hazy rumor)
    int hopCount{0};        // increases with every retell
};

class RelationshipManager {
public:
    explicit RelationshipManager(NPCId ownerId);

    Relationship& GetRelationship(NPCId targetId);
    const Relationship* FindRelationship(NPCId targetId) const;
    void SetRelationship(const Relationship& rel);

    void RecordInteraction(NPCId targetId, const std::string& interactionType);

    // Gossip Bank
    void AddGossip(const GossipPiece& gossip);
    const std::vector<GossipPiece>& GetGossipKnown() const { return m_gossipKnown; }
    void ShareGossipWith(RelationshipManager& listener, SimTick tick);

    std::vector<Relationship> GetAllRelationships() const;

private:
    NPCId m_ownerId{0};
    std::unordered_map<NPCId, Relationship> m_relationships;
    std::vector<GossipPiece> m_gossipKnown;
    uint64_t m_nextGossipId{1};
};

} // namespace LivingRealms
