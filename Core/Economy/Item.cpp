#include "Core/Economy/Item.hpp"

namespace LivingRealms {

ItemRegistry& ItemRegistry::Instance() {
    static ItemRegistry instance;
    return instance;
}

ItemRegistry::ItemRegistry() {
    ResetToDefaultMedievalItems();
}

void ItemRegistry::RegisterItem(const Item& item) {
    m_items[item.id] = item;
}

const Item* ItemRegistry::GetItem(const std::string& id) const {
    auto it = m_items.find(id);
    if (it != m_items.end()) {
        return &it->second;
    }
    return nullptr;
}

bool ItemRegistry::HasItem(const std::string& id) const {
    return m_items.find(id) != m_items.end();
}

std::vector<Item> ItemRegistry::GetAllItems() const {
    std::vector<Item> result;
    result.reserve(m_items.size());
    for (const auto& pair : m_items) {
        result.push_back(pair.second);
    }
    return result;
}

void ItemRegistry::ResetToDefaultMedievalItems() {
    m_items.clear();

    // Raw Resources
    RegisterItem({"iron_ore", "Iron Ore", ItemCategory::Resource, 15, 2.0f, "Unrefined iron ore dug from hills"});
    RegisterItem({"charcoal", "Charcoal", ItemCategory::Resource, 8, 1.0f, "High-heat kiln fuel for forge"});
    RegisterItem({"timber", "Hardwood Timber", ItemCategory::Resource, 10, 3.0f, "Cut teak and sal timber"});
    RegisterItem({"medicinal_herbs", "Wild Medicinal Herbs", ItemCategory::Resource, 12, 0.2f, "Fresh tulsi, neem, and turmeric"});

    // Food & Agricultural Goods
    RegisterItem({"wheat_grain", "Wheat Grain", ItemCategory::Food, 5, 0.5f, "Harvested golden wheat bushels"});
    RegisterItem({"spiced_lentils", "Spiced Lentils (Dal)", ItemCategory::Food, 8, 0.4f, "Dried nourishing lentils"});
    RegisterItem({"cooked_meal", "Roti & Thali Meal", ItemCategory::Food, 15, 0.6f, "Prepared warm meal restoring hunger"});

    // Finished Tools (Karan)
    RegisterItem({"iron_sickle", "Iron Sickle", ItemCategory::Tool, 65, 1.2f, "Curved harvesting blade"});
    RegisterItem({"iron_hoe", "Iron Farming Hoe", ItemCategory::Tool, 85, 2.5f, "Sturdy soil tilling tool"});
    RegisterItem({"blacksmith_hammer", "Forging Hammer", ItemCategory::Tool, 95, 2.0f, "Heavy smithing tool"});

    // Finished Weapons & Armor (Karan & Prashant)
    RegisterItem({"guard_spear", "Brass-Tipped Spear", ItemCategory::Weapon, 140, 2.2f, "Long reaching patrol spear"});
    RegisterItem({"iron_sword", "Steel Talwar Sword", ItemCategory::Weapon, 220, 1.8f, "Forged curved talwar blade"});
    RegisterItem({"guard_shield", "Riveted Guard Shield", ItemCategory::Tool, 160, 4.0f, "Defensive brass-bossed shield"});

    // Medicines & Remedies (Aishwarya)
    RegisterItem({"healing_salve", "Neem & Turmeric Salve", ItemCategory::Medicine, 45, 0.3f, "Antiseptic wound balm"});
    RegisterItem({"fever_tonic", "Herbal Fever Tonic", ItemCategory::Medicine, 60, 0.4f, "Boiled root extract curing illness"});

    // Market Merchandise (Omkar)
    RegisterItem({"silk_cloth", "Embroidered Silk Cloth", ItemCategory::Crafting, 180, 0.8f, "Fine decorative textile"});
    RegisterItem({"spice_jar", "Exotic Malabar Spices", ItemCategory::Food, 50, 0.3f, "Cardamom, pepper, and cloves"});
}

} // namespace LivingRealms
