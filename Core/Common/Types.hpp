#pragma once

#include <cstdint>
#include <string>

namespace LivingRealms {

using NPCId = uint32_t;
using LocationId = std::string;
using CurrencyUnits = int64_t; // Smallest unit: Copper (Cu). 100 Cu = 1 Gold (Au).
using SimTick = uint64_t;

// Standard conversion constants
constexpr CurrencyUnits COPPER_PER_SILVER = 10;
constexpr CurrencyUnits SILVER_PER_GOLD = 10;
constexpr CurrencyUnits COPPER_PER_GOLD = COPPER_PER_SILVER * SILVER_PER_GOLD; // 100 Cu

inline CurrencyUnits GoldToCopper(int64_t gold) {
    return gold * COPPER_PER_GOLD;
}

inline double CopperToGold(CurrencyUnits copper) {
    return static_cast<double>(copper) / static_cast<double>(COPPER_PER_GOLD);
}

enum class TimeOfDay {
    Dawn,
    Morning,
    Noon,
    Afternoon,
    Dusk,
    Night
};

inline const char* TimeOfDayToString(TimeOfDay tod) {
    switch (tod) {
        case TimeOfDay::Dawn: return "Dawn";
        case TimeOfDay::Morning: return "Morning";
        case TimeOfDay::Noon: return "Noon";
        case TimeOfDay::Afternoon: return "Afternoon";
        case TimeOfDay::Dusk: return "Dusk";
        case TimeOfDay::Night: return "Night";
    }
    return "Unknown";
}

} // namespace LivingRealms
