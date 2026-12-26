#include "Core/AI/GOAP.hpp"
#include "Core/NPC/NPC.hpp"
#include <algorithm>
#include <queue>
#include <sstream>

namespace LivingRealms {

void WorldState::Set(const std::string& key, int value) {
    m_values[key] = value;
}

void WorldState::SetBool(const std::string& key, bool value) {
    m_values[key] = value ? 1 : 0;
}

int WorldState::Get(const std::string& key, int defaultValue) const {
    auto it = m_values.find(key);
    if (it != m_values.end()) {
        return it->second;
    }
    return defaultValue;
}

bool WorldState::GetBool(const std::string& key, bool defaultValue) const {
    return Get(key, defaultValue ? 1 : 0) != 0;
}

bool WorldState::Has(const std::string& key) const {
    return m_values.find(key) != m_values.end();
}

bool WorldState::MeetsRequirements(const WorldState& requirements) const {
    for (const auto& pair : requirements.m_values) {
        auto it = m_values.find(pair.first);
        if (it == m_values.end() || it->second != pair.second) {
            return false;
        }
    }
    return true;
}

void WorldState::ApplyEffects(const WorldState& effects) {
    for (const auto& pair : effects.m_values) {
        m_values[pair.first] = pair.second;
    }
}

int WorldState::HeuristicDistanceTo(const WorldState& goal) const {
    int mismatches = 0;
    for (const auto& pair : goal.m_values) {
        auto it = m_values.find(pair.first);
        if (it == m_values.end() || it->second != pair.second) {
            mismatches++;
        }
    }
    return mismatches;
}

bool WorldState::operator==(const WorldState& other) const {
    return m_values == other.m_values;
}

std::string WorldState::ToString() const {
    std::ostringstream ss;
    ss << "{ ";
    for (const auto& pair : m_values) {
        ss << pair.first << ": " << pair.second << " ";
    }
    ss << "}";
    return ss.str();
}

// A* Node for GOAP Planner
struct PlanNode {
    WorldState state;
    float gCost{0.0f}; // Cost so far
    float hCost{0.0f}; // Heuristic to goal
    float fCost() const { return gCost + hCost; }
    int parentIndex{-1};
    int actionIndex{-1};
};

struct CompareNode {
    bool operator()(const PlanNode& a, const PlanNode& b) const {
        return a.fCost() > b.fCost();
    }
};

std::vector<GOAPAction> GOAPPlanner::Plan(
    const NPC& npc,
    const WorldState& startState,
    const WorldState& goalState,
    const std::vector<GOAPAction>& actionPool
) {
    std::vector<GOAPAction> resultPlan;
    if (startState.MeetsRequirements(goalState)) {
        return resultPlan; // Goal already satisfied
    }

    std::vector<PlanNode> allNodes;
    allNodes.reserve(128);

    std::priority_queue<PlanNode, std::vector<PlanNode>, CompareNode> openSet;

    PlanNode startNode;
    startNode.state = startState;
    startNode.gCost = 0.0f;
    startNode.hCost = static_cast<float>(startState.HeuristicDistanceTo(goalState));
    startNode.parentIndex = -1;
    startNode.actionIndex = -1;

    allNodes.push_back(startNode);
    openSet.push(startNode);

    int maxIterations = 200;
    int goalNodeIndex = -1;

    while (!openSet.empty() && maxIterations-- > 0) {
        PlanNode current = openSet.top();
        openSet.pop();

        if (current.state.MeetsRequirements(goalState)) {
            // Find index of current in allNodes
            for (size_t i = 0; i < allNodes.size(); ++i) {
                if (allNodes[i].state == current.state && allNodes[i].gCost == current.gCost) {
                    goalNodeIndex = static_cast<int>(i);
                    break;
                }
            }
            break;
        }

        // Find parent index for new child nodes
        int currentIndex = -1;
        for (size_t i = 0; i < allNodes.size(); ++i) {
            if (allNodes[i].state == current.state && allNodes[i].gCost == current.gCost) {
                currentIndex = static_cast<int>(i);
                break;
            }
        }

        // Expand available actions
        for (size_t aIdx = 0; aIdx < actionPool.size(); ++aIdx) {
            const auto& action = actionPool[aIdx];

            if (action.CanExecute(current.state, npc)) {
                WorldState nextState = current.state;
                nextState.ApplyEffects(action.effects);

                PlanNode child;
                child.state = nextState;
                child.gCost = current.gCost + action.cost;
                child.hCost = static_cast<float>(nextState.HeuristicDistanceTo(goalState));
                child.parentIndex = currentIndex;
                child.actionIndex = static_cast<int>(aIdx);

                allNodes.push_back(child);
                openSet.push(child);
            }
        }
    }

    // Reconstruct plan backwards if path was found
    if (goalNodeIndex != -1) {
        int traceIndex = goalNodeIndex;
        while (traceIndex != -1 && allNodes[traceIndex].actionIndex != -1) {
            resultPlan.push_back(actionPool[allNodes[traceIndex].actionIndex]);
            traceIndex = allNodes[traceIndex].parentIndex;
        }
        std::reverse(resultPlan.begin(), resultPlan.end());
    }

    return resultPlan;
}

std::vector<GOAPAction> GOAPPlanner::CreateStandardActionPool() {
    std::vector<GOAPAction> pool;

    // --- Action: Travel to Market ---
    {
        GOAPAction a;
        a.name = "Travel to Market";
        a.cost = 2.0f;
        a.targetLocation = "marketplace";
        a.effects.SetBool("AtMarket", true);
        pool.push_back(a);
    }

    // --- Action: Purchase Food at Market ---
    {
        GOAPAction a;
        a.name = "Purchase Food at Market";
        a.cost = 3.0f;
        a.targetLocation = "marketplace";
        a.preconditions.SetBool("AtMarket", true);
        a.preconditions.SetBool("HasMoney", true);
        a.effects.SetBool("HasFood", true);
        a.proceduralCheck = [](const NPC& npc) {
            return npc.GetWallet().CanAfford(20); // 20 Cu for grain/bread
        };
        pool.push_back(a);
    }

    // --- Action: Eat Food ---
    {
        GOAPAction a;
        a.name = "Consume Food";
        a.cost = 1.0f;
        a.preconditions.SetBool("HasFood", true);
        a.effects.SetBool("IsFed", true);
        a.effects.SetBool("HasFood", false);
        pool.push_back(a);
    }

    // --- Action: Travel Home ---
    {
        GOAPAction a;
        a.name = "Travel Home";
        a.cost = 2.0f;
        a.effects.SetBool("AtHome", true);
        pool.push_back(a);
    }

    // --- Action: Sleep at Home ---
    {
        GOAPAction a;
        a.name = "Sleep in Bed";
        a.cost = 1.0f;
        a.preconditions.SetBool("AtHome", true);
        a.effects.SetBool("IsRested", true);
        pool.push_back(a);
    }

    // --- Action: Travel to Workplace ---
    {
        GOAPAction a;
        a.name = "Travel to Workplace";
        a.cost = 2.0f;
        a.effects.SetBool("AtWorkplace", true);
        pool.push_back(a);
    }

    // --- Action: Perform Work ---
    {
        GOAPAction a;
        a.name = "Perform Work Tasks";
        a.cost = 4.0f;
        a.preconditions.SetBool("AtWorkplace", true);
        a.effects.SetBool("WorkDone", true);
        pool.push_back(a);
    }

    // --- Action: Travel to Town Square ---
    {
        GOAPAction a;
        a.name = "Travel to Town Square";
        a.cost = 1.5f;
        a.effects.SetBool("AtTownSquare", true);
        pool.push_back(a);
    }

    // --- Action: Socialize with Villagers ---
    {
        GOAPAction a;
        a.name = "Socialize at Well";
        a.cost = 2.0f;
        a.preconditions.SetBool("AtTownSquare", true);
        a.effects.SetBool("SocialSatisfied", true);
        pool.push_back(a);
    }

    return pool;
}

} // namespace LivingRealms
