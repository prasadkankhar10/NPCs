#include "Core/World/Location.hpp"

namespace LivingRealms {

LocationRegistry& LocationRegistry::Instance() {
    static LocationRegistry instance;
    return instance;
}

LocationRegistry::LocationRegistry() {
    ResetToDefaultVillage();
}

void LocationRegistry::RegisterLocation(const Location& loc) {
    m_locations[loc.id] = loc;
}

const Location* LocationRegistry::GetLocation(const LocationId& id) const {
    auto it = m_locations.find(id);
    if (it != m_locations.end()) {
        return &it->second;
    }
    return nullptr;
}

bool LocationRegistry::HasLocation(const LocationId& id) const {
    return m_locations.find(id) != m_locations.end();
}

std::vector<Location> LocationRegistry::GetAllLocations() const {
    std::vector<Location> result;
    result.reserve(m_locations.size());
    for (const auto& pair : m_locations) {
        result.push_back(pair.second);
    }
    return result;
}

void LocationRegistry::ResetToDefaultVillage() {
    m_locations.clear();

    RegisterLocation({
        "town_square", "Town Square", "Central gathering plaza in the walled city",
        Vector3(0.0f, -2.4f, -65.46f), false, 0.95f
    });

    RegisterLocation({
        "marketplace", "Marketplace", "Open bazaar at Town Square plaza",
        Vector3(0.0f, -2.4f, -65.46f), false, 0.90f
    });

    // Marketplace perimeter patrol waypoints for Prashant around (0.0, -65.46)
    RegisterLocation({ "market_patrol_n", "Marketplace North", "Patrol corner north of marketplace", Vector3(0.0f, -2.4f, -71.5f), false, 0.95f });
    RegisterLocation({ "market_patrol_e", "Marketplace East", "Patrol corner east of marketplace", Vector3(6.0f, -2.4f, -65.46f), false, 0.95f });
    RegisterLocation({ "market_patrol_s", "Marketplace South", "Patrol corner south of marketplace", Vector3(0.0f, -2.4f, -59.5f), false, 0.95f });
    RegisterLocation({ "market_patrol_w", "Marketplace West", "Patrol corner west of marketplace", Vector3(-6.0f, -2.4f, -65.46f), false, 0.95f });

    RegisterLocation({
        "blacksmith_workshop", "Blacksmith Workshop", "Forge and anvil",
        Vector3(47.11f, -2.4f, -109.61f), true, 0.90f
    });

    // Primary farm_fields + all 8 matched 3D farm field models (walkable, no collisions)
    RegisterLocation({ "farm_fields", "Agricultural Fields", "East Wheat & Barley Field (Farm_Placed_East_01_Wheat_Barley)", Vector3(182.0f, -2.4f, -40.0f), false, 0.85f });
    RegisterLocation({ "farm_field_1", "East Wheat Field", "Farm_Placed_East_01_Wheat_Barley", Vector3(182.0f, -2.4f, -40.0f), false, 0.85f });
    RegisterLocation({ "farm_field_2", "East Sunflowers", "Farm_Placed_East_02_Sunflowers", Vector3(182.0f, -2.4f, -62.0f), false, 0.85f });
    RegisterLocation({ "farm_field_3", "East Bush Vineyard", "Farm_Placed_East_03_Bush_Vineyard", Vector3(204.0f, -2.4f, -51.0f), false, 0.85f });
    RegisterLocation({ "farm_field_4", "SE Wheat Field", "Farm_SE_01_Wheat_Barley", Vector3(178.0f, -2.4f, 58.0f), false, 0.85f });
    RegisterLocation({ "farm_field_5", "SE Sunflowers", "Farm_SE_02_Sunflowers", Vector3(198.0f, -2.4f, 58.0f), false, 0.85f });
    RegisterLocation({ "farm_field_6", "South Root Crops", "Farm_Placed_South_03_Root_Crops", Vector3(63.0f, -2.4f, 125.0f), false, 0.85f });
    RegisterLocation({ "farm_field_7", "South Pumpkin Patch", "Farm_Placed_South_02_Pumpkin_Patch", Vector3(44.0f, -2.4f, 125.0f), false, 0.85f });
    RegisterLocation({ "farm_field_8", "South Cabbage & Carrots", "Farm_Placed_South_01_Cabbage_Carrots", Vector3(25.0f, -2.4f, 125.0f), false, 0.85f });

    RegisterLocation({
        "farmhouse", "Farmhouse", "Aditya's farmhouse",
        Vector3(123.0f, -2.4f, -17.0f), true, 0.90f
    });

    // 3 Healing Houses
    RegisterLocation({ "healing_house", "Healing House (South)", "Ayurvedic clinic", Vector3(5.91f, -2.4f, -1.81f), true, 0.95f });
    RegisterLocation({ "healing_house_2", "Healing House (East)", "East Ayurvedic clinic", Vector3(78.18f, -2.4f, -81.00f), true, 0.95f });
    RegisterLocation({ "healing_house_3", "Healing House (NW)", "NW Ayurvedic clinic near Aishwarya's home", Vector3(-81.59f, -2.4f, -123.57f), true, 0.95f });

    RegisterLocation({
        "guard_barracks", "Guard Barracks", "Prashant's barracks & home",
        Vector3(66.63f, -2.4f, -71.73f), true, 1.0f
    });

    RegisterLocation({
        "tavern", "Village Tavern", "Warm inn",
        Vector3(36.36f, -2.4f, -98.03f), true, 0.85f
    });

    RegisterLocation({
        "residential_karan", "Blacksmith's House", "Karan's house",
        Vector3(16.50f, -2.4f, -98.93f), true, 0.95f
    });

    RegisterLocation({
        "residential_omkar", "Merchant's Quarters", "Omkar's home",
        Vector3(-18.47f, -2.4f, -46.11f), true, 0.95f
    });

    RegisterLocation({
        "residential_aishwarya", "Healer's Cottage", "Aishwarya's home",
        Vector3(-93.09f, -2.4f, -129.14f), true, 0.95f
    });

    RegisterLocation({
        "residential_prashant", "Guard's House", "Prashant's home (same as barracks)",
        Vector3(66.63f, -2.4f, -71.73f), true, 0.95f
    });

    // Outer-island Forest zones
    RegisterLocation({ "forest", "Outer Forest (East)", "Outer island woods", Vector3(212.37f, -2.4f, 24.04f), false, 0.50f });
    RegisterLocation({ "forest_2", "Outer Forest (SE)", "Outer island woods", Vector3(130.0f, -2.4f, 112.0f), false, 0.50f });
    RegisterLocation({ "forest_3", "Outer Forest (West)", "Outer island woods", Vector3(-206.0f, -2.4f, 62.0f), false, 0.50f });

    // Expanded Landmarks (Western Castle, North Piers, NE Watchtower, South Farmhouse)
    RegisterLocation({ "castle_keep", "Royal Castle Keep", "Western 3-ring citadel courtyard", Vector3(-137.5f, 0.6f, -50.6f), true, 1.0f });
    RegisterLocation({ "castle_gate", "Castle Drawbridge", "Western Castle barbican gatehouse", Vector3(-137.5f, 0.6f, -94.1f), false, 0.95f });
    RegisterLocation({ "north_pier", "North Fishing Pier", "Wooden piers on the north coast", Vector3(-27.0f, -4.7f, -245.0f), false, 0.75f });
    RegisterLocation({ "ne_watchtower", "NE Hilltop Watchtower", "Northeast lookout tower and guardhouse", Vector3(140.0f, 0.2f, -242.0f), true, 0.95f });
    RegisterLocation({ "south_farmhouse", "South Farmhouse", "South outskirts farmhouse near South Farms", Vector3(15.0f, -3.0f, 96.0f), true, 0.90f });
}

} // namespace LivingRealms
