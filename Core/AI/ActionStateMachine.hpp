#pragma once

#include "Core/Common/Types.hpp"
#include "Core/AI/GOAP.hpp"
#include "Core/AI/UtilityAI.hpp"
#include "Core/NPC/Needs.hpp"
#include <string>
#include <vector>

namespace LivingRealms {

class NPC;

class ActionStateMachine {
public:
    explicit ActionStateMachine(NPC* owner);

    void Update(SimTick deltaMinutes, uint32_t currentHour, uint32_t currentMinute);

    ActivityType GetCurrentState() const { return m_currentState; }
    const std::string& GetStateDetail() const { return m_stateDetail; }
    uint32_t GetMinutesInCurrentState() const { return m_minutesInCurrentState; }

    void TransitionTo(ActivityType newState, const std::string& detail = "");
    void Interrupt(ActivityType emergencyState, const std::string& reason);

    bool HasActivePlan() const { return !m_actionQueue.empty(); }
    void SetPlan(const std::vector<GOAPAction>& plan);
    void ClearPlan() { m_actionQueue.clear(); }

private:
    void ExecuteCurrentState(SimTick deltaMinutes);
    void CheckForInterruptions();
    void EvaluateUtilityDecision(uint32_t currentHour, uint32_t currentMinute);

    NPC* m_owner{nullptr};
    ActivityType m_currentState{ActivityType::Idle};
    std::string m_stateDetail{"Resting quietly"};
    uint32_t m_minutesInCurrentState{0};

    std::vector<GOAPAction> m_actionQueue;
    size_t m_currentActionIndex{0};
};

} // namespace LivingRealms
