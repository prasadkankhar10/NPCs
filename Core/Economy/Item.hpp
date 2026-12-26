#pragma once

#include "Core/Common/Types.hpp"
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

enum class ItemCategory {
    Resource,
    Food,
    Tool,
    Weapon,
    Medicine,
    Crafting
};

struct Item {
    std::string id;
    std::string name;
    ItemCategory category{ItemCategory::Resource};
    CurrencyUnits baseValue{10}; // in Copper Units (Cu)
    float weight{0.5f};          // in kg
    std::string description;
};

class ItemRegistry {
public:
    static ItemRegistry& Instance();

    void RegisterItem(const Item& item);
    const Item* GetItem(const std::string& id) const;
    bool HasItem(const std::string& id) const;
    std::vector<Item> GetAllItems() const;

    void ResetToDefaultMedievalItems();

private:
    ItemRegistry();
    std::unordered_map<std::string, Item> m_items;
};

} // namespace LivingRealms
