#pragma once

#include "Core/Common/Types.hpp"
#include <string>

namespace LivingRealms {

class WorldClock {
public:
    explicit WorldClock(SimTick initialTick = 0);

    void AdvanceTicks(SimTick deltaTicks = 1);

    SimTick GetTotalTicks() const { return m_totalTicks; }
    uint32_t GetMinute() const { return m_minute; }
    uint32_t GetHour() const { return m_hour; }
    uint32_t GetDay() const { return m_day; }
    uint32_t GetMonth() const { return m_month; }
    uint32_t GetYear() const { return m_year; }

    TimeOfDay GetTimeOfDay() const;
    bool IsNight() const;
    bool IsDaylight() const;

    std::string GetFormattedTime() const;
    std::string GetFormattedDate() const;

private:
    void UpdateCalendar();

    SimTick m_totalTicks{0};
    uint32_t m_minute{0}; // 0 - 59
    uint32_t m_hour{6};   // 0 - 23, starts at 06:00 (Dawn)
    uint32_t m_day{1};    // 1 - 30
    uint32_t m_month{1};  // 1 - 12
    uint32_t m_year{1};   // 1+
};

} // namespace LivingRealms
