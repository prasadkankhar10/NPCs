#pragma once

#include "Core/Common/Types.hpp"
#include "Core/NPC/Needs.hpp"
#include "Core/NPC/Personality.hpp"
#include "Core/NPC/Wallet.hpp"
#include "Core/Schedules/Schedule.hpp"
#include <string>
#include <vector>

namespace LivingRealms {

struct UtilityScore {
    ActivityType activity{ActivityType::Idle};
    float score{0.0f}; // 0.0 to 100.0+
    std::string reason;
};

class UtilityScorer {
public:
    UtilityScorer() = default;

    // Evaluates all candidate activities and returns all evaluated scores
    static std::vector<UtilityScore> EvaluateAllScores(
        const Needs& needs,
        const Personality& personality,
        const Wallet& wallet,
        const Schedule& schedule,
        uint32_t currentHour,
        uint32_t currentMinute,
        ActivityType currentActivity,
        uint32_t minutesInCurrentActivity,
        float locationSafety = 1.0f
    );

    // Evaluates all candidate activities and returns the highest scored action
    static UtilityScore EvaluateBestActivity(
        const Needs& needs,
        const Personality& personality,
        const Wallet& wallet,
        const Schedule& schedule,
        uint32_t currentHour,
        uint32_t currentMinute,
        ActivityType currentActivity,
        uint32_t minutesInCurrentActivity,
        float locationSafety = 1.0f
    );

    // Individual utility curve functions
    static float ScoreEating(float hunger, float greed, float currentFunds);
    static float ScoreSleeping(float energy, float hardworking);
    static float ScoreWorking(float hardworking, float energy, float greed, const ScheduleEntry* scheduled);
    static float ScoreTrading(float greed, float sociability, float currentFunds, const ScheduleEntry* scheduled);
    static float ScoreSocializing(float social, float sociability, float energy);
    static float ScoreResting(float energy, float hardworking);
    static float ScorePatrolling(float courage, float hardworking, float locationSafety, const ScheduleEntry* scheduled);
    static float ScoreFleeing(float safety, float courage);

private:
    static constexpr float COMMITMENT_HYSTERESIS_BONUS = 15.0f; // Prevents rapid goal thrashing
    static constexpr uint32_t MINIMUM_COMMITMENT_MINUTES = 30; // Minimum time before switching unless urgent
};

} // namespace LivingRealms
