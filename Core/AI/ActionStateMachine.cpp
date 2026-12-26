#include "Core/AI/ActionStateMachine.hpp"
#include "Core/NPC/NPC.hpp"
#include "Core/World/Location.hpp"

namespace LivingRealms {

ActionStateMachine::ActionStateMachine(NPC* owner)
    : m_owner(owner) {}

void ActionStateMachine::TransitionTo(ActivityType newState, const std::string& detail) {
    m_currentState = newState;
    m_minutesInCurrentState = 0;
    if (!detail.empty()) {
        m_stateDetail = detail;
    } else {
        m_stateDetail = ActivityTypeToString(newState);
    }

    if (m_owner) {
        m_owner->SetActivity(newState, m_stateDetail);
    }
}

void ActionStateMachine::Interrupt(ActivityType emergencyState, const std::string& reason) {
    // Clear planned queue upon emergency interruption
    m_actionQueue.clear();
    m_currentActionIndex = 0;
    TransitionTo(emergencyState, "[INTERRUPTED: " + reason + "]");
}

void ActionStateMachine::SetPlan(const std::vector<GOAPAction>& plan) {
    m_actionQueue = plan;
    m_currentActionIndex = 0;
}

void ActionStateMachine::CheckForInterruptions() {
    if (!m_owner) return;
    const auto& needs = m_owner->GetNeeds();

    // Critical Emergency 1: Severe Danger
    if (needs.FeelsInDanger() && m_currentState != ActivityType::Fleeing) {
        Interrupt(ActivityType::Fleeing, "Fleeing from danger");
        return;
    }

    // Critical Emergency 2: Starvation
    if (needs.IsStarving() && m_currentState != ActivityType::Eating && m_currentState != ActivityType::Walking) {
        Interrupt(ActivityType::Eating, "Urgent need for food");
        return;
    }

    // Critical Emergency 3: Complete Exhaustion Collapse
    if (needs.IsExhausted() && m_currentState != ActivityType::Sleeping && m_currentState != ActivityType::Resting) {
        Interrupt(ActivityType::Sleeping, "Collapsed from exhaustion");
        return;
    }
}

void ActionStateMachine::ExecuteCurrentState(SimTick deltaMinutes) {
    (void)deltaMinutes;
    if (!m_owner) return;

    // Follow active GOAP action plan if present
    if (!m_actionQueue.empty() && m_currentActionIndex < m_actionQueue.size()) {
        const auto& action = m_actionQueue[m_currentActionIndex];
        const auto& locReg = LocationRegistry::Instance();

        // Move towards target location if needed
        if (!action.targetLocation.empty() && m_owner->GetCurrentLocationId() != action.targetLocation) {
            if (const auto* loc = locReg.GetLocation(action.targetLocation)) {
                m_owner->SetLocation(action.targetLocation, loc->coordinates);
                TransitionTo(ActivityType::Walking, "Traveling to: " + loc->name);
            }
        }

        m_currentActionIndex++;
        if (m_currentActionIndex >= m_actionQueue.size()) {
            m_actionQueue.clear();
            m_currentActionIndex = 0;
        }
    }
}

void ActionStateMachine::EvaluateUtilityDecision(uint32_t currentHour, uint32_t currentMinute) {
    if (!m_owner) return;

    // Evaluate utility score
    UtilityScore best = UtilityScorer::EvaluateBestActivity(
        m_owner->GetNeeds(),
        m_owner->GetPersonality(),
        m_owner->GetWallet(),
        m_owner->GetSchedule(),
        currentHour,
        currentMinute,
        m_currentState,
        m_minutesInCurrentState
    );

    if (best.activity != m_currentState) {
        // Transition to new best activity
        TransitionTo(best.activity, best.reason);

        // Adjust location accordingly
        const auto& locReg = LocationRegistry::Instance();
        const auto* scheduled = m_owner->GetSchedule().GetPreferredEntry(currentHour, currentMinute);

        if (best.activity == ActivityType::Sleeping) {
            if (const auto* loc = locReg.GetLocation(m_owner->GetIdentity().homeLocationId)) {
                m_owner->SetLocation(m_owner->GetIdentity().homeLocationId, loc->coordinates, false);
            }
        } else if (best.activity == ActivityType::Working || best.activity == ActivityType::Trading) {
            if (const auto* loc = locReg.GetLocation(m_owner->GetIdentity().workplaceLocationId)) {
                m_owner->SetLocation(m_owner->GetIdentity().workplaceLocationId, loc->coordinates, false);
            }
        } else if (best.activity == ActivityType::Socializing) {
            std::string dest = (scheduled && !scheduled->targetLocationId.empty())
                ? scheduled->targetLocationId
                : ((m_owner->GetIdentity().occupation == Occupation::Merchant) ? "tavern" : "town_square");
            if (const auto* loc = locReg.GetLocation(dest)) {
                m_owner->SetLocation(dest, loc->coordinates, false);
            }
        } else if (scheduled && !scheduled->targetLocationId.empty()) {
            if (const auto* loc = locReg.GetLocation(scheduled->targetLocationId)) {
                m_owner->SetLocation(scheduled->targetLocationId, loc->coordinates, false);
            }
        }
    }
}

void ActionStateMachine::Update(SimTick deltaMinutes, uint32_t currentHour, uint32_t currentMinute) {
    m_minutesInCurrentState += static_cast<uint32_t>(deltaMinutes);

    // 1. Check for urgent interruptions
    CheckForInterruptions();

    // 2. If no emergency, evaluate utility decision
    if (m_currentState != ActivityType::Fleeing &&
        !(m_owner && m_owner->GetNeeds().IsStarving()) &&
        !(m_owner && m_owner->GetNeeds().IsExhausted())) {
        EvaluateUtilityDecision(currentHour, currentMinute);
    }

    // 3. Execute current state
    ExecuteCurrentState(deltaMinutes);
}

} // namespace LivingRealms
