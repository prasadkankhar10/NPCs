#include "Core/Economy/TransactionSystem.hpp"

namespace LivingRealms {

VillageTreasury::VillageTreasury(CurrencyUnits initialFunds)
    : m_wallet(initialFunds) {}

bool VillageTreasury::PaySalary(Wallet& recipient, CurrencyUnits amount, const std::string& recipientName, SimTick tick) {
    if (!m_wallet.CanAfford(amount)) {
        return false; // Treasury has insufficient funds to pay salary
    }
    return Wallet::Transfer(m_wallet, recipient, amount, "Guard Salary to " + recipientName, tick);
}

bool VillageTreasury::CollectTax(Wallet& citizen, CurrencyUnits amount, const std::string& citizenName, SimTick tick) {
    if (!citizen.CanAfford(amount)) {
        return false; // Citizen cannot afford tax
    }
    return Wallet::Transfer(citizen, m_wallet, amount, "Village Tax from " + citizenName, tick);
}

TransactionSystem& TransactionSystem::Instance() {
    static TransactionSystem instance;
    return instance;
}

bool TransactionSystem::ExecuteTrade(
    const std::string& buyerName,
    Wallet& buyerWallet,
    Inventory& buyerInventory,
    const std::string& sellerName,
    Wallet& sellerWallet,
    Inventory& sellerInventory,
    const std::string& itemId,
    uint32_t quantity,
    CurrencyUnits pricePerUnit,
    SimTick tick
) {
    CurrencyUnits totalCost = static_cast<CurrencyUnits>(quantity) * pricePerUnit;

    TransactionRecord record;
    record.timestamp = tick;
    record.buyerName = buyerName;
    record.sellerName = sellerName;
    record.itemId = itemId;
    record.quantity = quantity;
    record.totalAmount = totalCost;

    // 1. Validate that seller has the item
    if (!sellerInventory.HasItem(itemId, quantity)) {
        record.successful = false;
        record.failureReason = "Seller does not have enough items in inventory";
        m_ledger.push_back(record);
        return false;
    }

    // 2. Validate that buyer can afford
    if (!buyerWallet.CanAfford(totalCost)) {
        record.successful = false;
        record.failureReason = "Buyer has insufficient funds";
        m_ledger.push_back(record);
        return false;
    }

    // 3. Validate that buyer can carry weight
    const auto* itemInfo = ItemRegistry::Instance().GetItem(itemId);
    if (!itemInfo) {
        record.successful = false;
        record.failureReason = "Unknown item type";
        m_ledger.push_back(record);
        return false;
    }

    float weightToAdd = itemInfo->weight * static_cast<float>(quantity);
    if (!buyerInventory.CanCarryWeight(weightToAdd)) {
        record.successful = false;
        record.failureReason = "Buyer inventory carry capacity exceeded";
        m_ledger.push_back(record);
        return false;
    }

    // Execute atomic two-way transfer:
    // Step A: Withdraw money from buyer
    if (!buyerWallet.Withdraw(totalCost, "Purchased " + std::to_string(quantity) + "x " + itemInfo->name + " from " + sellerName, tick)) {
        record.successful = false;
        record.failureReason = "Withdrawal failed";
        m_ledger.push_back(record);
        return false;
    }

    // Step B: Deposit money into seller
    sellerWallet.Deposit(totalCost, "Sold " + std::to_string(quantity) + "x " + itemInfo->name + " to " + buyerName, tick);

    // Step C: Remove items from seller
    sellerInventory.RemoveItem(itemId, quantity);

    // Step D: Add items to buyer
    buyerInventory.AddItem(itemId, quantity);

    record.successful = true;
    m_ledger.push_back(record);
    m_totalVolumeCopper += static_cast<uint64_t>(totalCost);
    return true;
}

} // namespace LivingRealms
