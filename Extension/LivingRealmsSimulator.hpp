#pragma once

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include "Core/Simulation/SimulationEngine.hpp"

namespace godot {

class LivingRealmsSimulator : public Node {
    GDCLASS(LivingRealmsSimulator, Node)

public:
    LivingRealmsSimulator();
    ~LivingRealmsSimulator() override = default;

    void _ready() override;
    void _process(double delta) override;

    // Core Simulation Stepping (100% C++ Execution)
    void step_simulation(int delta_minutes);
    void reset_simulation(int seed = 1337);
    void set_paused(bool paused) { m_isPaused = paused; }
    bool is_paused() const { return m_isPaused; }
    void set_speed_multiplier(double speed) { m_speedMultiplier = speed; }
    double get_speed_multiplier() const { return m_speedMultiplier; }

    // Query State to Godot
    Dictionary get_clock_info() const;
    Array get_all_npcs() const;
    Dictionary get_npc_by_id(int npc_id) const;
    Dictionary get_npc_by_name(const String& name) const;
    Dictionary get_npc_ai_graph(int npc_id) const;
    Dictionary get_treasury_info() const;

    // Emergent Chronicle, Speech, Relationships & Debug Triggers
    Array get_chronicle_entries(int max_count = 60) const;
    Dictionary get_world_status() const;
    Array get_relationship_matrix() const;
    Dictionary get_run_summary() const;
    Dictionary get_npc_last_speech(int npc_id) const;
    void trigger_random_event();
    void trigger_encounter(int npc_a, int npc_b);
    void report_player_action(const String& action_tag, const String& location_id);
    void fast_forward_minutes(int minutes);
    void set_npc_world_position(int npc_id, const Vector3& pos);

    // Player Economy, Quests & Direct Interaction
    Dictionary get_player_status() const;
    String player_talk_to_npc(int npc_id);
    bool player_gift_npc(int npc_id, int copper_amount = 10);
    bool player_spread_rumor_to_npc(int npc_id);
    bool player_buy_from_npc(int npc_id, const String& item_id);
    bool player_sell_to_npc(int npc_id, const String& item_id);
    bool player_do_work(const String& job_type);
    bool player_accept_quest(int quest_id);
    bool player_complete_quest(int quest_id);

    // JSON Persistence
    String export_world_state_json() const;
    bool save_to_file(const String& path);
    bool load_from_file(const String& path);

protected:
    static void _bind_methods();

private:
    LivingRealms::SimulationEngine m_sim;
    bool m_isPaused{false};
    double m_speedMultiplier{1.0};
    double m_accumulatedTime{0.0};
};

} // namespace godot
