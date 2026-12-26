#pragma once

#include "Core/Common/Types.hpp"
#include <algorithm>
#include <string>

namespace LivingRealms {

enum class ActivityType {
    Idle,
    Walking,
    Working,
    Eating,
    Sleeping,
    Trading,
    Socializing,
    Resting,
    Patrolling,
    Investigating,
    Fleeing
};

inline const char* ActivityTypeToString(ActivityType act) {
    switch (act) {
        case ActivityType::Idle: return "Idle";
        case ActivityType::Walking: return "Walking";
        case ActivityType::Working: return "Working";
        case ActivityType::Eating: return "Eating";
        case ActivityType::Sleeping: return "Sleeping";
        case ActivityType::Trading: return "Trading";
        case ActivityType::Socializing: return "Socializing";
        case ActivityType::Resting: return "Resting";
        case ActivityType::Patrolling: return "Patrolling";
        case ActivityType::Investigating: return "Investigating";
        case ActivityType::Fleeing: return "Fleeing";
    }
    return "Unknown";
}

struct NeedsRates {
    float hungerIncreasePerMinute{0.035f};      // Reaches ~50% hunger in ~24 hours without food
    float energyDrainAwakePerMinute{0.055f};    // Drains ~80% in 24 hours awake
    float energyDrainWorkingBonus{0.040f};      // Extra drain when doing manual labor
    float energyRecoverySleeping{0.180f};       // Recovers ~85% in 8 hours of sleep
    float socialDecayPerMinute{0.025f};         // Decays when alone
};

class Needs {
public:
    explicit Needs(const NeedsRates& rates = NeedsRates());

    void Update(SimTick deltaMinutes, ActivityType currentActivity, float locationSafety = 1.0f);

    float GetHunger() const { return m_hunger; }
    float GetEnergy() const { return m_energy; }
    float GetSocial() const { return m_social; }
    float GetSafety() const { return m_safety; }

    void SetHunger(float val) { m_hunger = std::clamp(val, 0.0f, 100.0f); }
    void SetEnergy(float val) { m_energy = std::clamp(val, 0.0f, 100.0f); }
    void SetSocial(float val) { m_social = std::clamp(val, 0.0f, 100.0f); }
    void SetSafety(float val) { m_safety = std::clamp(val, 0.0f, 100.0f); }

    void Feed(float amount) { m_hunger = std::max(0.0f, m_hunger - amount); }
    void Rest(float amount) { m_energy = std::min(100.0f, m_energy + amount); }
    void InteractSocially(float amount) { m_social = std::min(100.0f, m_social + amount); }

    bool IsStarving() const { return m_hunger >= 80.0f; }
    bool IsHungry() const { return m_hunger >= 50.0f; }
    bool IsExhausted() const { return m_energy <= 20.0f; }
    bool IsTired() const { return m_energy <= 40.0f; }
    bool FeelsLonely() const { return m_social <= 30.0f; }
    bool FeelsInDanger() const { return m_safety <= 35.0f; }

    std::string GetSummary() const;

private:
    float m_hunger{15.0f};  // 0 = full, 100 = starving
    float m_energy{95.0f};  // 100 = fully energized, 0 = collapse
    float m_social{75.0f};  // 100 = satisfied, 0 = isolated
    float m_safety{95.0f};  // 100 = safe, 0 = extreme danger

    NeedsRates m_rates;
};

} // namespace LivingRealms
