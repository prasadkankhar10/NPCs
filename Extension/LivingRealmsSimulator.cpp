#include "Extension/LivingRealmsSimulator.hpp"
#include "Core/AI/UtilityAI.hpp"
#include "Core/Persistence/SaveSystem.hpp"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>

namespace godot {

void LivingRealmsSimulator::_bind_methods() {
    ClassDB::bind_method(D_METHOD("step_simulation", "delta_minutes"), &LivingRealmsSimulator::step_simulation);
    ClassDB::bind_method(D_METHOD("reset_simulation", "seed"), &LivingRealmsSimulator::reset_simulation, DEFVAL(1337));
    ClassDB::bind_method(D_METHOD("set_paused", "paused"), &LivingRealmsSimulator::set_paused);
    ClassDB::bind_method(D_METHOD("is_paused"), &LivingRealmsSimulator::is_paused);
    ClassDB::bind_method(D_METHOD("set_speed_multiplier", "speed"), &LivingRealmsSimulator::set_speed_multiplier);
    ClassDB::bind_method(D_METHOD("get_speed_multiplier"), &LivingRealmsSimulator::get_speed_multiplier);

    ClassDB::bind_method(D_METHOD("get_clock_info"), &LivingRealmsSimulator::get_clock_info);
    ClassDB::bind_method(D_METHOD("get_all_npcs"), &LivingRealmsSimulator::get_all_npcs);
    ClassDB::bind_method(D_METHOD("get_npc_by_id", "npc_id"), &LivingRealmsSimulator::get_npc_by_id);
    ClassDB::bind_method(D_METHOD("get_npc_by_name", "name"), &LivingRealmsSimulator::get_npc_by_name);
    ClassDB::bind_method(D_METHOD("get_npc_ai_graph", "npc_id"), &LivingRealmsSimulator::get_npc_ai_graph);
    ClassDB::bind_method(D_METHOD("get_treasury_info"), &LivingRealmsSimulator::get_treasury_info);

    ClassDB::bind_method(D_METHOD("get_chronicle_entries", "max_count"), &LivingRealmsSimulator::get_chronicle_entries, DEFVAL(60));
    ClassDB::bind_method(D_METHOD("get_world_status"), &LivingRealmsSimulator::get_world_status);
    ClassDB::bind_method(D_METHOD("get_relationship_matrix"), &LivingRealmsSimulator::get_relationship_matrix);
    ClassDB::bind_method(D_METHOD("get_run_summary"), &LivingRealmsSimulator::get_run_summary);
    ClassDB::bind_method(D_METHOD("get_npc_last_speech", "npc_id"), &LivingRealmsSimulator::get_npc_last_speech);
    ClassDB::bind_method(D_METHOD("trigger_random_event"), &LivingRealmsSimulator::trigger_random_event);
    ClassDB::bind_method(D_METHOD("trigger_encounter", "npc_a", "npc_b"), &LivingRealmsSimulator::trigger_encounter);
    ClassDB::bind_method(D_METHOD("report_player_action", "action_tag", "location_id"), &LivingRealmsSimulator::report_player_action);
    ClassDB::bind_method(D_METHOD("fast_forward_minutes", "minutes"), &LivingRealmsSimulator::fast_forward_minutes);
    ClassDB::bind_method(D_METHOD("set_npc_world_position", "npc_id", "pos"), &LivingRealmsSimulator::set_npc_world_position);

    ClassDB::bind_method(D_METHOD("get_player_status"), &LivingRealmsSimulator::get_player_status);
    ClassDB::bind_method(D_METHOD("player_talk_to_npc", "npc_id"), &LivingRealmsSimulator::player_talk_to_npc);
    ClassDB::bind_method(D_METHOD("player_gift_npc", "npc_id", "copper_amount"), &LivingRealmsSimulator::player_gift_npc, DEFVAL(10));
    ClassDB::bind_method(D_METHOD("player_spread_rumor_to_npc", "npc_id"), &LivingRealmsSimulator::player_spread_rumor_to_npc);
    ClassDB::bind_method(D_METHOD("player_buy_from_npc", "npc_id", "item_id"), &LivingRealmsSimulator::player_buy_from_npc);
    ClassDB::bind_method(D_METHOD("player_sell_to_npc", "npc_id", "item_id"), &LivingRealmsSimulator::player_sell_to_npc);
    ClassDB::bind_method(D_METHOD("player_do_work", "job_type"), &LivingRealmsSimulator::player_do_work);
    ClassDB::bind_method(D_METHOD("player_accept_quest", "quest_id"), &LivingRealmsSimulator::player_accept_quest);
    ClassDB::bind_method(D_METHOD("player_complete_quest", "quest_id"), &LivingRealmsSimulator::player_complete_quest);

    ADD_SIGNAL(MethodInfo("simulation_stepped"));

    ClassDB::bind_method(D_METHOD("export_world_state_json"), &LivingRealmsSimulator::export_world_state_json);
    ClassDB::bind_method(D_METHOD("save_to_file", "path"), &LivingRealmsSimulator::save_to_file);
    ClassDB::bind_method(D_METHOD("load_from_file", "path"), &LivingRealmsSimulator::load_from_file);

    ADD_PROPERTY(PropertyInfo(Variant::BOOL, "paused"), "set_paused", "is_paused");
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "speed_multiplier"), "set_speed_multiplier", "get_speed_multiplier");
}

LivingRealmsSimulator::LivingRealmsSimulator()
    : m_sim(1337) {}

void LivingRealmsSimulator::_ready() {
    UtilityFunctions::print("[LivingRealms C++ GDExtension] Simulation Engine initialized with ", static_cast<int64_t>(m_sim.GetAllNPCs().size()), " Villagers.");
}

void LivingRealmsSimulator::_process(double delta) {
    if (m_isPaused) return;

    // 1 game-minute every 1.5 real seconds at 1x speed (so NPCs have plenty of time to walk across the village)
    m_accumulatedTime += delta * m_speedMultiplier;
    if (m_accumulatedTime >= 1.5) {
        int minutesToAdvance = static_cast<int>(m_accumulatedTime / 1.5);
        m_accumulatedTime = std::fmod(m_accumulatedTime, 1.5);
        step_simulation(minutesToAdvance);
    }
}

void LivingRealmsSimulator::step_simulation(int delta_minutes) {
    if (delta_minutes <= 0) return;
    m_sim.Step(static_cast<LivingRealms::SimTick>(delta_minutes));
    emit_signal("simulation_stepped");
}

void LivingRealmsSimulator::reset_simulation(int seed) {
    m_sim = LivingRealms::SimulationEngine(static_cast<uint32_t>(seed));
    m_accumulatedTime = 0.0;
    emit_signal("simulation_stepped");
}

Dictionary LivingRealmsSimulator::get_clock_info() const {
    const auto& clock = m_sim.GetClock();
    Dictionary dict;
    dict["totalTicks"] = static_cast<int64_t>(clock.GetTotalTicks());
    dict["minute"] = static_cast<int64_t>(clock.GetMinute());
    dict["hour"] = static_cast<int64_t>(clock.GetHour());
    dict["day"] = static_cast<int64_t>(clock.GetDay());
    dict["month"] = static_cast<int64_t>(clock.GetMonth());
    dict["year"] = static_cast<int64_t>(clock.GetYear());
    dict["formattedTime"] = String(clock.GetFormattedTime().c_str());
    dict["formattedDate"] = String(clock.GetFormattedDate().c_str());
    dict["timeOfDay"] = String(LivingRealms::TimeOfDayToString(clock.GetTimeOfDay()));
    dict["isNight"] = clock.IsNight();
    return dict;
}

static Dictionary ConvertNPCToDictionary(const LivingRealms::NPCPtr& npc, uint32_t hour = 6, uint32_t minute = 0) {
    Dictionary dict;
    if (!npc) return dict;

    const auto& id = npc->GetIdentity();
    const auto& pers = npc->GetPersonality();
    const auto& needs = npc->GetNeeds();
    const auto& wallet = npc->GetWallet();
    const auto& pos = npc->GetTargetPosition();
    const auto& inv = npc->GetInventory();

    dict["id"] = static_cast<int64_t>(id.id);
    dict["name"] = String(id.name.c_str());
    dict["age"] = static_cast<int64_t>(id.age);
    dict["occupation"] = String(LivingRealms::OccupationToString(id.occupation));
    dict["home"] = String(id.homeLocationId.c_str());
    dict["workplace"] = String(id.workplaceLocationId.c_str());
    dict["shortTermGoal"] = String(id.shortTermGoal.c_str());
    dict["longTermGoal"] = String(id.longTermGoal.c_str());

    Dictionary pDict;
    pDict["hardworking"] = pers.hardworking;
    pDict["honesty"] = pers.honesty;
    pDict["courage"] = pers.courage;
    pDict["greed"] = pers.greed;
    pDict["sociability"] = pers.sociability;
    pDict["aggression"] = pers.aggression;
    pDict["curiosity"] = pers.curiosity;
    dict["personality"] = pDict;

    Dictionary nDict;
    nDict["hunger"] = needs.GetHunger();
    nDict["energy"] = needs.GetEnergy();
    nDict["social"] = needs.GetSocial();
    nDict["safety"] = needs.GetSafety();
    dict["needs"] = nDict;

    Dictionary wDict;
    wDict["copper"] = static_cast<int64_t>(wallet.GetBalance());
    wDict["gold"] = static_cast<int64_t>(wallet.GetGold());
    wDict["formatted"] = String(wallet.GetFormattedBalance().c_str());
    dict["wallet"] = wDict;

    Dictionary lDict;
    lDict["id"] = String(npc->GetCurrentLocationId().c_str());
    lDict["x"] = pos.x;
    lDict["y"] = pos.y;
    lDict["z"] = pos.z;
    const auto* locPtr = LivingRealms::LocationRegistry::Instance().GetLocation(npc->GetCurrentLocationId());
    lDict["is_indoor"] = (locPtr != nullptr && locPtr->isIndoor);
    dict["location"] = lDict;

    Dictionary aDict;
    aDict["type"] = String(LivingRealms::ActivityTypeToString(npc->GetCurrentActivity()));
    aDict["detail"] = String(npc->GetActivityDetail().c_str());
    dict["activity"] = aDict;

    Dictionary iDict;
    iDict["weight"] = inv.GetCurrentWeight();
    iDict["summary"] = String(inv.GetFormattedSummary().c_str());
    dict["inventory"] = iDict;

    const auto* nextEntry = npc->GetSchedule().GetNextEntry(hour, minute);
    if (nextEntry) {
        Dictionary nextDict;
        nextDict["type"] = String(LivingRealms::ActivityTypeToString(nextEntry->preferredActivity));
        nextDict["detail"] = String(nextEntry->activityDetail.c_str());
        nextDict["location"] = String(nextEntry->targetLocationId.c_str());
        char buf[16];
        snprintf(buf, sizeof(buf), "%02u:%02u", nextEntry->startHour, nextEntry->startMinute);
        nextDict["time"] = String(buf);
        dict["next_activity"] = nextDict;
    }

    return dict;
}

Array LivingRealmsSimulator::get_all_npcs() const {
    Array arr;
    const auto& clk = m_sim.GetClock();
    for (const auto& npc : m_sim.GetAllNPCs()) {
        arr.append(ConvertNPCToDictionary(npc, clk.GetHour(), clk.GetMinute()));
    }
    return arr;
}

Dictionary LivingRealmsSimulator::get_npc_by_id(int npc_id) const {
    auto npc = m_sim.GetNPC(static_cast<LivingRealms::NPCId>(npc_id));
    const auto& clk = m_sim.GetClock();
    return ConvertNPCToDictionary(npc, clk.GetHour(), clk.GetMinute());
}

Dictionary LivingRealmsSimulator::get_npc_by_name(const String& name) const {
    std::string stdName = name.utf8().get_data();
    auto npc = m_sim.GetNPCByName(stdName);
    const auto& clk = m_sim.GetClock();
    return ConvertNPCToDictionary(npc, clk.GetHour(), clk.GetMinute());
}

Dictionary LivingRealmsSimulator::get_npc_ai_graph(int npc_id) const {
    Dictionary res;
    auto npc = m_sim.GetNPC(static_cast<LivingRealms::NPCId>(npc_id));
    if (!npc) return res;

    const auto& id = npc->GetIdentity();
    const auto& needs = npc->GetNeeds();
    const auto& pers = npc->GetPersonality();
    const auto& wallet = npc->GetWallet();
    const auto& sched = npc->GetSchedule();
    const auto& clock = m_sim.GetClock();

    res["npc_id"] = static_cast<int64_t>(id.id);
    res["name"] = String(id.name.c_str());
    res["occupation"] = String(LivingRealms::OccupationToString(id.occupation));
    res["current_activity"] = String(LivingRealms::ActivityTypeToString(npc->GetCurrentActivity()));
    res["activity_detail"] = String(npc->GetActivityDetail().c_str());
    res["location"] = String(npc->GetCurrentLocationId().c_str());

    // Evaluate All Utility Scores
    auto scores = LivingRealms::UtilityScorer::EvaluateAllScores(
        needs, pers, wallet, sched,
        clock.GetHour(), clock.GetMinute(),
        npc->GetCurrentActivity(), 35, 1.0f
    );

    float maxScore = 1.0f;
    for (const auto& s : scores) {
        if (s.score > maxScore) maxScore = s.score;
    }

    LivingRealms::UtilityScore winner = {LivingRealms::ActivityType::Idle, -1.0f, ""};
    Array scoreArr;
    for (const auto& s : scores) {
        Dictionary sDict;
        sDict["activity"] = String(LivingRealms::ActivityTypeToString(s.activity));
        sDict["score"] = s.score;
        sDict["normalized"] = std::clamp(s.score / (maxScore > 0.0f ? maxScore : 1.0f), 0.0f, 1.0f);
        sDict["reason"] = String(s.reason.c_str());
        if (s.score > winner.score) {
            winner = s;
        }
        scoreArr.append(sDict);
    }
    res["utility_scores"] = scoreArr;
    res["winning_activity"] = String(LivingRealms::ActivityTypeToString(winner.activity));
    res["winning_reason"] = String(winner.reason.c_str());
    res["winning_score"] = winner.score;

    // GOAP Action Plan sequence
    Array planArr;
    switch (npc->GetCurrentActivity()) {
        case LivingRealms::ActivityType::Working:
            planArr.append("1. Travel to " + String(id.workplaceLocationId.c_str()));
            planArr.append("2. Setup workstation & tools");
            planArr.append("3. Execute occupational tasks");
            planArr.append("4. Deposit output & earn wages");
            break;
        case LivingRealms::ActivityType::Eating:
            planArr.append("1. Acquire food (Inventory / Tavern)");
            planArr.append("2. Sit at dining table");
            planArr.append("3. Consume meal (Reduce Hunger -60)");
            break;
        case LivingRealms::ActivityType::Sleeping:
            planArr.append("1. Travel to home (" + String(id.homeLocationId.c_str()) + ")");
            planArr.append("2. Rest in bed");
            planArr.append("3. Recover stamina (Energy +80)");
            break;
        case LivingRealms::ActivityType::Trading:
            planArr.append("1. Set up stall at Marketplace");
            planArr.append("2. Display wares & negotiate prices");
            planArr.append("3. Complete merchant transactions");
            break;
        case LivingRealms::ActivityType::Patrolling:
            planArr.append("1. Equip weapon and armor");
            planArr.append("2. Patrol perimeter gate and watchtower");
            planArr.append("3. Report security status");
            break;
        case LivingRealms::ActivityType::Socializing:
            planArr.append("1. Travel to Town Square well");
            planArr.append("2. Approach nearby villager");
            planArr.append("3. Exchange rumors & build rapport");
            break;
        default:
            planArr.append("1. Observe village surroundings");
            planArr.append("2. Await next scheduled routine shift");
            break;
    }
    res["action_plan"] = planArr;

    return res;
}

Dictionary LivingRealmsSimulator::get_treasury_info() const {
    Dictionary dict;
    const auto& treasury = m_sim.GetTreasury();
    dict["balanceCopper"] = static_cast<int64_t>(treasury.GetWallet().GetBalance());
    dict["formatted"] = String(treasury.GetWallet().GetFormattedBalance().c_str());
    dict["totalTransactions"] = static_cast<int64_t>(m_sim.GetMetrics().totalEconomicTransactions);
    return dict;
}

String LivingRealmsSimulator::export_world_state_json() const {
    std::string jsonStr = m_sim.ExportWorldStateJson();
    return String(jsonStr.c_str());
}

bool LivingRealmsSimulator::save_to_file(const String& path) {
    std::string stdPath = path.utf8().get_data();
    return LivingRealms::SaveSystem::SaveToFile(m_sim, stdPath);
}

bool LivingRealmsSimulator::load_from_file(const String& path) {
    std::string stdPath = path.utf8().get_data();
    return LivingRealms::SaveSystem::LoadFromFile(m_sim, stdPath);
}

Array LivingRealmsSimulator::get_chronicle_entries(int max_count) const {
    Array arr;
    const auto& chron = m_sim.GetChronicle();
    size_t start = (max_count > 0 && chron.size() > static_cast<size_t>(max_count))
        ? (chron.size() - static_cast<size_t>(max_count))
        : 0;
    for (size_t i = chron.size(); i > start; --i) {
        const auto& e = chron[i - 1];
        Dictionary d;
        d["id"] = static_cast<int64_t>(e.id);
        d["tick"] = static_cast<int64_t>(e.tick);
        d["time"] = String(e.formattedTime.c_str());
        d["category"] = String(e.category.c_str());
        d["speaker"] = String(e.speakerName.c_str());
        d["listener"] = String(e.listenerName.c_str());
        d["text"] = String(e.text.c_str());
        d["location"] = String(e.locationId.c_str());
        d["mood"] = e.mood;
        arr.append(d);
    }
    return arr;
}

Dictionary LivingRealmsSimulator::get_world_status() const {
    Dictionary d;
    d["seed"] = static_cast<int64_t>(m_sim.GetSeed());
    d["weather"] = String(m_sim.GetWeather().c_str());
    d["price_mult"] = m_sim.GetMarketPriceMultiplier();
    d["elapsed_minutes"] = static_cast<int64_t>(m_sim.GetMetrics().totalTicksElapsed);
    d["target_minutes"] = static_cast<int64_t>(LivingRealms::SimulationEngine::TARGET_RUN_MINUTES);
    d["is_complete"] = m_sim.IsRunComplete();
    auto sick = m_sim.GetNPC(m_sim.GetSickNpcId());
    d["sick_npc"] = sick ? String(sick->GetIdentity().name.c_str()) : String("None");
    return d;
}

Array LivingRealmsSimulator::get_relationship_matrix() const {
    Array arr;
    const auto& npcs = m_sim.GetAllNPCs();
    for (const auto& a : npcs) {
        Dictionary row;
        row["id"] = static_cast<int64_t>(a->GetIdentity().id);
        row["name"] = String(a->GetIdentity().name.c_str());
        Array rels;
        for (const auto& b : npcs) {
            if (a->GetIdentity().id == b->GetIdentity().id) continue;
            const auto* r = a->GetRelationships().FindRelationship(b->GetIdentity().id);
            Dictionary rd;
            rd["target"] = String(b->GetIdentity().name.c_str());
            rd["trust"] = r ? r->trust : 0.5f;
            rd["friendship"] = r ? r->friendship : 0.5f;
            rd["respect"] = r ? r->respect : 0.5f;
            rels.append(rd);
        }
        row["relations"] = rels;
        arr.append(row);
    }
    return arr;
}

Dictionary LivingRealmsSimulator::get_run_summary() const {
    Dictionary d;
    const auto& m = m_sim.GetMetrics();
    d["elapsed_minutes"] = static_cast<int64_t>(m.totalTicksElapsed);
    d["target_minutes"] = static_cast<int64_t>(LivingRealms::SimulationEngine::TARGET_RUN_MINUTES);
    d["conversations"] = static_cast<int64_t>(m.totalConversations);
    d["gossip_shares"] = static_cast<int64_t>(m.totalGossipShares);
    d["trades"] = static_cast<int64_t>(m.totalEconomicTransactions);
    d["trade_refusals"] = static_cast<int64_t>(m.totalTradeRefusals);
    d["arguments"] = static_cast<int64_t>(m.totalArguments);
    d["world_events"] = static_cast<int64_t>(m.totalWorldEvents);
    d["deviations"] = static_cast<int64_t>(m.totalScheduleDeviations);

    int64_t maxBal = -1;
    String richest = "-";
    for (const auto& npc : m_sim.GetAllNPCs()) {
        int64_t bal = static_cast<int64_t>(npc->GetWallet().GetBalance());
        if (bal > maxBal) {
            maxBal = bal;
            richest = String(npc->GetIdentity().name.c_str());
        }
    }
    d["richest"] = richest;
    d["richest_copper"] = maxBal;

    float bestFriend = -1.0f, worstTrust = 2.0f;
    String bestPair = "-", worstPair = "-";
    const auto& npcs = m_sim.GetAllNPCs();
    for (size_t i = 0; i < npcs.size(); ++i) {
        for (size_t j = i + 1; j < npcs.size(); ++j) {
            const auto* rAB = npcs[i]->GetRelationships().FindRelationship(npcs[j]->GetIdentity().id);
            const auto* rBA = npcs[j]->GetRelationships().FindRelationship(npcs[i]->GetIdentity().id);
            if (!rAB && !rBA) continue;
            float avgFriend = ((rAB ? rAB->friendship : 0.5f) + (rBA ? rBA->friendship : 0.5f)) * 0.5f;
            float avgTrust = ((rAB ? rAB->trust : 0.5f) + (rBA ? rBA->trust : 0.5f)) * 0.5f;
            String pair = String(npcs[i]->GetIdentity().name.c_str()) + " & " + String(npcs[j]->GetIdentity().name.c_str());
            if (avgFriend > bestFriend) { bestFriend = avgFriend; bestPair = pair; }
            if (avgTrust < worstTrust) { worstTrust = avgTrust; worstPair = pair; }
        }
    }
    d["best_friends"] = bestPair;
    d["biggest_rivalry"] = worstPair;
    return d;
}

Dictionary LivingRealmsSimulator::get_npc_last_speech(int npc_id) const {
    Dictionary d;
    const auto* sp = m_sim.GetLastSpeech(static_cast<LivingRealms::NPCId>(npc_id));
    if (!sp) return d;
    d["entry_id"] = static_cast<int64_t>(sp->entryId);
    d["text"] = String(sp->text.c_str());
    d["tick"] = static_cast<int64_t>(sp->tick);
    d["category"] = String(sp->category.c_str());
    return d;
}

void LivingRealmsSimulator::trigger_random_event() {
    m_sim.TriggerRandomWorldEvent();
}

void LivingRealmsSimulator::trigger_encounter(int npc_a, int npc_b) {
    m_sim.TriggerEncounter(static_cast<LivingRealms::NPCId>(npc_a), static_cast<LivingRealms::NPCId>(npc_b));
}

void LivingRealmsSimulator::fast_forward_minutes(int minutes) {
    if (minutes <= 0) return;
    m_sim.RunMinutes(static_cast<LivingRealms::SimTick>(minutes));
    emit_signal("simulation_stepped");
}

void LivingRealmsSimulator::set_npc_world_position(int npc_id, const Vector3& pos) {
    m_sim.SetLiveWorldPositionsEnabled(true);
    if (auto npc = m_sim.GetNPC(static_cast<LivingRealms::NPCId>(npc_id))) {
        npc->SetPosition(LivingRealms::Vector3(pos.x, pos.y, pos.z));
    }
}

Dictionary LivingRealmsSimulator::get_player_status() const {
    Dictionary d;
    const auto& w = m_sim.GetPlayerWallet();
    const auto& inv = m_sim.GetPlayerInventory();
    d["copper"] = static_cast<int64_t>(w.GetBalance());
    d["formatted"] = String(w.GetFormattedBalance().c_str());
    d["inventory_summary"] = String(inv.GetFormattedSummary().c_str());
    d["completed_quests"] = static_cast<int64_t>(m_sim.GetCompletedQuestCount());
    Array qArr;
    for (const auto& q : m_sim.GetQuests()) {
        Dictionary qd;
        qd["id"] = q.id;
        qd["title"] = String(q.title.c_str());
        qd["description"] = String(q.description.c_str());
        qd["giver_id"] = static_cast<int64_t>(q.giverId);
        qd["target_location"] = String(q.targetLocation.c_str());
        qd["required_item"] = String(q.requiredItem.c_str());
        qd["reward_copper"] = q.rewardCopper;
        qd["accepted"] = q.accepted;
        qd["completed"] = q.completed;
        qArr.append(qd);
    }
    d["quests"] = qArr;
    return d;
}

String LivingRealmsSimulator::player_talk_to_npc(int npc_id) {
    std::string res = m_sim.PlayerTalkToNPC(static_cast<LivingRealms::NPCId>(npc_id));
    emit_signal("simulation_stepped");
    return String(res.c_str());
}

bool LivingRealmsSimulator::player_gift_npc(int npc_id, int copper_amount) {
    bool ok = m_sim.PlayerGiftNPC(static_cast<LivingRealms::NPCId>(npc_id), copper_amount);
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_spread_rumor_to_npc(int npc_id) {
    bool ok = m_sim.PlayerSpreadRumorToNPC(static_cast<LivingRealms::NPCId>(npc_id));
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_buy_from_npc(int npc_id, const String& item_id) {
    bool ok = m_sim.PlayerBuyFromNPC(static_cast<LivingRealms::NPCId>(npc_id), std::string(item_id.utf8().get_data()));
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_sell_to_npc(int npc_id, const String& item_id) {
    bool ok = m_sim.PlayerSellToNPC(static_cast<LivingRealms::NPCId>(npc_id), std::string(item_id.utf8().get_data()));
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_do_work(const String& job_type) {
    bool ok = m_sim.PlayerDoWork(std::string(job_type.utf8().get_data()));
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_accept_quest(int quest_id) {
    bool ok = m_sim.PlayerAcceptQuest(quest_id);
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

bool LivingRealmsSimulator::player_complete_quest(int quest_id) {
    bool ok = m_sim.PlayerCompleteQuest(quest_id);
    if (ok) emit_signal("simulation_stepped");
    return ok;
}

void LivingRealmsSimulator::report_player_action(const String& action_tag, const String& location_id) {
    m_sim.ReportPlayerAction(std::string(action_tag.utf8().get_data()), std::string(location_id.utf8().get_data()));
    emit_signal("simulation_stepped");
}

} // namespace godot
