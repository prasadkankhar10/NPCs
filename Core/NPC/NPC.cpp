#include "Core/NPC/NPC.hpp"
#include "Core/AI/ActionStateMachine.hpp"
#include <iomanip>
#include <sstream>

namespace LivingRealms {

NPC::NPC(const Identity& identity,
         const Personality& personality,
         const Wallet& wallet,
         const LocationId& initialLocation)
    : m_identity(identity),
      m_personality(personality),
      m_needs(),
      m_wallet(wallet),
      m_inventory(40.0f),
      m_relationships(identity.id),
      m_memoryBank(identity.id),
      m_currentLocationId(initialLocation) {
    m_personality.Clamp();
    m_stateMachine = std::make_unique<ActionStateMachine>(this);
}

NPC::~NPC() = default;

void NPC::Update(SimTick deltaMinutes, uint32_t currentHour, uint32_t currentMinute, float locationSafety) {
    if (m_stateMachine) {
        m_stateMachine->Update(deltaMinutes, currentHour, currentMinute);
    }
    m_needs.Update(deltaMinutes, m_currentActivity, locationSafety);
}

void NPC::SetLocation(const LocationId& locId, const Vector3& pos, bool snapPosition) {
    m_currentLocationId = locId;
    m_targetPosition = pos;
    if (snapPosition) {
        m_position = pos;
    }
}

void NPC::SetActivity(ActivityType activity, const std::string& detail) {
    m_currentActivity = activity;
    if (!detail.empty()) {
        m_activityDetail = detail;
    } else {
        m_activityDetail = ActivityTypeToString(activity);
    }
}

std::string NPC::ToJson() const {
    std::ostringstream ss;
    ss << "{\n"
       << "  \"id\": " << m_identity.id << ",\n"
       << "  \"name\": \"" << m_identity.name << "\",\n"
       << "  \"age\": " << m_identity.age << ",\n"
       << "  \"occupation\": \"" << OccupationToString(m_identity.occupation) << "\",\n"
       << "  \"home\": \"" << m_identity.homeLocationId << "\",\n"
       << "  \"workplace\": \"" << m_identity.workplaceLocationId << "\",\n"
       << "  \"shortTermGoal\": \"" << m_identity.shortTermGoal << "\",\n"
       << "  \"longTermGoal\": \"" << m_identity.longTermGoal << "\",\n"
       << "  \"personality\": {\n"
       << "    \"hardworking\": " << m_personality.hardworking << ",\n"
       << "    \"honesty\": " << m_personality.honesty << ",\n"
       << "    \"courage\": " << m_personality.courage << ",\n"
       << "    \"greed\": " << m_personality.greed << ",\n"
       << "    \"sociability\": " << m_personality.sociability << ",\n"
       << "    \"aggression\": " << m_personality.aggression << ",\n"
       << "    \"curiosity\": " << m_personality.curiosity << "\n"
       << "  },\n"
       << "  \"needs\": {\n"
       << "    \"hunger\": " << m_needs.GetHunger() << ",\n"
       << "    \"energy\": " << m_needs.GetEnergy() << ",\n"
       << "    \"social\": " << m_needs.GetSocial() << ",\n"
       << "    \"safety\": " << m_needs.GetSafety() << "\n"
       << "  },\n"
       << "  \"wallet\": {\n"
       << "    \"copper\": " << m_wallet.GetBalance() << ",\n"
       << "    \"gold\": " << m_wallet.GetGold() << ",\n"
       << "    \"formatted\": \"" << m_wallet.GetFormattedBalance() << "\"\n"
       << "  },\n"
       << "  \"location\": {\n"
       << "    \"id\": \"" << m_currentLocationId << "\",\n"
       << "    \"x\": " << m_position.x << ",\n"
       << "    \"y\": " << m_position.y << ",\n"
       << "    \"z\": " << m_position.z << "\n"
       << "  },\n"
       << "  \"activity\": {\n"
       << "    \"type\": \"" << ActivityTypeToString(m_currentActivity) << "\",\n"
       << "    \"detail\": \"" << m_activityDetail << "\"\n"
       << "  },\n"
       << "  \"inventory\": {\n"
       << "    \"weight\": " << m_inventory.GetCurrentWeight() << ",\n"
       << "    \"summary\": \"" << m_inventory.GetFormattedSummary() << "\"\n"
       << "  }\n"
       << "}";
    return ss.str();
}

std::string NPC::GetStatusSummary() const {
    std::ostringstream ss;
    ss << "[" << m_identity.name << " (" << OccupationToString(m_identity.occupation) << ")] "
       << "Loc: " << m_currentLocationId << " | "
       << "Act: " << ActivityTypeToString(m_currentActivity) << " (" << m_activityDetail << ") | "
       << "Bal: " << m_wallet.GetFormattedBalance() << " | "
       << "Inv: " << m_inventory.GetFormattedSummary() << " | "
       << m_needs.GetSummary();
    return ss.str();
}

} // namespace LivingRealms
