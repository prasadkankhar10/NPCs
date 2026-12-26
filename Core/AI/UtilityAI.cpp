#include "Core/AI/UtilityAI.hpp"
#include <algorithm>
#include <cmath>

namespace LivingRealms {

float UtilityScorer::ScoreEating(float hunger, float greed, float currentFunds) {
    // Hunger is 0 (full) to 100 (starving)
    // Quadratic response: as hunger exceeds 50, urgency rises rapidly
    float normalized = std::clamp(hunger / 100.0f, 0.0f, 1.0f);
    float baseScore = std::pow(normalized, 1.7f) * 100.0f;

    // Frugal NPCs (low funds or high greed) might delay eating slightly until hungrier
    if (currentFunds < 100 && greed > 0.7f && hunger < 65.0f) {
        baseScore *= 0.8f;
    }
    // Critical starvation override
    if (hunger >= 85.0f) {
        baseScore += 60.0f;
    }
    return baseScore;
}

float UtilityScorer::ScoreSleeping(float energy, float hardworking) {
    // Energy is 100 (rested) to 0 (collapse)
    float tiredness = 100.0f - energy;
    float normalized = std::clamp(tiredness / 100.0f, 0.0f, 1.0f);

    // Sleep desire ramps sharply below 30% energy
    float baseScore = std::pow(normalized, 2.2f) * 110.0f;

    // Hardworking villagers push through minor fatigue
    if (energy > 25.0f) {
        baseScore *= (1.2f - (hardworking * 0.4f));
    }
    // Collapse threshold
    if (energy <= 10.0f) {
        baseScore += 80.0f;
    }
    return baseScore;
}

float UtilityScorer::ScoreWorking(float hardworking, float energy, float greed, const ScheduleEntry* scheduled) {
    if (energy <= 20.0f) {
        return 5.0f; // Too exhausted to work effectively
    }

    float base = hardworking * 45.0f + greed * 20.0f;
    base *= (energy / 100.0f);

    // Schedule preference bonus
    if (scheduled && scheduled->preferredActivity == ActivityType::Working) {
        base += scheduled->priority * 40.0f;
    }
    return base;
}

float UtilityScorer::ScoreTrading(float greed, float sociability, float currentFunds, const ScheduleEntry* scheduled) {
    float base = (greed * 50.0f) + (sociability * 25.0f);
    if (currentFunds > 500) {
        base += 10.0f; // Has capital to trade
    }

    if (scheduled && scheduled->preferredActivity == ActivityType::Trading) {
        base += scheduled->priority * 45.0f;
    }
    return base;
}

float UtilityScorer::ScoreSocializing(float social, float sociability, float energy) {
    if (energy <= 25.0f) {
        return 0.0f; // Too tired to socialize
    }

    float loneliness = 100.0f - social;
    float base = (loneliness * 0.5f) + (sociability * 40.0f);
    base *= (energy / 100.0f);
    return base;
}

float UtilityScorer::ScoreResting(float energy, float hardworking) {
    float tiredness = 100.0f - energy;
    float base = tiredness * 0.55f;
    base *= (1.2f - (hardworking * 0.35f));
    return base;
}

float UtilityScorer::ScorePatrolling(float courage, float hardworking, float locationSafety, const ScheduleEntry* scheduled) {
    float base = (courage * 40.0f) + (hardworking * 30.0f);
    if (locationSafety < 0.7f) {
        base += (1.0f - locationSafety) * 35.0f; // Dangerous areas demand patrol
    }

    if (scheduled && scheduled->preferredActivity == ActivityType::Patrolling) {
        base += scheduled->priority * 45.0f;
    }
    return base;
}

float UtilityScorer::ScoreFleeing(float safety, float courage) {
    if (safety >= 60.0f) {
        return 0.0f; // Safe, no need to flee
    }
    float danger = 100.0f - safety;
    float base = std::pow(danger / 100.0f, 2.0f) * 120.0f;
    base *= (1.3f - (courage * 0.5f)); // High courage resists fleeing
    return base;
}

std::vector<UtilityScore> UtilityScorer::EvaluateAllScores(
    const Needs& needs,
    const Personality& personality,
    const Wallet& wallet,
    const Schedule& schedule,
    uint32_t currentHour,
    uint32_t currentMinute,
    ActivityType currentActivity,
    uint32_t minutesInCurrentActivity,
    float locationSafety
) {
    const ScheduleEntry* scheduled = schedule.GetPreferredEntry(currentHour, currentMinute);
    float funds = static_cast<float>(wallet.GetBalance());

    std::vector<UtilityScore> scores;

    // 1. Safety / Danger (Highest override potential)
    float fleeScore = ScoreFleeing(needs.GetSafety(), personality.courage);
    scores.push_back({
        ActivityType::Fleeing,
        fleeScore,
        fleeScore > 30.0f ? "High imminent danger detected" : "Perceived danger levels"
    });

    // 2. Biological Survival Needs
    float eatScore = ScoreEating(needs.GetHunger(), personality.greed, funds);
    std::string eatReason = "Hunger drive";
    if (needs.GetHunger() >= 80.0f) eatReason = "Critical starvation override";
    else if (needs.GetHunger() >= 50.0f) eatReason = "Elevated hunger, desire to eat";
    scores.push_back({ActivityType::Eating, eatScore, eatReason});

    float sleepScore = ScoreSleeping(needs.GetEnergy(), personality.hardworking);
    std::string sleepReason = "Energy recovery";
    if (needs.GetEnergy() <= 15.0f) sleepReason = "Exhaustion collapse override";
    else if (needs.GetEnergy() <= 40.0f) sleepReason = "Tiredness, longing for rest";
    scores.push_back({ActivityType::Sleeping, sleepScore, sleepReason});

    // 3. Occupational and Scheduled Activities
    scores.push_back({
        ActivityType::Working,
        ScoreWorking(personality.hardworking, needs.GetEnergy(), personality.greed, scheduled),
        scheduled && scheduled->preferredActivity == ActivityType::Working ? "Scheduled occupational duty shift" : "Productive labor desire"
    });

    scores.push_back({
        ActivityType::Trading,
        ScoreTrading(personality.greed, personality.sociability, funds, scheduled),
        "Marketplace commerce and negotiation"
    });

    scores.push_back({
        ActivityType::Patrolling,
        ScorePatrolling(personality.courage, personality.hardworking, locationSafety, scheduled),
        scheduled && scheduled->preferredActivity == ActivityType::Patrolling ? "Scheduled guard shift duty" : "Security watch and vigilance"
    });

    // 4. Social & Relaxation
    scores.push_back({
        ActivityType::Socializing,
        ScoreSocializing(needs.GetSocial(), personality.sociability, needs.GetEnergy()),
        "Desire for village social interaction"
    });

    scores.push_back({
        ActivityType::Resting,
        ScoreResting(needs.GetEnergy(), personality.hardworking),
        "Short leisure pause"
    });

    // Apply Hysteresis & Minimum Commitment Bonus
    for (auto& s : scores) {
        if (s.activity == currentActivity) {
            s.score += COMMITMENT_HYSTERESIS_BONUS;
            if (minutesInCurrentActivity < MINIMUM_COMMITMENT_MINUTES) {
                s.score += 20.0f;
            }
        }
    }

    return scores;
}

UtilityScore UtilityScorer::EvaluateBestActivity(
    const Needs& needs,
    const Personality& personality,
    const Wallet& wallet,
    const Schedule& schedule,
    uint32_t currentHour,
    uint32_t currentMinute,
    ActivityType currentActivity,
    uint32_t minutesInCurrentActivity,
    float locationSafety
) {
    auto scores = EvaluateAllScores(needs, personality, wallet, schedule, currentHour, currentMinute, currentActivity, minutesInCurrentActivity, locationSafety);

    UtilityScore best = {ActivityType::Idle, -1.0f, "Default state"};
    for (const auto& s : scores) {
        if (s.score > best.score) {
            best = s;
        }
    }

    return best;
}

} // namespace LivingRealms
