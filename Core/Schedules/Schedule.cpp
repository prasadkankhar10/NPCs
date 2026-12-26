#include "Core/Schedules/Schedule.hpp"
#include <algorithm>

namespace LivingRealms {

void Schedule::AddEntry(const ScheduleEntry& entry) {
    m_entries.push_back(entry);
}

const ScheduleEntry* Schedule::GetPreferredEntry(uint32_t hour, uint32_t minute) const {
    const ScheduleEntry* best = nullptr;
    float highestPriority = -1.0f;

    for (const auto& entry : m_entries) {
        if (entry.MatchesTime(hour, minute)) {
            if (entry.priority > highestPriority) {
                highestPriority = entry.priority;
                best = &entry;
            }
        }
    }
    return best;
}

const ScheduleEntry* Schedule::GetNextEntry(uint32_t hour, uint32_t minute) const {
    if (m_entries.empty()) return nullptr;
    uint32_t now = hour * 60 + minute;
    const ScheduleEntry* nextEntry = nullptr;
    uint32_t bestDelta = 24 * 60 + 1;
    for (const auto& entry : m_entries) {
        if (entry.MatchesTime(hour, minute)) continue;
        uint32_t start = entry.startHour * 60 + entry.startMinute;
        uint32_t delta = (start >= now) ? (start - now) : (24 * 60 - now + start);
        if (delta > 0 && delta < bestDelta) {
            bestDelta = delta;
            nextEntry = &entry;
        }
    }
    return nextEntry;
}

Schedule Schedule::CreateBlacksmithSchedule(const LocationId& home, const LocationId& workshop) {
    Schedule sched;
    // 22:00 - 05:30 Sleep
    sched.AddEntry({22, 0, 5, 30, ActivityType::Sleeping, home, "Resting asleep at home", 0.9f});
    // 05:30 - 07:00 Morning prep & meal
    sched.AddEntry({5, 30, 7, 0, ActivityType::Eating, home, "Morning meal with family", 0.7f});
    // 07:00 - 12:00 Morning forging
    sched.AddEntry({7, 0, 12, 0, ActivityType::Working, workshop, "Smelting iron and forging tools", 0.8f});
    // 12:00 - 13:00 Midday lunch
    sched.AddEntry({12, 0, 13, 0, ActivityType::Eating, "town_square", "Midday lunch and chai", 0.75f});
    // 13:00 - 18:00 Afternoon repairs & orders
    sched.AddEntry({13, 0, 18, 0, ActivityType::Working, workshop, "Repairing plows and handling customer orders", 0.8f});
    // 18:00 - 21:00 Evening socialization
    sched.AddEntry({18, 0, 21, 0, ActivityType::Socializing, "town_square", "Discussing village affairs at town square", 0.6f});
    // 21:00 - 22:00 Wind down
    sched.AddEntry({21, 0, 22, 0, ActivityType::Resting, home, "Unwinding before bed", 0.5f});
    return sched;
}

Schedule Schedule::CreateFarmerSchedule(const LocationId& home, const LocationId& fields) {
    Schedule sched;
    // 21:00 - 05:30 Night: sleep at farmhouse
    sched.AddEntry({21, 0, 5, 30, ActivityType::Sleeping, home, "Sleeping at farmhouse", 0.9f});
    // 05:30 - 07:00 Morning: stay at home for breakfast & tool prep
    sched.AddEntry({5, 30, 7, 0, ActivityType::Eating, home, "Morning meal and tool prep at home", 0.75f});
    // 07:00 - 13:00 Day: work in the farm fields
    sched.AddEntry({7, 0, 13, 0, ActivityType::Working, fields, "Plowing, weeding, and tending crops in fields", 0.85f});
    // 13:00 - 14:30 Midday meal & rest at farmhouse
    sched.AddEntry({13, 0, 14, 30, ActivityType::Eating, home, "Midday meal and resting from the sun", 0.8f});
    // 14:30 - 17:30 Afternoon field tending
    sched.AddEntry({14, 30, 17, 30, ActivityType::Working, fields, "Watering crops and harvesting produce", 0.85f});
    // 17:30 - 19:30 Evening: walk to Town Square to trade, socialize & meet everyone
    sched.AddEntry({17, 30, 19, 30, ActivityType::Socializing, "town_square", "Visiting Town Square to trade and meet villagers", 0.8f});
    // 19:30 - 21:00 Evening: return home for supper & rest
    sched.AddEntry({19, 30, 21, 0, ActivityType::Eating, home, "Evening meal and rest at farmhouse", 0.75f});
    return sched;
}

Schedule Schedule::CreateMerchantSchedule(const LocationId& home, const LocationId& marketplace) {
    Schedule sched;
    // 23:00 - 06:30 Sleep
    sched.AddEntry({23, 0, 6, 30, ActivityType::Sleeping, home, "Sleeping in upper quarters", 0.85f});
    // 06:30 - 08:00 Breakfast & ledger review
    sched.AddEntry({6, 30, 8, 0, ActivityType::Eating, home, "Spiced tea and trade accounting", 0.65f});
    // 08:00 - 13:00 Morning market opening & customer sales
    sched.AddEntry({8, 0, 13, 0, ActivityType::Trading, marketplace, "Selling goods and negotiating trade deals", 0.85f});
    // 13:00 - 14:00 Lunch at market stall
    sched.AddEntry({13, 0, 14, 0, ActivityType::Eating, marketplace, "Lunch while minding the stall", 0.7f});
    // 14:00 - 18:00 Afternoon trading & inventory check
    sched.AddEntry({14, 0, 18, 0, ActivityType::Trading, marketplace, "Purchasing surplus produce and pricing inventory", 0.85f});
    // 18:00 - 19:30 Evening Town Square gathering with all villagers
    sched.AddEntry({18, 0, 19, 30, ActivityType::Socializing, "town_square", "Gathering at Town Square with the village", 0.8f});
    // 19:30 - 22:00 Evening tavern networking
    sched.AddEntry({19, 30, 22, 0, ActivityType::Socializing, "tavern", "Networking with traders and patrons at tavern", 0.75f});
    // 22:00 - 23:00 Evening counting profit
    sched.AddEntry({22, 0, 23, 0, ActivityType::Resting, home, "Balancing day's ledger and securing coin", 0.6f});
    return sched;
}

Schedule Schedule::CreateHealerSchedule(const LocationId& home, const LocationId& clinic) {
    Schedule sched;
    // 22:30 - 05:30 Sleep
    sched.AddEntry({22, 30, 5, 30, ActivityType::Sleeping, home, "Peaceful rest", 0.9f});
    // 05:30 - 07:00 Morning prayers & morning potion prep
    sched.AddEntry({5, 30, 7, 0, ActivityType::Eating, home, "Herbal infusion and morning meditation", 0.7f});
    // 07:00 - 09:30 Herb foraging in garden / forest edge
    sched.AddEntry({7, 0, 9, 30, ActivityType::Working, clinic, "Gathering fresh tulsi, neem, and turmeric", 0.8f});
    // 09:30 - 13:00 Clinic consultations & treatments
    sched.AddEntry({9, 30, 13, 0, ActivityType::Working, clinic, "Consulting and treating villagers for sickness", 0.85f});
    // 13:00 - 14:00 Lunch
    sched.AddEntry({13, 0, 14, 0, ActivityType::Eating, clinic, "Simple nourishing meal", 0.7f});
    // 14:00 - 18:00 Compounding remedies and salve jars
    sched.AddEntry({14, 0, 18, 0, ActivityType::Working, clinic, "Drying herbs, grinding salves, and boiling tonics", 0.8f});
    // 18:00 - 21:00 Evening home visits / socialization
    sched.AddEntry({18, 0, 21, 0, ActivityType::Socializing, "town_square", "Checking on recovering elderly villagers", 0.7f});
    // 21:00 - 22:30 Reading ancient medical scriptures
    sched.AddEntry({21, 0, 22, 30, ActivityType::Resting, home, "Studying botanical compendiums", 0.6f});
    return sched;
}

Schedule Schedule::CreateGuardSchedule(const LocationId& home, const LocationId& barracks) {
    Schedule sched;
    // 01:00 - 07:00 Sleep (late shift guard)
    sched.AddEntry({1, 0, 7, 0, ActivityType::Sleeping, home, "Resting after night patrol", 0.9f});
    // 07:00 - 08:30 Morning ration & weapon maintenance
    sched.AddEntry({7, 0, 8, 30, ActivityType::Eating, home, "Hearty breakfast and weapon inspection", 0.7f});
    // 08:30 - 13:00 Morning gate & perimeter guard duty
    sched.AddEntry({8, 30, 13, 0, ActivityType::Patrolling, barracks, "Guarding north gate and questioning visitors", 0.85f});
    // 13:00 - 14:00 Lunch at barracks mess
    sched.AddEntry({13, 0, 14, 0, ActivityType::Eating, barracks, "Rations at barracks", 0.7f});
    // 14:00 - 18:00 Afternoon market patrol
    sched.AddEntry({14, 0, 18, 0, ActivityType::Patrolling, "marketplace", "Deterring theft and maintaining public order", 0.85f});
    // 18:00 - 19:30 Evening Town Square gathering & peace watch
    sched.AddEntry({18, 0, 19, 30, ActivityType::Socializing, "town_square", "Evening peace watch and chatting at Town Square", 0.8f});
    // 19:30 - 21:00 Training & weapon drills
    sched.AddEntry({19, 30, 21, 0, ActivityType::Working, barracks, "Combat practice and armor maintenance", 0.75f});
    // 21:00 - 23:00 Socializing / Tavern check
    sched.AddEntry({21, 0, 23, 0, ActivityType::Socializing, "tavern", "Monitoring tavern patrons for rowdiness", 0.7f});
    // 23:00 - 01:00 Night watch patrol
    sched.AddEntry({23, 0, 1, 0, ActivityType::Patrolling, barracks, "Night perimeter watch under torchlight", 0.95f});
    return sched;
}

Schedule Schedule::CreateKingSchedule(const LocationId& castleKeep) {
    Schedule sched;
    sched.AddEntry({22, 0, 7, 0, ActivityType::Sleeping, castleKeep, "Resting in the Royal Keep", 0.9f});
    sched.AddEntry({7, 0, 12, 0, ActivityType::Working, castleKeep, "Holding morning royal court", 0.85f});
    sched.AddEntry({12, 0, 14, 0, ActivityType::Eating, "castle_gate", "Inspecting castle bridge & dining", 0.75f});
    sched.AddEntry({14, 0, 18, 0, ActivityType::Patrolling, "marketplace", "Surveying village commerce & subjects", 0.8f});
    sched.AddEntry({18, 0, 19, 30, ActivityType::Socializing, "town_square", "Addressing villagers at Town Square", 0.85f});
    sched.AddEntry({19, 30, 22, 0, ActivityType::Resting, castleKeep, "Evening royal council", 0.7f});
    return sched;
}

Schedule Schedule::CreateInnkeeperSchedule(const LocationId& tavern) {
    Schedule sched;
    sched.AddEntry({1, 0, 7, 30, ActivityType::Sleeping, tavern, "Sleeping upstairs at the tavern", 0.9f});
    sched.AddEntry({7, 30, 12, 0, ActivityType::Working, tavern, "Baking bread and brewing spiced stew", 0.8f});
    sched.AddEntry({12, 0, 18, 0, ActivityType::Trading, tavern, "Serving midday travelers & cleaning mugs", 0.85f});
    sched.AddEntry({18, 0, 19, 30, ActivityType::Socializing, "town_square", "Inviting villagers to the tavern", 0.8f});
    sched.AddEntry({19, 30, 1, 0, ActivityType::Trading, tavern, "Hosting lively tavern night", 0.9f});
    return sched;
}

Schedule Schedule::CreateLookoutSchedule(const LocationId& watchtower, const LocationId& pier) {
    Schedule sched;
    sched.AddEntry({23, 0, 6, 30, ActivityType::Sleeping, watchtower, "Resting at NE Guardhouse", 0.9f});
    sched.AddEntry({6, 30, 12, 0, ActivityType::Patrolling, watchtower, "Watching coast & northeast approach", 0.85f});
    sched.AddEntry({12, 0, 13, 0, ActivityType::Eating, pier, "Midday rations by the harbor", 0.75f});
    sched.AddEntry({13, 0, 17, 30, ActivityType::Patrolling, pier, "Checking North Fishing Piers & boats", 0.8f});
    sched.AddEntry({17, 30, 19, 30, ActivityType::Socializing, "town_square", "Reporting coast news at Town Square", 0.8f});
    sched.AddEntry({19, 30, 23, 0, ActivityType::Patrolling, "guard_barracks", "Evening garrison watch", 0.85f});
    return sched;
}

} // namespace LivingRealms
