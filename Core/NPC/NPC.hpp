#pragma once

#include "Core/Common/Types.hpp"
#include "Core/Common/Vector3.hpp"
#include "Core/Economy/Inventory.hpp"
#include "Core/Memory/Memory.hpp"
#include "Core/NPC/Identity.hpp"
#include "Core/NPC/Needs.hpp"
#include "Core/NPC/Personality.hpp"
#include "Core/NPC/Wallet.hpp"
#include "Core/Relationships/Relationship.hpp"
#include "Core/Schedules/Schedule.hpp"
#include <memory>
#include <string>

namespace LivingRealms {

class ActionStateMachine;

class NPC {
public:
    NPC(const Identity& identity,
        const Personality& personality,
        const Wallet& wallet,
        const LocationId& initialLocation);
    ~NPC();

    void Update(SimTick deltaMinutes, uint32_t currentHour = 12, uint32_t currentMinute = 0, float locationSafety = 1.0f);

    // Subsystem Getters
    const Identity& GetIdentity() const { return m_identity; }
    const Personality& GetPersonality() const { return m_personality; }
    const Needs& GetNeeds() const { return m_needs; }
    Needs& GetNeeds() { return m_needs; }
    const Wallet& GetWallet() const { return m_wallet; }
    Wallet& GetWallet() { return m_wallet; }
    const Inventory& GetInventory() const { return m_inventory; }
    Inventory& GetInventory() { return m_inventory; }
    const Schedule& GetSchedule() const { return m_schedule; }
    Schedule& GetSchedule() { return m_schedule; }
    const RelationshipManager& GetRelationships() const { return m_relationships; }
    RelationshipManager& GetRelationships() { return m_relationships; }
    const MemoryBank& GetMemoryBank() const { return m_memoryBank; }
    MemoryBank& GetMemoryBank() { return m_memoryBank; }

    const LocationId& GetCurrentLocationId() const { return m_currentLocationId; }
    const Vector3& GetPosition() const { return m_position; }
    const Vector3& GetTargetPosition() const { return m_targetPosition; }
    ActivityType GetCurrentActivity() const { return m_currentActivity; }
    const std::string& GetActivityDetail() const { return m_activityDetail; }

    // Setters
    void SetLocation(const LocationId& locId, const Vector3& pos, bool snapPosition = true);
    void SetActivity(ActivityType activity, const std::string& detail = "");
    void SetPosition(const Vector3& pos) { m_position = pos; }
    void SetSchedule(const Schedule& schedule) { m_schedule = schedule; }

    ActionStateMachine* GetStateMachine() { return m_stateMachine.get(); }

    // Diagnostic & Serialization
    std::string ToJson() const;
    std::string GetStatusSummary() const;

private:
    Identity m_identity;
    Personality m_personality;
    Needs m_needs;
    Wallet m_wallet;
    Inventory m_inventory;
    Schedule m_schedule;
    RelationshipManager m_relationships;
    MemoryBank m_memoryBank;
    std::unique_ptr<ActionStateMachine> m_stateMachine;

    LocationId m_currentLocationId;
    Vector3 m_position;
    Vector3 m_targetPosition;
    ActivityType m_currentActivity{ActivityType::Idle};
    std::string m_activityDetail{"Resting quietly"};
};

using NPCPtr = std::shared_ptr<NPC>;

} // namespace LivingRealms
