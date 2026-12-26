#pragma once

#include "Core/Common/Types.hpp"
#include "Core/NPC/Needs.hpp" // for ActivityType
#include <string>
#include <vector>

namespace LivingRealms {

struct ScheduleEntry {
    uint32_t startHour{0};
    uint32_t startMinute{0};
    uint32_t endHour{23};
    uint32_t endMinute{59};

    ActivityType preferredActivity{ActivityType::Idle};
    LocationId targetLocationId;
    std::string activityDetail;
    float priority{0.5f}; // 0.0 (weak suggestion) to 1.0 (mandatory routine)

    bool MatchesTime(uint32_t hour, uint32_t minute) const {
        uint32_t currentTotal = hour * 60 + minute;
        uint32_t startTotal = startHour * 60 + startMinute;
        uint32_t endTotal = endHour * 60 + endMinute;

        if (startTotal <= endTotal) {
            return currentTotal >= startTotal && currentTotal < endTotal;
        } else {
            // Wraps around midnight (e.g. 22:00 to 06:00)
            return currentTotal >= startTotal || currentTotal < endTotal;
        }
    }
};

class Schedule {
public:
    Schedule() = default;

    void AddEntry(const ScheduleEntry& entry);
    const ScheduleEntry* GetPreferredEntry(uint32_t hour, uint32_t minute) const;
    const ScheduleEntry* GetNextEntry(uint32_t hour, uint32_t minute) const;
    const std::vector<ScheduleEntry>& GetAllEntries() const { return m_entries; }

    // Factory methods for the 5 Indian villagers
    static Schedule CreateBlacksmithSchedule(const LocationId& home, const LocationId& workshop);
    static Schedule CreateFarmerSchedule(const LocationId& home, const LocationId& fields);
    static Schedule CreateMerchantSchedule(const LocationId& home, const LocationId& marketplace);
    static Schedule CreateHealerSchedule(const LocationId& home, const LocationId& clinic);
    static Schedule CreateGuardSchedule(const LocationId& home, const LocationId& barracks);
    static Schedule CreateKingSchedule(const LocationId& castleKeep);
    static Schedule CreateInnkeeperSchedule(const LocationId& tavern);
    static Schedule CreateLookoutSchedule(const LocationId& watchtower, const LocationId& pier);

private:
    std::vector<ScheduleEntry> m_entries;
};

} // namespace LivingRealms
