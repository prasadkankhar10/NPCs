#pragma once

#include "Core/Common/Types.hpp"
#include <string>
#include <vector>

namespace LivingRealms {

struct FinancialRecord {
    SimTick timestamp{0};
    CurrencyUnits amount{0}; // positive for income, negative for expense
    std::string description;
    CurrencyUnits balanceAfter{0};
};

class Wallet {
public:
    explicit Wallet(CurrencyUnits initialBalance = 0);
    static Wallet FromGold(int64_t gold);

    CurrencyUnits GetBalance() const { return m_balance; }
    int64_t GetGold() const { return m_balance / COPPER_PER_GOLD; }
    int64_t GetSilver() const { return (m_balance % COPPER_PER_GOLD) / COPPER_PER_SILVER; }
    int64_t GetCopper() const { return m_balance % COPPER_PER_SILVER; }

    bool CanAfford(CurrencyUnits amount) const { return amount >= 0 && m_balance >= amount; }

    bool Deposit(CurrencyUnits amount, const std::string& description = "Deposit", SimTick tick = 0);
    bool Withdraw(CurrencyUnits amount, const std::string& description = "Withdrawal", SimTick tick = 0);

    // Atomic transfer between two wallets
    static bool Transfer(Wallet& sender, Wallet& receiver, CurrencyUnits amount,
                         const std::string& description = "Payment", SimTick tick = 0);

    CurrencyUnits GetTotalIncome() const { return m_totalIncome; }
    CurrencyUnits GetTotalExpenses() const { return m_totalExpenses; }
    const std::vector<FinancialRecord>& GetHistory() const { return m_history; }

    std::string GetFormattedBalance() const;

private:
    CurrencyUnits m_balance{0};
    CurrencyUnits m_totalIncome{0};
    CurrencyUnits m_totalExpenses{0};
    std::vector<FinancialRecord> m_history;
};

} // namespace LivingRealms
