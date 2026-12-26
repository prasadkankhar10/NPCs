#include "Core/Economy/Inventory.hpp"
#include <iomanip>
#include <sstream>

namespace LivingRealms {

Inventory::Inventory(float maxWeightKg)
    : m_maxWeightKg(maxWeightKg) {}

float Inventory::GetCurrentWeight() const {
    const auto& reg = ItemRegistry::Instance();
    float total = 0.0f;
    for (const auto& pair : m_contents) {
        if (const auto* item = reg.GetItem(pair.first)) {
            total += item->weight * static_cast<float>(pair.second);
        }
    }
    return total;
}

bool Inventory::CanCarryWeight(float additionalKg) const {
    return (GetCurrentWeight() + additionalKg) <= m_maxWeightKg;
}

bool Inventory::AddItem(const std::string& itemId, uint32_t quantity) {
    if (quantity == 0) return true;
    const auto& reg = ItemRegistry::Instance();
    const auto* item = reg.GetItem(itemId);
    if (!item) {
        return false; // Unknown item
    }

    float weightToAdd = item->weight * static_cast<float>(quantity);
    if (!CanCarryWeight(weightToAdd)) {
        return false; // Exceeds carry capacity
    }

    m_contents[itemId] += quantity;
    return true;
}

bool Inventory::RemoveItem(const std::string& itemId, uint32_t quantity) {
    if (quantity == 0) return true;
    auto it = m_contents.find(itemId);
    if (it == m_contents.end() || it->second < quantity) {
        return false; // Insufficient items in inventory (prevents negative counts)
    }

    it->second -= quantity;
    if (it->second == 0) {
        m_contents.erase(it);
    }
    return true;
}

bool Inventory::HasItem(const std::string& itemId, uint32_t quantity) const {
    auto it = m_contents.find(itemId);
    if (it == m_contents.end()) {
        return false;
    }
    return it->second >= quantity;
}

uint32_t Inventory::GetQuantity(const std::string& itemId) const {
    auto it = m_contents.find(itemId);
    if (it == m_contents.end()) {
        return 0;
    }
    return it->second;
}

std::vector<InventorySlot> Inventory::GetAllItems() const {
    std::vector<InventorySlot> slots;
    slots.reserve(m_contents.size());
    for (const auto& pair : m_contents) {
        slots.push_back({pair.first, pair.second});
    }
    return slots;
}

void Inventory::Clear() {
    m_contents.clear();
}

std::string Inventory::GetFormattedSummary() const {
    if (m_contents.empty()) {
        return "[Empty Inventory]";
    }
    const auto& reg = ItemRegistry::Instance();
    std::ostringstream ss;
    ss << std::fixed << std::setprecision(1) << "Weight: " << GetCurrentWeight() << "/" << m_maxWeightKg << " kg | Items: ";

    bool first = true;
    for (const auto& pair : m_contents) {
        if (!first) ss << ", ";
        first = false;
        std::string name = pair.first;
        if (const auto* it = reg.GetItem(pair.first)) {
            name = it->name;
        }
        ss << name << " x" << pair.second;
    }
    return ss.str();
}

} // namespace LivingRealms
