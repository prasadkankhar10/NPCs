#include "Core/NPC/Wallet.hpp"
#include <sstream>

namespace LivingRealms {

Wallet::Wallet(CurrencyUnits initialBalance)
    : m_balance(initialBalance) {
    if (initialBalance > 0) {
        m_totalIncome = initialBalance;
        m_history.push_back({0, initialBalance, "Initial Balance", m_balance});
    }
}

Wallet Wallet::FromGold(int64_t gold) {
    return Wallet(GoldToCopper(gold));
}

bool Wallet::Deposit(CurrencyUnits amount, const std::string& description, SimTick tick) {
    if (amount < 0) {
        return false;
    }
    m_balance += amount;
    m_totalIncome += amount;
    m_history.push_back({tick, amount, description, m_balance});
    return true;
}

bool Wallet::Withdraw(CurrencyUnits amount, const std::string& description, SimTick tick) {
    if (amount < 0 || m_balance < amount) {
        return false; // Prevent spending money they do not have
    }
    m_balance -= amount;
    m_totalExpenses += amount;
    m_history.push_back({tick, -amount, description, m_balance});
    return true;
}

bool Wallet::Transfer(Wallet& sender, Wallet& receiver, CurrencyUnits amount,
                      const std::string& description, SimTick tick) {
    if (amount < 0 || !sender.CanAfford(amount)) {
        return false;
    }
    if (!sender.Withdraw(amount, "Transfer to: " + description, tick)) {
        return false;
    }
    receiver.Deposit(amount, "Transfer from: " + description, tick);
    return true;
}

std::string Wallet::GetFormattedBalance() const {
    std::ostringstream ss;
    ss << GetGold() << "g " << GetSilver() << "s " << GetCopper() << "c";
    return ss.str();
}

} // namespace LivingRealms
