#include "Core/World/WorldClock.hpp"
#include <iomanip>
#include <sstream>

namespace LivingRealms {

WorldClock::WorldClock(SimTick initialTick)
    : m_totalTicks(initialTick) {
    // 1 tick = 1 minute
    uint64_t totalMinutes = initialTick;
    m_minute = static_cast<uint32_t>(totalMinutes % 60);
    uint64_t totalHours = (totalMinutes / 60) + 6; // Starts at 06:00
    m_hour = static_cast<uint32_t>(totalHours % 24);
    uint64_t totalDays = totalHours / 24;
    m_day = static_cast<uint32_t>((totalDays % 30) + 1);
    uint64_t totalMonths = totalDays / 30;
    m_month = static_cast<uint32_t>((totalMonths % 12) + 1);
    m_year = static_cast<uint32_t>((totalMonths / 12) + 1);
}

void WorldClock::AdvanceTicks(SimTick deltaTicks) {
    m_totalTicks += deltaTicks;
    for (SimTick i = 0; i < deltaTicks; ++i) {
        m_minute++;
        if (m_minute >= 60) {
            m_minute = 0;
            m_hour++;
            if (m_hour >= 24) {
                m_hour = 0;
                m_day++;
                if (m_day > 30) {
                    m_day = 1;
                    m_month++;
                    if (m_month > 12) {
                        m_month = 1;
                        m_year++;
                    }
                }
            }
        }
    }
}

TimeOfDay WorldClock::GetTimeOfDay() const {
    if (m_hour >= 5 && m_hour < 7) {
        return TimeOfDay::Dawn;
    } else if (m_hour >= 7 && m_hour < 12) {
        return TimeOfDay::Morning;
    } else if (m_hour >= 12 && m_hour < 14) {
        return TimeOfDay::Noon;
    } else if (m_hour >= 14 && m_hour < 18) {
        return TimeOfDay::Afternoon;
    } else if (m_hour >= 18 && m_hour < 20) {
        return TimeOfDay::Dusk;
    } else {
        return TimeOfDay::Night;
    }
}

bool WorldClock::IsNight() const {
    return (m_hour >= 20 || m_hour < 5);
}

bool WorldClock::IsDaylight() const {
    return !IsNight();
}

std::string WorldClock::GetFormattedTime() const {
    std::ostringstream ss;
    ss << std::setw(2) << std::setfill('0') << m_hour << ":"
       << std::setw(2) << std::setfill('0') << m_minute;
    return ss.str();
}

std::string WorldClock::GetFormattedDate() const {
    std::ostringstream ss;
    ss << "Year " << m_year << ", Month " << m_month << ", Day " << m_day;
    return ss.str();
}

} // namespace LivingRealms
