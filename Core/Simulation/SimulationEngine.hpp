#pragma once

#include "Core/Common/Types.hpp"
#include "Core/Economy/TransactionSystem.hpp"
#include "Core/NPC/NPC.hpp"
#include "Core/World/Location.hpp"
#include "Core/World/WorldClock.hpp"
#include <functional>
#include <random>
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

struct ChronicleEntry {
    uint64_t id{0};
    SimTick tick{0};
    std::string formattedTime;
    std::string category; // "chat", "gossip", "trade", "refusal", "argument", "event", "decision"
    NPCId speakerId{0};
    NPCId listenerId{0};
    std::string speakerName;
    std::string listenerName;
    std::string text;
    std::string locationId;
    float mood{0.0f}; // -1.0 to +1.0
};

struct SpeechState {
    uint64_t entryId{0};
    std::string text;
    SimTick tick{0};
    NPCId partnerId{0};
    std::string category;
};

struct QuestEntry {
    int id{0};
    std::string title;
    std::string description;
    NPCId giverId{0};
    std::string targetLocation;
    std::string requiredItem;
    int rewardCopper{25};
    bool accepted{false};
    bool completed{false};
};

struct SimulationMetrics {
    SimTick totalTicksElapsed{0};
    uint64_t totalNPCUpdates{0};
    uint64_t totalEconomicTransactions{0};
    uint64_t totalConversations{0};
    uint64_t totalGossipShares{0};
    uint64_t totalTradeRefusals{0};
    uint64_t totalArguments{0};
    uint64_t totalWorldEvents{0};
    uint64_t totalScheduleDeviations{0};
    bool invariantViolationDetected{false};
    std::string lastErrorMessage;
};

class SimulationEngine {
public:
    SimulationEngine(uint32_t randomSeed = 1337);

    // Setup
    void InitializeDefaultVillagers();
    void AddNPC(NPCPtr npc);
    NPCPtr GetNPC(NPCId id) const;
    NPCPtr GetNPCByName(const std::string& name) const;
    const std::vector<NPCPtr>& GetAllNPCs() const { return m_npcList; }

    // World, Clock & Treasury
    WorldClock& GetClock() { return m_clock; }
    const WorldClock& GetClock() const { return m_clock; }
    void SetClockTicks(SimTick ticks);

    VillageTreasury& GetTreasury() { return m_treasury; }
    const VillageTreasury& GetTreasury() const { return m_treasury; }

    // Stepping
    void Step(SimTick deltaMinutes = 1);
    void RunMinutes(SimTick minutes);
    void RunDays(uint32_t days);

    // Invariant verification (Strict Rule 10, 11, 12 checks)
    bool VerifyInvariants() const;

    const SimulationMetrics& GetMetrics() const { return m_metrics; }

    // Emergent Chronicle, Speech, World Events & Debug Controls
    const std::vector<ChronicleEntry>& GetChronicle() const { return m_chronicle; }
    const SpeechState* GetLastSpeech(NPCId id) const;
    const std::string& GetWeather() const { return m_weather; }
    float GetMarketPriceMultiplier() const { return m_marketPriceMult; }
    NPCId GetSickNpcId() const;
    uint32_t GetSeed() const { return m_seed; }
    bool IsRunComplete() const { return m_metrics.totalTicksElapsed >= TARGET_RUN_MINUTES; }
    static constexpr SimTick TARGET_RUN_MINUTES = 4800; // 2 real hours at 1 game-min / 1.5s

    void TriggerRandomWorldEvent();
    void TriggerEncounter(NPCId aId, NPCId bId);
    void ReportPlayerAction(const std::string& actionTag, const std::string& locationId);
    void SetLiveWorldPositionsEnabled(bool enabled) { m_hasLiveWorldPositions = enabled; }
    void LogChronicle(const std::string& category, NPCId speakerId, NPCId listenerId,
                      const std::string& text, const std::string& locationId, float mood = 0.0f);

    // Player Economy, Quests & Direct NPC Interaction
    const Wallet& GetPlayerWallet() const { return m_playerWallet; }
    const Inventory& GetPlayerInventory() const { return m_playerInventory; }
    const std::vector<QuestEntry>& GetQuests() const { return m_quests; }
    int GetCompletedQuestCount() const { return m_completedQuests; }
    std::string PlayerTalkToNPC(NPCId id);
    bool PlayerGiftNPC(NPCId id, int copperAmount = 10);
    bool PlayerSpreadRumorToNPC(NPCId id);
    bool PlayerBuyFromNPC(NPCId id, const std::string& itemId);
    bool PlayerSellToNPC(NPCId id, const std::string& itemId);
    bool PlayerDoWork(const std::string& jobType);
    bool PlayerAcceptQuest(int questId);
    bool PlayerCompleteQuest(int questId);

    // Export entire world state as JSON (for Godot 3D visualizer)
    std::string ExportWorldStateJson() const;

private:
    void ExecuteRoutineForNPC(NPCPtr npc);
    void ProcessEconomyAndSalaries();
    void ProcessSocialEncounters();
    void ProcessWorldEvents();
    void ResolveEncounter(NPCPtr a, NPCPtr b);

    uint32_t m_seed;
    std::mt19937 m_rng;
    WorldClock m_clock;
    VillageTreasury m_treasury;
    std::vector<NPCPtr> m_npcList;
    std::unordered_map<NPCId, NPCPtr> m_npcMap;
    SimulationMetrics m_metrics;

    // Emergent simulation state
    std::string m_weather{"Clear"};
    float m_marketPriceMult{1.0f};
    std::unordered_map<NPCId, SimTick> m_sickUntilByNpc;
    SimTick m_nextEventTick{180};
    bool m_hasLiveWorldPositions{false};
    uint64_t m_lastEconomyHourKey{UINT64_MAX};
    uint64_t m_nextChronicleId{1};
    std::vector<ChronicleEntry> m_chronicle;
    std::unordered_map<NPCId, SpeechState> m_lastSpeech;
    std::unordered_map<uint64_t, SimTick> m_pairCooldown;
    std::unordered_map<NPCId, SimTick> m_overrideUntilTick;
    std::unordered_map<NPCId, LocationId> m_overrideLoc;
    std::unordered_map<NPCId, ActivityType> m_overrideAct;
    std::unordered_map<NPCId, std::string> m_overrideDetail;

    // Player state
    Wallet m_playerWallet{150};
    Inventory m_playerInventory{60.0f};
    std::vector<QuestEntry> m_quests;
    int m_completedQuests{0};
};

} // namespace LivingRealms

