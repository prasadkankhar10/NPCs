#pragma once

#include "Core/Economy/Item.hpp"
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

struct InventorySlot {
    std::string itemId;
    uint32_t quantity{0};
};

class Inventory {
public:
    explicit Inventory(float maxWeightKg = 50.0f);

    bool AddItem(const std::string& itemId, uint32_t quantity = 1);
    bool RemoveItem(const std::string& itemId, uint32_t quantity = 1);
    bool HasItem(const std::string& itemId, uint32_t quantity = 1) const;
    uint32_t GetQuantity(const std::string& itemId) const;

    float GetCurrentWeight() const;
    float GetMaxWeight() const { return m_maxWeightKg; }
    bool CanCarryWeight(float additionalKg) const;

    std::vector<InventorySlot> GetAllItems() const;
    void Clear();

    std::string GetFormattedSummary() const;

private:
    float m_maxWeightKg{50.0f};
    std::unordered_map<std::string, uint32_t> m_contents;
};

} // namespace LivingRealms
