#pragma once

#include "Core/Common/Types.hpp"
#include <functional>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

class NPC;

class WorldState {
public:
    WorldState() = default;

    void Set(const std::string& key, int value);
    void SetBool(const std::string& key, bool value);
    int Get(const std::string& key, int defaultValue = 0) const;
    bool GetBool(const std::string& key, bool defaultValue = false) const;
    bool Has(const std::string& key) const;

    bool MeetsRequirements(const WorldState& requirements) const;
    void ApplyEffects(const WorldState& effects);

    // Heuristic: count number of unmatched goal requirements
    int HeuristicDistanceTo(const WorldState& goal) const;

    bool operator==(const WorldState& other) const;
    bool operator!=(const WorldState& other) const { return !(*this == other); }

    std::string ToString() const;

private:
    std::unordered_map<std::string, int> m_values;
};

struct GOAPAction {
    std::string name;
    float cost{1.0f};
    WorldState preconditions;
    WorldState effects;
    LocationId targetLocation;

    std::function<bool(const NPC&)> proceduralCheck{nullptr};

    bool CanExecute(const WorldState& state, const NPC& npc) const {
        if (!state.MeetsRequirements(preconditions)) {
            return false;
        }
        if (proceduralCheck && !proceduralCheck(npc)) {
            return false;
        }
        return true;
    }
};

class GOAPPlanner {
public:
    GOAPPlanner() = default;

    static std::vector<GOAPAction> Plan(
        const NPC& npc,
        const WorldState& startState,
        const WorldState& goalState,
        const std::vector<GOAPAction>& actionPool
    );

    // Standard action registry factory
    static std::vector<GOAPAction> CreateStandardActionPool();
};

} // namespace LivingRealms
