#include "Core/Simulation/SimulationEngine.hpp"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <iostream>
#include <sstream>

namespace LivingRealms {

SimulationEngine::SimulationEngine(uint32_t randomSeed)
    : m_seed(randomSeed),
      m_rng(randomSeed),
      m_clock(0) {
    InitializeDefaultVillagers();
    for (auto& npc : m_npcList) {
        ExecuteRoutineForNPC(npc);
    }
    m_nextEventTick = 120 + (m_rng() % 240);
    LogChronicle("event", 0, 0, "Day 1 Storyline: 10 villagers awaken across the city, castle, farms, piers, and watchtower; everyone converges at Town Square at 18:00 (seed #" + std::to_string(m_seed) + ").", "town_square", 0.25f);
}

void SimulationEngine::InitializeDefaultVillagers() {
    m_npcList.clear();
    m_npcMap.clear();

    const auto& locReg = LocationRegistry::Instance();

    // 1. Karan - Blacksmith
    {
        Identity id{1, "Karan", 35, Occupation::Blacksmith, "residential_karan", "blacksmith_workshop",
                    "Complete customer orders", "Expand his workshop and become the most respected blacksmith in the village"};
        Personality pers(0.85f, 0.75f, 0.65f, 0.45f, 0.45f, 0.30f, 0.50f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(35), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateBlacksmithSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("iron_ore", 4);
        npc->GetInventory().AddItem("charcoal", 4);
        npc->GetInventory().AddItem("blacksmith_hammer", 1);
        npc->GetInventory().AddItem("iron_sickle", 1);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 2. Aditya - Farmer
    {
        Identity id{2, "Aditya", 28, Occupation::Farmer, "farmhouse", "farm_fields",
                    "Maintain sufficient food production", "Expand farmland and purchase livestock"};
        Personality pers(0.80f, 0.85f, 0.55f, 0.30f, 0.75f, 0.15f, 0.60f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(12), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateFarmerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("wheat_grain", 10);
        npc->GetInventory().AddItem("spiced_lentils", 6);
        npc->GetInventory().AddItem("iron_hoe", 1);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 3. Omkar - Merchant
    {
        Identity id{3, "Omkar", 42, Occupation::Merchant, "residential_omkar", "marketplace",
                    "Increase daily trading profit", "Become the wealthiest merchant in the region"};
        Personality pers(0.70f, 0.55f, 0.50f, 0.85f, 0.90f, 0.30f, 0.70f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(60), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateMerchantSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("silk_cloth", 2);
        npc->GetInventory().AddItem("spice_jar", 4);
        npc->GetInventory().AddItem("cooked_meal", 4);
        npc->GetInventory().AddItem("healing_salve", 1);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 4. Aishwarya - Healer
    {
        Identity id{4, "Aishwarya", 30, Occupation::Healer, "residential_aishwarya", "healing_house",
                    "Maintain enough medical supplies", "Establish a respected healing practice"};
        Personality pers(0.75f, 0.90f, 0.65f, 0.15f, 0.80f, 0.10f, 0.80f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(25), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateHealerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("medicinal_herbs", 8);
        npc->GetInventory().AddItem("healing_salve", 2);
        npc->GetInventory().AddItem("fever_tonic", 1);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 5. Prashant - Village Guard
    {
        Identity id{5, "Prashant", 33, Occupation::Guard, "residential_prashant", "guard_barracks",
                    "Maintain village safety", "Become the most trusted guard"};
        Personality pers(0.85f, 0.85f, 0.90f, 0.25f, 0.55f, 0.35f, 0.40f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(20), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateGuardSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("guard_spear", 1);
        npc->GetInventory().AddItem("guard_shield", 1);
        npc->GetInventory().AddItem("cooked_meal", 3);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 6. Raja Vikramaditya - King (Western Castle)
    {
        Identity id{6, "Raja Vikramaditya", 48, Occupation::Merchant, "castle_keep", "castle_keep",
                    "Oversee village prosperity", "Unite the island realm"};
        Personality pers(0.75f, 0.80f, 0.85f, 0.35f, 0.70f, 0.25f, 0.70f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(250), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateKingSchedule(id.homeLocationId));
        npc->GetInventory().AddItem("cooked_meal", 4);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 7. Ramesh - South Farmer
    {
        Identity id{7, "Ramesh", 26, Occupation::Farmer, "south_farmhouse", "farm_fields",
                    "Tend the South Cabbage & Pumpkin fields", "Grow the finest harvest"};
        Personality pers(0.85f, 0.80f, 0.55f, 0.25f, 0.70f, 0.15f, 0.60f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(10), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateFarmerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("wheat_grain", 6);
        npc->GetInventory().AddItem("spiced_lentils", 4);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 8. Meera - SE Farmer
    {
        Identity id{8, "Meera", 24, Occupation::Farmer, "farmhouse", "farm_fields",
                    "Harvest SE Sunflowers & Wheat", "Build a thriving orchard"};
        Personality pers(0.82f, 0.88f, 0.50f, 0.20f, 0.85f, 0.10f, 0.75f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(12), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateFarmerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("wheat_grain", 8);
        npc->GetInventory().AddItem("cooked_meal", 2);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 9. Baldev - Tavern Innkeeper
    {
        Identity id{9, "Baldev", 45, Occupation::Merchant, "tavern", "tavern",
                    "Keep the tavern warm and stocked", "Make the inn famous across the sea"};
        Personality pers(0.75f, 0.72f, 0.55f, 0.55f, 0.95f, 0.20f, 0.65f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(40), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateInnkeeperSchedule(id.homeLocationId));
        npc->GetInventory().AddItem("cooked_meal", 10);
        npc->GetInventory().AddItem("spiced_lentils", 6);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 10. Arjun - NE Watchtower & Pier Lookout
    {
        Identity id{10, "Arjun", 29, Occupation::Guard, "ne_watchtower", "north_pier",
                    "Watch the north coast and fishing piers", "Protect every ship & traveler"};
        Personality pers(0.80f, 0.82f, 0.88f, 0.20f, 0.60f, 0.30f, 0.55f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(18), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateLookoutSchedule("ne_watchtower", "north_pier"));
        npc->GetInventory().AddItem("cooked_meal", 3);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 11. Dev - Apprentice Blacksmith
    {
        Identity id{11, "Dev", 22, Occupation::Blacksmith, "residential_karan", "blacksmith_workshop",
                    "Master iron forging", "Become a renowned armorer"};
        Personality pers(0.80f, 0.78f, 0.60f, 0.30f, 0.65f, 0.25f, 0.70f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(14), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateBlacksmithSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("iron_ore", 2);
        npc->GetInventory().AddItem("charcoal", 2);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 12. Sita - Herbalist
    {
        Identity id{12, "Sita", 27, Occupation::Healer, "healing_house_2", "healing_house_2",
                    "Brew herbal remedies", "Heal every sick villager"};
        Personality pers(0.78f, 0.88f, 0.55f, 0.15f, 0.82f, 0.10f, 0.85f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(18), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateHealerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("medicinal_herbs", 5);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 13. Kabir - East Vineyard Farmer
    {
        Identity id{13, "Kabir", 31, Occupation::Farmer, "farmhouse", "farm_fields",
                    "Tend the East Vineyard", "Produce the sweetest grapes"};
        Personality pers(0.82f, 0.76f, 0.50f, 0.35f, 0.72f, 0.18f, 0.55f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(11), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateFarmerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("wheat_grain", 4);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 14. Priya - South Pumpkin Farmer
    {
        Identity id{14, "Priya", 25, Occupation::Farmer, "south_farmhouse", "farm_fields",
                    "Grow South Farm pumpkins", "Feed the entire southern quarter"};
        Personality pers(0.84f, 0.85f, 0.52f, 0.22f, 0.80f, 0.12f, 0.65f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(11), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateFarmerSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("spiced_lentils", 4);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 15. Gopal - Spice Trader
    {
        Identity id{15, "Gopal", 38, Occupation::Merchant, "residential_omkar", "marketplace",
                    "Sell exotic spices", "Open a caravan route"};
        Personality pers(0.72f, 0.60f, 0.45f, 0.78f, 0.88f, 0.25f, 0.72f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(45), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateMerchantSchedule(id.homeLocationId, id.workplaceLocationId));
        npc->GetInventory().AddItem("cooked_meal", 3);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 16. Tara - Tavern Server
    {
        Identity id{16, "Tara", 23, Occupation::Merchant, "tavern", "tavern",
                    "Serve guests at the Tavern", "Keep everyone in high spirits"};
        Personality pers(0.76f, 0.82f, 0.50f, 0.35f, 0.94f, 0.15f, 0.68f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(22), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateInnkeeperSchedule(id.homeLocationId));
        npc->GetInventory().AddItem("cooked_meal", 5);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 17. Vikram - Castle Gate Captain
    {
        Identity id{17, "Vikram", 36, Occupation::Guard, "castle_gate", "castle_keep",
                    "Guard the Castle Drawbridge", "Defend the Royal Keep"};
        Personality pers(0.88f, 0.84f, 0.92f, 0.20f, 0.50f, 0.40f, 0.45f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(24), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateGuardSchedule(id.homeLocationId, id.workplaceLocationId));
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 18. Rohan - South Bridge Sentry
    {
        Identity id{18, "Rohan", 27, Occupation::Guard, "guard_barracks", "guard_barracks",
                    "Patrol the South Bridge & Farms", "Keep trade roads safe"};
        Personality pers(0.82f, 0.80f, 0.86f, 0.25f, 0.62f, 0.32f, 0.50f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(19), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateGuardSchedule(id.homeLocationId, id.workplaceLocationId));
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 19. Leela - Island Explorer & Courier
    {
        Identity id{19, "Leela", 26, Occupation::Merchant, "north_pier", "north_pier",
                    "Deliver dispatches across the island", "Chart every sea route"};
        Personality pers(0.79f, 0.84f, 0.78f, 0.30f, 0.86f, 0.20f, 0.95f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(28), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateLookoutSchedule("north_pier", "marketplace"));
        npc->GetInventory().AddItem("cooked_meal", 2);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }

    // 20. Kavya - Royal Courtier
    {
        Identity id{20, "Kavya", 28, Occupation::Merchant, "castle_keep", "castle_keep",
                    "Advise Raja Vikramaditya", "Maintain order in the realm"};
        Personality pers(0.85f, 0.75f, 0.72f, 0.45f, 0.66f, 0.28f, 0.75f);
        auto npc = std::make_shared<NPC>(id, pers, Wallet::FromGold(90), id.homeLocationId);
        npc->SetSchedule(Schedule::CreateKingSchedule(id.homeLocationId));
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) npc->SetPosition(loc->coordinates);
        AddNPC(npc);
    }
    // Initialize Player Inventory & Dynamic Quests
    m_playerInventory.AddItem("cooked_meal", 2);
    m_playerInventory.AddItem("medicinal_herbs", 1);
    m_quests = {
        {1, "Gather Forest Herbs", "Bring medicinal herbs to Aishwarya at the Healing House.", 4, "healing_house", "medicinal_herbs", 35, false, false},
        {2, "Deliver Harvest Grain", "Deliver wheat_grain to Omkar at the Marketplace.", 3, "marketplace", "wheat_grain", 30, false, false},
        {3, "Forge Assistance", "Help Karan at the Blacksmith Forge (use Work -> Forge) and deliver an iron_sickle.", 1, "blacksmith_workshop", "iron_sickle", 50, false, false},
        {4, "Royal Inspection", "Check in with Raja Vikramaditya at Town Square or the Castle Keep.", 6, "castle_keep", "", 40, false, false},
    };

    // Baseline Relationships
    auto karan = GetNPC(1), aditya = GetNPC(2), omkar = GetNPC(3), aishwarya = GetNPC(4), prashant = GetNPC(5);
    if (karan && aditya && omkar && aishwarya && prashant) {
        karan->GetRelationships().SetRelationship(Relationship(2, 0.75f, 0.70f, 0.05f, 0.70f));
        aditya->GetRelationships().SetRelationship(Relationship(1, 0.75f, 0.70f, 0.05f, 0.80f));
        omkar->GetRelationships().SetRelationship(Relationship(1, 0.43f, 0.45f, 0.05f, 0.55f));
        karan->GetRelationships().SetRelationship(Relationship(3, 0.45f, 0.45f, 0.05f, 0.55f));
        omkar->GetRelationships().SetRelationship(Relationship(2, 0.46f, 0.48f, 0.03f, 0.52f));
        aditya->GetRelationships().SetRelationship(Relationship(3, 0.47f, 0.50f, 0.03f, 0.55f));

        karan->GetRelationships().SetRelationship(Relationship(4, 0.88f, 0.78f, 0.0f, 0.85f));
        aishwarya->GetRelationships().SetRelationship(Relationship(1, 0.72f, 0.68f, 0.0f, 0.72f));
        aditya->GetRelationships().SetRelationship(Relationship(4, 0.90f, 0.82f, 0.0f, 0.88f));
        aishwarya->GetRelationships().SetRelationship(Relationship(2, 0.76f, 0.72f, 0.0f, 0.75f));
        omkar->GetRelationships().SetRelationship(Relationship(4, 0.78f, 0.68f, 0.0f, 0.74f));
        aishwarya->GetRelationships().SetRelationship(Relationship(3, 0.62f, 0.58f, 0.0f, 0.60f));
        prashant->GetRelationships().SetRelationship(Relationship(4, 0.86f, 0.74f, 0.0f, 0.80f));
        aishwarya->GetRelationships().SetRelationship(Relationship(5, 0.82f, 0.70f, 0.05f, 0.82f));

        karan->GetRelationships().SetRelationship(Relationship(5, 0.78f, 0.60f, 0.10f, 0.82f));
        prashant->GetRelationships().SetRelationship(Relationship(1, 0.68f, 0.58f, 0.02f, 0.70f));
        aditya->GetRelationships().SetRelationship(Relationship(5, 0.80f, 0.65f, 0.08f, 0.80f));
        prashant->GetRelationships().SetRelationship(Relationship(2, 0.72f, 0.62f, 0.02f, 0.72f));
        omkar->GetRelationships().SetRelationship(Relationship(5, 0.70f, 0.55f, 0.12f, 0.75f));
        prashant->GetRelationships().SetRelationship(Relationship(3, 0.54f, 0.50f, 0.02f, 0.58f));
    }
}

void SimulationEngine::SetClockTicks(SimTick ticks) {
    m_clock = WorldClock(ticks);
    m_lastEconomyHourKey = UINT64_MAX;
    m_pairCooldown.clear();
    m_overrideUntilTick.clear();
    m_nextEventTick = ticks + 120 + (m_rng() % 240);
}

void SimulationEngine::AddNPC(NPCPtr npc) {
    if (!npc) return;
    m_npcList.push_back(npc);
    m_npcMap[npc->GetIdentity().id] = npc;
}

NPCPtr SimulationEngine::GetNPC(NPCId id) const {
    auto it = m_npcMap.find(id);
    if (it != m_npcMap.end()) return it->second;
    return nullptr;
}

NPCPtr SimulationEngine::GetNPCByName(const std::string& name) const {
    for (const auto& npc : m_npcList) {
        if (npc->GetIdentity().name == name) return npc;
    }
    return nullptr;
}

void SimulationEngine::ExecuteRoutineForNPC(NPCPtr npc) {
    const auto& locReg = LocationRegistry::Instance();
    uint32_t hour = m_clock.GetHour();
    uint32_t minute = m_clock.GetMinute();
    const auto& id = npc->GetIdentity();
    SimTick nowTick = m_clock.GetTotalTicks();

    auto ovIt = m_overrideUntilTick.find(id.id);
    if (ovIt != m_overrideUntilTick.end() && nowTick < ovIt->second) {
        npc->SetActivity(m_overrideAct[id.id], m_overrideDetail[id.id]);
        if (const auto* loc = locReg.GetLocation(m_overrideLoc[id.id])) {
            npc->SetLocation(m_overrideLoc[id.id], loc->coordinates, !m_hasLiveWorldPositions);
        }
        return;
    }

    auto& needs = npc->GetNeeds();
    auto sickIt = m_sickUntilByNpc.find(id.id);
    if (sickIt != m_sickUntilByNpc.end() && nowTick < sickIt->second && id.id != 4) {
        static const char* CLINICS[] = {"healing_house", "healing_house_2", "healing_house_3"};
        LocationId bestClinic = "healing_house";
        float bestDistSq = 1e12f;
        const auto& curPos = npc->GetPosition();
        for (const char* cid : CLINICS) {
            if (const auto* cloc = locReg.GetLocation(cid)) {
                float dx = cloc->coordinates.x - curPos.x;
                float dz = cloc->coordinates.z - curPos.z;
                float d2 = dx * dx + dz * dz;
                if (d2 < bestDistSq) { bestDistSq = d2; bestClinic = cid; }
            }
        }
        m_overrideUntilTick[id.id] = nowTick + 60;
        m_overrideLoc[id.id] = bestClinic;
        m_overrideAct[id.id] = ActivityType::Resting;
        m_overrideDetail[id.id] = "Seeking treatment from Aishwarya for fever";
        m_metrics.totalScheduleDeviations++;
        LogChronicle("decision", id.id, 4, id.name + " feels feverish and heads to " + bestClinic + ".", bestClinic, -0.3f);
        if (const auto* loc = locReg.GetLocation(bestClinic)) {
            npc->SetLocation(bestClinic, loc->coordinates, !m_hasLiveWorldPositions);
        }
        npc->SetActivity(ActivityType::Resting, m_overrideDetail[id.id]);
        return;
    }
    if (needs.GetHunger() > 82.0f && hour >= 6 && hour <= 19) {
        LocationId foodLoc = (id.id == 3 || hour >= 18) ? "tavern" : "marketplace";
        m_overrideUntilTick[id.id] = nowTick + 45;
        m_overrideLoc[id.id] = foodLoc;
        m_overrideAct[id.id] = ActivityType::Eating;
        m_overrideDetail[id.id] = "Left routine early to find food";
        m_metrics.totalScheduleDeviations++;
        LogChronicle("decision", id.id, 0, id.name + " got very hungry and detoured to " + foodLoc + ".", foodLoc, -0.2f);
        if (const auto* loc = locReg.GetLocation(foodLoc)) {
            npc->SetLocation(foodLoc, loc->coordinates, !m_hasLiveWorldPositions);
        }
        npc->SetActivity(ActivityType::Eating, m_overrideDetail[id.id]);
        return;
    }
    if (needs.GetEnergy() < 15.0f && npc->GetCurrentActivity() != ActivityType::Sleeping) {
        m_overrideUntilTick[id.id] = nowTick + 90;
        m_overrideLoc[id.id] = id.homeLocationId;
        m_overrideAct[id.id] = ActivityType::Sleeping;
        m_overrideDetail[id.id] = "Exhausted — returning home early to rest";
        m_metrics.totalScheduleDeviations++;
        LogChronicle("decision", id.id, 0, id.name + " is exhausted and heads home early to rest.", id.homeLocationId, -0.15f);
        if (const auto* loc = locReg.GetLocation(id.homeLocationId)) {
            npc->SetLocation(id.homeLocationId, loc->coordinates, !m_hasLiveWorldPositions);
        }
        npc->SetActivity(ActivityType::Sleeping, m_overrideDetail[id.id]);
        return;
    }

    if (const auto* entry = npc->GetSchedule().GetPreferredEntry(hour, minute)) {
        if (m_weather == "Heavy Rain" && entry->targetLocationId == "farm_fields") {
            m_overrideUntilTick[id.id] = nowTick + 45;
            m_overrideLoc[id.id] = id.homeLocationId;
            m_overrideAct[id.id] = ActivityType::Resting;
            m_overrideDetail[id.id] = "Taking shelter from heavy rain at farmhouse";
            m_metrics.totalScheduleDeviations++;
            LogChronicle("decision", id.id, 0, id.name + " took shelter indoors from heavy rain.", id.homeLocationId, -0.15f);
            npc->SetActivity(ActivityType::Resting, m_overrideDetail[id.id]);
            if (const auto* loc = locReg.GetLocation(id.homeLocationId)) {
                npc->SetLocation(id.homeLocationId, loc->coordinates, !m_hasLiveWorldPositions);
            }
            return;
        }
        std::uniform_real_distribution<float> dist01(0.0f, 1.0f);
        if (hour >= 9 && hour <= 19 && needs.GetSocial() < 35.0f &&
            entry->preferredActivity != ActivityType::Socializing &&
            dist01(m_rng) < npc->GetPersonality().sociability * 0.03f) {
            LocationId spot = (m_weather == "Light Rain" || m_weather == "Heavy Rain" || dist01(m_rng) >= 0.65f) ? "tavern" : "town_square";
            m_overrideUntilTick[id.id] = nowTick + 35;
            m_overrideLoc[id.id] = spot;
            m_overrideAct[id.id] = ActivityType::Socializing;
            m_overrideDetail[id.id] = "Taking a spontaneous break to chat at " + spot;
            m_metrics.totalScheduleDeviations++;
            LogChronicle("decision", id.id, 0, id.name + " took an unplanned break to visit " + spot + ".", spot, 0.25f);
            if (const auto* loc = locReg.GetLocation(spot)) {
                npc->SetLocation(spot, loc->coordinates, !m_hasLiveWorldPositions);
            }
            npc->SetActivity(ActivityType::Socializing, m_overrideDetail[id.id]);
            return;
        }

        LocationId resolvedLoc = entry->targetLocationId;
        if (resolvedLoc == "farm_fields" && id.occupation == Occupation::Farmer) {
            static const char* FARM_FIELDS[] = {
                "farm_field_1", "farm_field_2", "farm_field_3", "farm_field_4",
                "farm_field_5", "farm_field_6", "farm_field_7", "farm_field_8"
            };
            size_t farmerRank = 0;
            for (const auto& other : m_npcList) {
                if (other && other->GetIdentity().occupation == Occupation::Farmer && other->GetIdentity().id < id.id) {
                    farmerRank++;
                }
            }
            if (farmerRank == 0) {
                resolvedLoc = FARM_FIELDS[m_clock.GetDay() % 3];
            } else {
                resolvedLoc = FARM_FIELDS[(farmerRank + m_clock.GetDay()) % 8];
            }
        }
        if (id.occupation == Occupation::Guard && entry->preferredActivity == ActivityType::Patrolling) {
            if (resolvedLoc == "marketplace") {
                static const char* PATROL_PTS[] = {"market_patrol_n", "market_patrol_e", "market_patrol_s", "market_patrol_w"};
                resolvedLoc = PATROL_PTS[(nowTick / 15) % 4];
            } else if (id.id == 17 && resolvedLoc == "castle_keep") {
                resolvedLoc = ((nowTick / 20) % 2 == 0) ? "castle_keep" : "castle_gate";
            } else if (id.id == 10 && resolvedLoc == "ne_watchtower") {
                resolvedLoc = ((nowTick / 25) % 2 == 0) ? "ne_watchtower" : "north_pier";
            } else if (id.id == 18 && resolvedLoc == "guard_barracks") {
                resolvedLoc = ((nowTick / 25) % 2 == 0) ? "guard_barracks" : "south_farmhouse";
            }
        }
        if (resolvedLoc == "healing_house" && id.occupation == Occupation::Healer) {
            if (hour < 10) resolvedLoc = "healing_house_3";
            else if (hour < 14) resolvedLoc = "healing_house";
            else resolvedLoc = "healing_house_2";
        }

        npc->SetActivity(entry->preferredActivity, entry->activityDetail);
        if (const auto* loc = locReg.GetLocation(resolvedLoc)) {
            npc->SetLocation(resolvedLoc, loc->coordinates, !m_hasLiveWorldPositions);
        }
        return;
    }

    npc->SetActivity(ActivityType::Idle, "Observing village life");
    if (const auto* loc = locReg.GetLocation(id.homeLocationId)) {
        npc->SetLocation(id.homeLocationId, loc->coordinates, !m_hasLiveWorldPositions);
    }
}

void SimulationEngine::ProcessEconomyAndSalaries() {
    uint32_t hour = m_clock.GetHour();
    SimTick currentTick = m_clock.GetTotalTicks();
    uint64_t hourKey = static_cast<uint64_t>(m_clock.GetDay()) * 24ULL + static_cast<uint64_t>(hour);
    if (hourKey == m_lastEconomyHourKey) return;
    m_lastEconomyHourKey = hourKey;

    if (hour == 8) {
        for (NPCId gid : {NPCId(5), NPCId(10), NPCId(17), NPCId(18)}) {
            if (auto guard = GetNPC(gid)) {
                if (m_treasury.GetWallet().CanAfford(50) &&
                    m_treasury.PaySalary(guard->GetWallet(), 50, guard->GetIdentity().name, currentTick)) {
                    m_metrics.totalEconomicTransactions++;
                }
            }
        }
    }
    if (hour == 10) {
        for (NPCId bsid : {NPCId(1), NPCId(11)}) {
            auto bs = GetNPC(bsid);
            if (bs && bs->GetCurrentActivity() == ActivityType::Working &&
                bs->GetInventory().HasItem("iron_ore", 2) && bs->GetInventory().HasItem("charcoal", 2)) {
                bs->GetInventory().RemoveItem("iron_ore", 2);
                bs->GetInventory().RemoveItem("charcoal", 2);
                bs->GetInventory().AddItem("iron_sickle", 1);
            }
        }
    }
    if (hour == 11) {
        for (NPCId fid : {NPCId(2), NPCId(7), NPCId(8), NPCId(13), NPCId(14)}) {
            if (auto f = GetNPC(fid)) {
                if (f->GetCurrentActivity() == ActivityType::Working) {
                    f->GetInventory().AddItem("wheat_grain", 2);
                    f->GetInventory().AddItem("spiced_lentils", 1);
                }
            }
        }
    }
    if (hour == 15) {
        for (NPCId hid : {NPCId(4), NPCId(12)}) {
            auto h = GetNPC(hid);
            if (h && h->GetCurrentActivity() == ActivityType::Working &&
                h->GetInventory().HasItem("medicinal_herbs", 2)) {
                h->GetInventory().RemoveItem("medicinal_herbs", 2);
                h->GetInventory().AddItem("healing_salve", 1);
            }
        }
    }
    if (hour >= 14 && hour < 17) {
        auto omkar = GetNPC(3);
        if (omkar) {
            auto karan = GetNPC(1);
            if (karan && karan->GetInventory().GetQuantity("iron_sickle") > 1 && omkar->GetWallet().CanAfford(45)) {
                if (TransactionSystem::Instance().ExecuteTrade(
                    "Omkar", omkar->GetWallet(), omkar->GetInventory(),
                    "Karan", karan->GetWallet(), karan->GetInventory(),
                    "iron_sickle", 1, 45, currentTick)) {
                    m_metrics.totalEconomicTransactions++;
                }
            }
            for (NPCId fid : {NPCId(2), NPCId(13), NPCId(14)}) {
                auto farmer = GetNPC(fid);
                if (farmer && farmer->GetInventory().GetQuantity("wheat_grain") > 5 && omkar->GetWallet().CanAfford(16)) {
                    if (TransactionSystem::Instance().ExecuteTrade(
                        "Omkar", omkar->GetWallet(), omkar->GetInventory(),
                        farmer->GetIdentity().name, farmer->GetWallet(), farmer->GetInventory(),
                        "wheat_grain", 2, 8, currentTick)) {
                        m_metrics.totalEconomicTransactions++;
                    }
                }
            }
            for (auto& buyer : m_npcList) {
                if (!buyer || buyer->GetIdentity().id == 3) continue;
                if (buyer->GetInventory().GetQuantity("cooked_meal") < 1 &&
                    buyer->GetWallet().CanAfford(12) && omkar->GetInventory().HasItem("cooked_meal", 1)) {
                    if (TransactionSystem::Instance().ExecuteTrade(
                        buyer->GetIdentity().name, buyer->GetWallet(), buyer->GetInventory(),
                        "Omkar", omkar->GetWallet(), omkar->GetInventory(),
                        "cooked_meal", 1, 12, currentTick)) {
                        m_metrics.totalEconomicTransactions++;
                    }
                }
            }
        }
    }
    for (auto& npc : m_npcList) {
        if (npc && npc->GetCurrentActivity() == ActivityType::Eating && npc->GetNeeds().GetHunger() > 25.0f) {
            if (npc->GetInventory().HasItem("cooked_meal", 1)) {
                npc->GetInventory().RemoveItem("cooked_meal", 1);
                npc->GetNeeds().Feed(40.0f);
            } else if (npc->GetInventory().HasItem("spiced_lentils", 1)) {
                npc->GetInventory().RemoveItem("spiced_lentils", 1);
                npc->GetNeeds().Feed(30.0f);
            } else if (npc->GetIdentity().id == 9 || npc->GetIdentity().id == 16) {
                npc->GetNeeds().Feed(25.0f);
            }
        }
    }
}

void SimulationEngine::Step(SimTick deltaMinutes) {
    const auto& locReg = LocationRegistry::Instance();
    uint32_t currentHour = m_clock.GetHour();
    uint32_t currentMinute = m_clock.GetMinute();

    for (auto& npc : m_npcList) {
        float safety = 0.9f;
        if (const auto* loc = locReg.GetLocation(npc->GetCurrentLocationId())) safety = loc->safetyRating;
        npc->Update(deltaMinutes, currentHour, currentMinute, safety);
        m_metrics.totalNPCUpdates++;
    }

    ProcessEconomyAndSalaries();
    m_clock.AdvanceTicks(deltaMinutes);
    m_metrics.totalTicksElapsed += deltaMinutes;

    for (auto it = m_sickUntilByNpc.begin(); it != m_sickUntilByNpc.end(); ) {
        if (m_clock.GetTotalTicks() >= it->second) {
            if (auto sick = GetNPC(it->first)) {
                LogChronicle("event", it->first, 4, sick->GetIdentity().name + " has recovered from fever.", sick->GetCurrentLocationId(), 0.4f);
            }
            m_overrideUntilTick.erase(it->first);
            it = m_sickUntilByNpc.erase(it);
        } else {
            ++it;
        }
    }

    for (auto& npc : m_npcList) ExecuteRoutineForNPC(npc);
    ProcessWorldEvents();
    ProcessSocialEncounters();
}

NPCId SimulationEngine::GetSickNpcId() const {
    SimTick now = m_clock.GetTotalTicks();
    for (const auto& kv : m_sickUntilByNpc) {
        if (now < kv.second) return kv.first;
    }
    return 0;
}

const SpeechState* SimulationEngine::GetLastSpeech(NPCId id) const {
    auto it = m_lastSpeech.find(id);
    if (it != m_lastSpeech.end()) return &it->second;
    return nullptr;
}

void SimulationEngine::LogChronicle(const std::string& category, NPCId speakerId, NPCId listenerId,
                                    const std::string& text, const std::string& locationId, float mood) {
    ChronicleEntry e;
    e.id = m_nextChronicleId++;
    e.tick = m_clock.GetTotalTicks();
    char buf[32];
    std::snprintf(buf, sizeof(buf), "D%u %02u:%02u", m_clock.GetDay(), m_clock.GetHour(), m_clock.GetMinute());
    e.formattedTime = buf;
    e.category = category;
    e.speakerId = speakerId;
    e.listenerId = listenerId;
    if (auto sp = GetNPC(speakerId)) e.speakerName = sp->GetIdentity().name;
    else e.speakerName = (speakerId == 0) ? "World" : "Player";
    if (auto ls = GetNPC(listenerId)) e.listenerName = ls->GetIdentity().name;
    e.text = text;
    e.locationId = locationId;
    e.mood = mood;
    m_chronicle.push_back(e);
    if (m_chronicle.size() > 250) m_chronicle.erase(m_chronicle.begin());
    if (speakerId != 0 && category != "decision") {
        m_lastSpeech[speakerId] = {e.id, text, e.tick, listenerId, category};
    }
}

void SimulationEngine::ProcessWorldEvents() {
    SimTick now = m_clock.GetTotalTicks();
    if (now < m_nextEventTick) return;
    TriggerRandomWorldEvent();
    std::uniform_int_distribution<int> gapDist(240, 480);
    m_nextEventTick = now + gapDist(m_rng);
}

void SimulationEngine::TriggerRandomWorldEvent() {
    if (m_npcList.empty()) return;
    m_metrics.totalWorldEvents++;
    std::uniform_int_distribution<int> evDist(0, 4);
    int roll = evDist(m_rng);
    SimTick now = m_clock.GetTotalTicks();

    switch (roll) {
        case 0: {
            const char* weathers[] = {"Clear", "Overcast", "Light Rain", "Heavy Rain"};
            std::string nextW = weathers[m_rng() % 4];
            if (nextW != m_weather) {
                m_weather = nextW;
                float mood = (nextW == "Clear") ? 0.3f : (nextW == "Heavy Rain" ? -0.35f : -0.05f);
                LogChronicle("event", 0, 0, "Weather shifted to " + m_weather + ".", "town_square", mood);
            } else {
                m_weather = "Clear";
                LogChronicle("event", 0, 0, "Skies cleared over the village.", "town_square", 0.3f);
            }
            if (m_weather == "Clear") m_marketPriceMult += (1.0f - m_marketPriceMult) * 0.25f;
            break;
        }
        case 1: {
            bool boom = (m_rng() % 2) == 0;
            if (boom) {
                m_marketPriceMult = std::max(0.70f, m_marketPriceMult - 0.14f);
                if (auto farmer = GetNPC(2)) farmer->GetInventory().AddItem("wheat_grain", 4);
                LogChronicle("event", 2, 0, "Bumper grain yield! Market prices ease.", "farm_fields", 0.5f);
            } else {
                m_marketPriceMult = std::min(1.50f, m_marketPriceMult + 0.14f);
                if (auto farmer = GetNPC(2)) {
                    int qty = farmer->GetInventory().GetQuantity("wheat_grain");
                    if (qty > 2) farmer->GetInventory().RemoveItem("wheat_grain", 2);
                }
                LogChronicle("event", 2, 0, "Grain spoilage reported — market prices rising!", "marketplace", -0.45f);
            }
            break;
        }
        case 2: {
            NPCId pick = m_npcList[m_rng() % m_npcList.size()]->GetIdentity().id;
            if (pick != 4) {
                m_sickUntilByNpc[pick] = now + 240;
                auto npc = GetNPC(pick);
                LogChronicle("event", pick, 4, npc->GetIdentity().name + " caught a sudden fever!", npc->GetCurrentLocationId(), -0.5f);
            } else {
                LogChronicle("event", 4, 0, "Aishwarya brewed extra healing tonics today.", "healing_house", 0.35f);
            }
            break;
        }
        case 3: {
            auto accuser = m_npcList[m_rng() % m_npcList.size()];
            auto subject = m_npcList[m_rng() % m_npcList.size()];
            if (accuser->GetIdentity().id != subject->GetIdentity().id) {
                GossipPiece gp;
                gp.originNPCId = accuser->GetIdentity().id;
                gp.subjectNPCId = subject->GetIdentity().id;
                gp.eventDescription = subject->GetIdentity().name + " was seen arguing near the market ledger";
                gp.timestamp = now;
                gp.confidence = 0.65f;
                gp.hopCount = 0;
                accuser->GetRelationships().AddGossip(gp);
                LogChronicle("gossip", accuser->GetIdentity().id, subject->GetIdentity().id,
                             "Rumor started: " + gp.eventDescription + ".", "marketplace", -0.35f);
            }
            break;
        }
        default: {
            m_marketPriceMult = std::clamp(m_marketPriceMult + 0.06f, 0.70f, 1.50f);
            if (auto omkar = GetNPC(3)) omkar->GetWallet().Deposit(25);
            if (auto karan = GetNPC(1)) {
                karan->GetInventory().AddItem("iron_ore", 2);
                karan->GetInventory().AddItem("charcoal", 2);
            }
            LogChronicle("event", 3, 0, "Traveling caravan visited the East Gate — restocked forge & brisk trade!", "marketplace", 0.6f);
            break;
        }
    }
}

void SimulationEngine::ProcessSocialEncounters() {
    SimTick now = m_clock.GetTotalTicks();
    for (size_t i = 0; i < m_npcList.size(); ++i) {
        auto a = m_npcList[i];
        if (!a || a->GetCurrentActivity() == ActivityType::Sleeping) continue;
        for (size_t j = i + 1; j < m_npcList.size(); ++j) {
            auto b = m_npcList[j];
            if (!b || b->GetCurrentActivity() == ActivityType::Sleeping) continue;

            uint64_t key = (static_cast<uint64_t>(a->GetIdentity().id) << 32) | b->GetIdentity().id;
            auto cdIt = m_pairCooldown.find(key);
            if (cdIt != m_pairCooldown.end() && now < cdIt->second) continue;

            // Require both same area AND physical proximity (<= 6.5m)
            if (a->GetCurrentLocationId() != b->GetCurrentLocationId()) continue;
            const auto& pa = a->GetPosition();
            const auto& pb = b->GetPosition();
            float dx = pa.x - pb.x, dz = pa.z - pb.z;
            float dist = std::sqrt(dx * dx + dz * dz);
            if (dist > 6.5f) continue;

            std::uniform_real_distribution<float> chance(0.0f, 1.0f);
            if (chance(m_rng) > 0.50f) continue;

            m_pairCooldown[key] = now + 35 + (m_rng() % 30);
            if ((m_rng() % 2) == 0) ResolveEncounter(a, b);
            else ResolveEncounter(b, a);
        }
    }
}

void SimulationEngine::TriggerEncounter(NPCId aId, NPCId bId) {
    auto a = GetNPC(aId);
    auto b = GetNPC(bId);
    if (a && b && aId != bId) {
        NPCId lo = std::min(aId, bId), hi = std::max(aId, bId);
        uint64_t key = (static_cast<uint64_t>(lo) << 32) | hi;
        m_pairCooldown[key] = m_clock.GetTotalTicks() + 35;
        ResolveEncounter(a, b);
    }
}

void SimulationEngine::ResolveEncounter(NPCPtr a, NPCPtr b) {
    SimTick now = m_clock.GetTotalTicks();
    m_metrics.totalConversations++;
    NPCId aid = a->GetIdentity().id;
    NPCId bid = b->GetIdentity().id;
    std::string aname = a->GetIdentity().name;
    std::string bname = b->GetIdentity().name;
    std::string loc = a->GetCurrentLocationId();

    auto& relAB = a->GetRelationships().GetRelationship(bid);
    auto& relBA = b->GetRelationships().GetRelationship(aid);

    std::uniform_int_distribution<int> topicRoll(0, 99);
    int r = topicRoll(m_rng);

    if ((aid == 3 || bid == 3) && r < 60) {
        auto seller = (aid == 3) ? a : b;
        auto buyer = (aid == 3) ? b : a;
        auto& sbRel = seller->GetRelationships().GetRelationship(buyer->GetIdentity().id);
        int basePrice = 12;
        int finalPrice = static_cast<int>(std::round(basePrice * m_marketPriceMult * (sbRel.trust < 0.45f ? 1.25f : 1.0f)));
        if (sbRel.trust < 0.40f && seller->GetPersonality().greed > 0.35f) {
            m_metrics.totalTradeRefusals++;
            buyer->GetRelationships().GetRelationship(seller->GetIdentity().id).Modify(-0.03f, -0.04f, 0.0f, -0.02f);
            LogChronicle("refusal", seller->GetIdentity().id, buyer->GetIdentity().id,
                         seller->GetIdentity().name + " refused to trade with " + buyer->GetIdentity().name + "!", loc, -0.55f);
            return;
        }
        std::string itemToSell;
        if (seller->GetInventory().HasItem("cooked_meal", 1)) itemToSell = "cooked_meal";
        else if (seller->GetInventory().HasItem("spiced_lentils", 1)) itemToSell = "spiced_lentils";
        else if (seller->GetInventory().HasItem("wheat_grain", 1)) itemToSell = "wheat_grain";

        if (!itemToSell.empty() && buyer->GetWallet().CanAfford(finalPrice)) {
            seller->GetInventory().RemoveItem(itemToSell, 1);
            buyer->GetInventory().AddItem(itemToSell, 1);
            buyer->GetWallet().Withdraw(finalPrice);
            seller->GetWallet().Deposit(finalPrice);
            buyer->GetNeeds().Feed(18.0f);
            sbRel.Modify(0.02f, 0.02f, 0.0f, 0.01f);
            m_metrics.totalEconomicTransactions++;
            LogChronicle("trade", buyer->GetIdentity().id, seller->GetIdentity().id,
                         buyer->GetIdentity().name + " bought " + itemToSell + " from " + seller->GetIdentity().name + " for " + std::to_string(finalPrice) + "c.", loc, 0.35f);
            return;
        }
    }

    float friction = std::abs(a->GetPersonality().greed - b->GetPersonality().honesty) * 0.4f +
                     (a->GetPersonality().aggression + b->GetPersonality().aggression) * 0.25f;
    if ((relAB.trust < 0.42f && r < 45) || (r < static_cast<int>(friction * 28.0f))) {
        relAB.Modify(-0.045f, -0.055f, 0.02f, -0.03f);
        relBA.Modify(-0.045f, -0.055f, 0.02f, -0.03f);
        m_metrics.totalArguments++;
        a->GetMemoryBank().RecordSimpleEvent("argument", bid, loc, 0.6f, -0.5f, "Argued with " + bname, now);
        b->GetMemoryBank().RecordSimpleEvent("argument", aid, loc, 0.6f, -0.5f, "Argued with " + aname, now);
        LogChronicle("argument", aid, bid, aname + ": \"I still don't trust you, " + bname + "!\"", loc, -0.7f);
        return;
    }

    if (!a->GetRelationships().GetGossipKnown().empty() && r < 60) {
        const auto& knownA = a->GetRelationships().GetGossipKnown();
        const auto& knownB = b->GetRelationships().GetGossipKnown();
        const GossipPiece* toShare = nullptr;
        for (const auto& ga : knownA) {
            if (ga.subjectNPCId == bid || ga.subjectNPCId == aid) continue;
            bool bHasIt = false;
            for (const auto& gb : knownB) {
                if (gb.subjectNPCId == ga.subjectNPCId && gb.eventDescription == ga.eventDescription) { bHasIt = true; break; }
            }
            if (!bHasIt) { toShare = &ga; break; }
        }
        if (toShare) {
            GossipPiece copy = *toShare;
            copy.confidence *= 0.85f;
            copy.hopCount += 1;
            b->GetRelationships().AddGossip(copy);
            b->GetRelationships().GetRelationship(copy.subjectNPCId).Modify(-0.035f, -0.025f, 0.01f, -0.02f);
            m_metrics.totalGossipShares++;
            LogChronicle("gossip", aid, bid, aname + " whispers to " + bname + ": \"Did you hear? " + copy.eventDescription + ".\"", loc, -0.2f);

            // Actionable rumor intelligence: Guards investigate security/smuggler/caravan rumors
            if (b->GetIdentity().occupation == Occupation::Guard && copy.confidence > 0.40f &&
                m_overrideUntilTick.find(bid) == m_overrideUntilTick.end()) {
                const auto& desc = copy.eventDescription;
                LocationId targetLoc;
                if (desc.find("smuggler") != std::string::npos || desc.find("cache") != std::string::npos) targetLoc = "forest_3";
                else if (desc.find("caravan") != std::string::npos || desc.find("South Bridge") != std::string::npos) targetLoc = "forest_2";
                else if (desc.find("ship") != std::string::npos || desc.find("reef") != std::string::npos) targetLoc = "north_pier";
                if (!targetLoc.empty()) {
                    if (const auto* tloc = LocationRegistry::Instance().GetLocation(targetLoc)) {
                        m_overrideUntilTick[bid] = now + 55;
                        m_overrideLoc[bid] = targetLoc;
                        m_overrideAct[bid] = ActivityType::Patrolling;
                        m_overrideDetail[bid] = "Investigating rumor at " + targetLoc;
                        m_metrics.totalScheduleDeviations++;
                        b->SetLocation(targetLoc, tloc->coordinates, !m_hasLiveWorldPositions);
                        b->SetActivity(ActivityType::Patrolling, m_overrideDetail[bid]);
                        LogChronicle("decision", bid, aid, bname + " heard a rumor and set out to investigate " + targetLoc + ".", targetLoc, -0.25f);
                    }
                }
            }
            return;
        }
    }

    static const char* LINES[] = {
        "\"The harvest looks promising this season.\"",
        "\"Did you see the clouds gathering over the East Gate?\"",
        "\"Care to meet at the tavern after sunset?\"",
        "\"Prices at the square feel different every week.\"",
        "\"Good to see a friendly face in the village.\"",
        "\"Keep an eye out by the castle bridge tonight.\""
    };
    const char* line = LINES[m_rng() % 6];
    a->GetNeeds().InteractSocially(16.0f);
    b->GetNeeds().InteractSocially(16.0f);
    relAB.Modify(0.015f, 0.03f, -0.01f, 0.01f);
    relBA.Modify(0.015f, 0.03f, -0.01f, 0.01f);
    LogChronicle("chat", aid, bid, aname + " to " + bname + ": " + line, loc, 0.45f);
}

void SimulationEngine::RunMinutes(SimTick minutes) {
    bool prevLive = m_hasLiveWorldPositions;
    m_hasLiveWorldPositions = false;
    SimTick remaining = minutes;
    while (remaining > 0) {
        SimTick step = std::min<SimTick>(remaining, 10);
        Step(step);
        remaining -= step;
    }
    m_hasLiveWorldPositions = prevLive;
}

void SimulationEngine::RunDays(uint32_t days) {
    RunMinutes(static_cast<SimTick>(days) * 24 * 60);
}

bool SimulationEngine::VerifyInvariants() const {
    for (const auto& npc : m_npcList) {
        if (npc->GetWallet().GetBalance() < 0) return false;
        const auto& needs = npc->GetNeeds();
        if (needs.GetHunger() < 0.0f || needs.GetHunger() > 100.0f ||
            needs.GetEnergy() < 0.0f || needs.GetEnergy() > 100.0f ||
            needs.GetSocial() < 0.0f || needs.GetSocial() > 100.0f ||
            needs.GetSafety() < 0.0f || needs.GetSafety() > 100.0f) return false;
    }
    return true;
}

std::string SimulationEngine::ExportWorldStateJson() const {
    std::ostringstream ss;
    ss << "{\n"
       << "  \"clock\": {\n"
       << "    \"totalTicks\": " << m_clock.GetTotalTicks() << ",\n"
       << "    \"formattedTime\": \"" << m_clock.GetFormattedTime() << "\",\n"
       << "    \"formattedDate\": \"" << m_clock.GetFormattedDate() << "\",\n"
       << "    \"timeOfDay\": \"" << TimeOfDayToString(m_clock.GetTimeOfDay()) << "\",\n"
       << "    \"isNight\": " << (m_clock.IsNight() ? "true" : "false") << "\n"
       << "  },\n"
       << "  \"npcs\": [\n";
    for (size_t i = 0; i < m_npcList.size(); ++i) {
        ss << m_npcList[i]->ToJson();
        if (i + 1 < m_npcList.size()) ss << ",";
        ss << "\n";
    }
    ss << "  ]\n}";
    return ss.str();
}

std::string SimulationEngine::PlayerTalkToNPC(NPCId id) {
    auto npc = GetNPC(id);
    if (!npc) return "No one is nearby.";
    const auto& ident = npc->GetIdentity();
    npc->GetRelationships().GetRelationship(0).Modify(0.01f, 0.02f, 0.0f, 0.01f);
    npc->GetNeeds().InteractSocially(10.0f);
    std::string msg = ident.name + ": \"Good to see you! I am currently " + npc->GetActivityDetail() + ".\"";
    if (!npc->GetRelationships().GetGossipKnown().empty()) {
        msg += " Rumor: \"" + npc->GetRelationships().GetGossipKnown().back().eventDescription + ".\"";
    }
    LogChronicle("chat", id, 0, "Player spoke with " + ident.name + ": \"" + npc->GetActivityDetail() + ".\"", npc->GetCurrentLocationId(), 0.35f);
    return msg;
}

void SimulationEngine::ReportPlayerAction(const std::string& actionTag, const std::string& locationId) {
    SimTick now = m_clock.GetTotalTicks();
    const auto& locReg = LocationRegistry::Instance();

    if (actionTag == "alarm_bell") {
        LogChronicle("event", 0, 0, "The Village Alarm Bell rang out across Town Square!", "town_square", -0.4f);
        if (const auto* tsq = locReg.GetLocation("town_square")) {
            for (auto& npc : m_npcList) {
                if (!npc) continue;
                if (npc->GetIdentity().occupation == Occupation::Guard) {
                    NPCId nid = npc->GetIdentity().id;
                    m_overrideUntilTick[nid] = now + 45;
                    m_overrideLoc[nid] = "town_square";
                    m_overrideAct[nid] = ActivityType::Patrolling;
                    m_overrideDetail[nid] = "Responding to Village Alarm Bell!";
                    m_metrics.totalScheduleDeviations++;
                    npc->SetLocation("town_square", tsq->coordinates, !m_hasLiveWorldPositions);
                    npc->SetActivity(ActivityType::Patrolling, m_overrideDetail[nid]);
                    npc->GetMemoryBank().RecordSimpleEvent("alarm", 0, "town_square", 0.8f, -0.3f, "Heard Town Square alarm bell", now);
                }
            }
        }
        return;
    }

    if (actionTag == "watchtower_beacon") {
        LogChronicle("event", 0, 0, "Watchtower Signal Beacon inspected — coastal guards alerted!", "ne_watchtower", -0.25f);
        for (auto& npc : m_npcList) {
            if (!npc) continue;
            if (npc->GetIdentity().id == 10 || npc->GetIdentity().id == 5) {
                NPCId nid = npc->GetIdentity().id;
                LocationId target = (nid == 10) ? "ne_watchtower" : "north_pier";
                if (const auto* tloc = locReg.GetLocation(target)) {
                    m_overrideUntilTick[nid] = now + 50;
                    m_overrideLoc[nid] = target;
                    m_overrideAct[nid] = ActivityType::Patrolling;
                    m_overrideDetail[nid] = "Checking coastal signal beacon alert";
                    m_metrics.totalScheduleDeviations++;
                    npc->SetLocation(target, tloc->coordinates, !m_hasLiveWorldPositions);
                    npc->SetActivity(ActivityType::Patrolling, m_overrideDetail[nid]);
                }
            }
        }
        return;
    }

    std::string rumorText;
    if (actionTag == "smuggler_cache") rumorText = "Someone uncovered a hidden smuggler's cache in West Woods";
    else if (actionTag == "caravan_ledger") rumorText = "A torn caravan ledger was found in SE Woods near South Bridge";
    else if (actionTag == "gatehouse_strongbox") rumorText = "Someone was seen inspecting the Castle Gatehouse strongbox";
    else if (actionTag == "ship_ledger") rumorText = "Harbormaster ledger mentions a delayed merchant ship on the reef";
    else if (actionTag == "royal_proclamation") rumorText = "Raja Vikramaditya's royal proclamation calls for tighter bridge patrols";
    else rumorText = "A traveler was spotted investigating " + (locationId.empty() ? "the village" : locationId);

    GossipPiece gp;
    gp.originNPCId = 0;
    gp.subjectNPCId = 0;
    gp.eventDescription = rumorText;
    gp.timestamp = now;
    gp.confidence = 0.85f;
    gp.hopCount = 0;

    int seeded = 0;
    for (auto& npc : m_npcList) {
        if (!npc) continue;
        if (npc->GetCurrentLocationId() == locationId || (seeded < 2 && npc->GetIdentity().occupation == Occupation::Guard)) {
            npc->GetRelationships().AddGossip(gp);
            npc->GetMemoryBank().RecordSimpleEvent("player_action", 0, locationId, 0.7f, 0.0f, rumorText, now);
            seeded++;
        }
    }
    LogChronicle("event", 0, 0, rumorText + ".", locationId.empty() ? "town_square" : locationId, 0.0f);
}

bool SimulationEngine::PlayerGiftNPC(NPCId id, int copperAmount) {
    auto npc = GetNPC(id);
    if (!npc || copperAmount <= 0 || !m_playerWallet.CanAfford(copperAmount)) return false;
    m_playerWallet.Withdraw(copperAmount);
    npc->GetWallet().Deposit(copperAmount);
    npc->GetRelationships().GetRelationship(0).Modify(0.08f, 0.12f, -0.02f, 0.06f);
    LogChronicle("chat", 0, id, "Player gifted " + std::to_string(copperAmount) + "c to " + npc->GetIdentity().name + "!", npc->GetCurrentLocationId(), 0.6f);
    return true;
}

bool SimulationEngine::PlayerSpreadRumorToNPC(NPCId id) {
    auto npc = GetNPC(id);
    if (!npc || m_npcList.size() < 2) return false;
    auto subject = m_npcList[m_rng() % m_npcList.size()];
    if (subject->GetIdentity().id == id) subject = m_npcList[(m_rng() + 1) % m_npcList.size()];
    GossipPiece gp;
    gp.originNPCId = 0;
    gp.subjectNPCId = subject->GetIdentity().id;
    gp.eventDescription = subject->GetIdentity().name + " was overheard questioning market prices";
    gp.timestamp = m_clock.GetTotalTicks();
    gp.confidence = 0.7f;
    npc->GetRelationships().AddGossip(gp);
    npc->GetRelationships().GetRelationship(gp.subjectNPCId).Modify(-0.04f, -0.03f, 0.01f, -0.02f);
    m_metrics.totalGossipShares++;
    LogChronicle("gossip", id, gp.subjectNPCId, "Player shared a rumor with " + npc->GetIdentity().name + " about " + subject->GetIdentity().name + ".", npc->GetCurrentLocationId(), -0.25f);
    return true;
}

bool SimulationEngine::PlayerBuyFromNPC(NPCId id, const std::string& itemId) {
    auto npc = GetNPC(id);
    if (!npc || !npc->GetInventory().HasItem(itemId, 1)) return false;
    int base = (itemId == "healing_salve" || itemId == "iron_sickle") ? 28 : 12;
    int price = static_cast<int>(std::round(base * m_marketPriceMult));
    if (!m_playerWallet.CanAfford(price)) return false;
    m_playerWallet.Withdraw(price);
    npc->GetWallet().Deposit(price);
    npc->GetInventory().RemoveItem(itemId, 1);
    m_playerInventory.AddItem(itemId, 1);
    npc->GetRelationships().GetRelationship(0).Modify(0.03f, 0.03f, 0.0f, 0.02f);
    m_metrics.totalEconomicTransactions++;
    LogChronicle("trade", 0, id, "Player bought " + itemId + " from " + npc->GetIdentity().name + " for " + std::to_string(price) + "c.", npc->GetCurrentLocationId(), 0.4f);
    return true;
}

bool SimulationEngine::PlayerSellToNPC(NPCId id, const std::string& itemId) {
    auto npc = GetNPC(id);
    if (!npc || !m_playerInventory.HasItem(itemId, 1)) return false;
    int base = (itemId == "iron_sickle") ? 38 : (itemId == "medicinal_herbs" ? 18 : 10);
    int price = static_cast<int>(std::round(base * m_marketPriceMult));
    if (!npc->GetWallet().CanAfford(price)) return false;
    m_playerWallet.Withdraw(price);
    m_playerWallet.Deposit(price);
    m_playerInventory.RemoveItem(itemId, 1);
    npc->GetInventory().AddItem(itemId, 1);
    npc->GetRelationships().GetRelationship(0).Modify(0.03f, 0.03f, 0.0f, 0.02f);
    m_metrics.totalEconomicTransactions++;
    LogChronicle("trade", id, 0, "Player sold " + itemId + " to " + npc->GetIdentity().name + " for " + std::to_string(price) + "c.", npc->GetCurrentLocationId(), 0.4f);
    return true;
}

bool SimulationEngine::PlayerDoWork(const std::string& jobType) {
    if (jobType == "forge") {
        m_playerWallet.Deposit(25);
        m_playerInventory.AddItem("iron_sickle", 1);
        LogChronicle("trade", 1, 0, "Player helped Karan at the Forge (+25c, +1 iron_sickle).", "blacksmith_workshop", 0.45f);
        return true;
    } else if (jobType == "harvest") {
        m_playerWallet.Deposit(18);
        m_playerInventory.AddItem("wheat_grain", 2);
        LogChronicle("trade", 2, 0, "Player helped harvest crops (+18c, +2 wheat_grain).", "farm_fields", 0.45f);
        return true;
    } else if (jobType == "forage") {
        m_playerInventory.AddItem("medicinal_herbs", 2);
        LogChronicle("event", 0, 0, "Player gathered medicinal_herbs from the woods (+2 medicinal_herbs).", "forest", 0.35f);
        return true;
    } else if (jobType == "patrol") {
        m_playerWallet.Deposit(20);
        LogChronicle("event", 5, 0, "Player assisted Prashant on village watch (+20c).", "town_square", 0.4f);
        return true;
    }
    return false;
}

bool SimulationEngine::PlayerAcceptQuest(int questId) {
    for (auto& q : m_quests) {
        if (q.id == questId && !q.completed) {
            q.accepted = true;
            LogChronicle("event", 0, q.giverId, "Player accepted quest: " + q.title, q.targetLocation, 0.3f);
            return true;
        }
    }
    return false;
}

bool SimulationEngine::PlayerCompleteQuest(int questId) {
    for (auto& q : m_quests) {
        if (q.id == questId && !q.completed) {
            if (!q.requiredItem.empty()) {
                if (!m_playerInventory.HasItem(q.requiredItem, 1)) return false;
                m_playerInventory.RemoveItem(q.requiredItem, 1);
                if (auto giver = GetNPC(q.giverId)) giver->GetInventory().AddItem(q.requiredItem, 1);
            }
            q.accepted = true;
            q.completed = true;
            m_completedQuests++;
            m_playerWallet.Deposit(q.rewardCopper);
            if (auto giver = GetNPC(q.giverId)) {
                giver->GetRelationships().GetRelationship(0).Modify(0.12f, 0.15f, 0.0f, 0.12f);
            }
            LogChronicle("event", q.giverId, 0, "Quest completed: " + q.title + " (+" + std::to_string(q.rewardCopper) + "c)!", q.targetLocation, 0.8f);
            return true;
        }
    }
    return false;
}

} // namespace LivingRealms
