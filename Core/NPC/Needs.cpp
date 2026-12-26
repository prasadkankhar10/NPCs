#include "Core/NPC/Needs.hpp"
#include <iomanip>
#include <sstream>

namespace LivingRealms {

Needs::Needs(const NeedsRates& rates)
    : m_rates(rates) {}

void Needs::Update(SimTick deltaMinutes, ActivityType currentActivity, float locationSafety) {
    float mins = static_cast<float>(deltaMinutes);

    // 1. Hunger changes
    if (currentActivity == ActivityType::Eating) {
        // Eating restores hunger
        m_hunger = std::max(0.0f, m_hunger - (0.5f * mins));
    } else {
        float hungerRate = m_rates.hungerIncreasePerMinute;
        if (currentActivity == ActivityType::Working || currentActivity == ActivityType::Patrolling) {
            hungerRate *= 1.35f;
        } else if (currentActivity == ActivityType::Sleeping) {
            hungerRate *= 0.40f;
        }
        m_hunger = std::min(100.0f, m_hunger + (hungerRate * mins));
    }

    // 2. Energy changes
    if (currentActivity == ActivityType::Sleeping) {
        m_energy = std::min(100.0f, m_energy + (m_rates.energyRecoverySleeping * mins));
    } else if (currentActivity == ActivityType::Resting) {
        m_energy = std::min(100.0f, m_energy + (m_rates.energyRecoverySleeping * 0.4f * mins));
    } else {
        float drain = m_rates.energyDrainAwakePerMinute;
        if (currentActivity == ActivityType::Working || currentActivity == ActivityType::Patrolling) {
            drain += m_rates.energyDrainWorkingBonus;
        }
        m_energy = std::max(0.0f, m_energy - (drain * mins));
    }

    // 3. Social need
    if (currentActivity == ActivityType::Socializing) {
        m_social = std::min(100.0f, m_social + (0.35f * mins));
    } else {
        m_social = std::max(0.0f, m_social - (m_rates.socialDecayPerMinute * mins));
    }

    // 4. Safety perception
    float targetSafety = locationSafety * 100.0f;
    if (currentActivity == ActivityType::Fleeing) {
        targetSafety = 15.0f;
    }
    // Smooth transition towards target safety
    m_safety += (targetSafety - m_safety) * 0.05f * mins;
    m_safety = std::clamp(m_safety, 0.0f, 100.0f);
}

std::string Needs::GetSummary() const {
    std::ostringstream ss;
    ss << std::fixed << std::setprecision(1)
       << "Hunger: " << m_hunger << "% | "
       << "Energy: " << m_energy << "% | "
       << "Social: " << m_social << "% | "
       << "Safety: " << m_safety << "%";
    return ss.str();
}

} // namespace LivingRealms
