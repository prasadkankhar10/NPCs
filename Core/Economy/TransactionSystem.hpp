#pragma once

#include "Core/Common/Types.hpp"
#include "Core/Economy/Inventory.hpp"
#include "Core/Economy/Item.hpp"
#include "Core/NPC/Wallet.hpp"
#include <string>
#include <vector>

namespace LivingRealms {

struct TransactionRecord {
    SimTick timestamp{0};
    std::string buyerName;
    std::string sellerName;
    std::string itemId;
    uint32_t quantity{0};
    CurrencyUnits totalAmount{0};
    bool successful{false};
    std::string failureReason;
};

class VillageTreasury {
public:
    explicit VillageTreasury(CurrencyUnits initialFunds = 5000); // 50 Gold

    Wallet& GetWallet() { return m_wallet; }
    const Wallet& GetWallet() const { return m_wallet; }

    bool PaySalary(Wallet& recipient, CurrencyUnits amount, const std::string& recipientName, SimTick tick);
    bool CollectTax(Wallet& citizen, CurrencyUnits amount, const std::string& citizenName, SimTick tick);

private:
    Wallet m_wallet;
};

class TransactionSystem {
public:
    static TransactionSystem& Instance();

    bool ExecuteTrade(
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
    );

    const std::vector<TransactionRecord>& GetLedger() const { return m_ledger; }
    uint64_t GetTotalVolume() const { return m_totalVolumeCopper; }

    void ClearLedger() {
        m_ledger.clear();
        m_totalVolumeCopper = 0;
    }

private:
    TransactionSystem() = default;
    std::vector<TransactionRecord> m_ledger;
    uint64_t m_totalVolumeCopper{0};
};

} // namespace LivingRealms
