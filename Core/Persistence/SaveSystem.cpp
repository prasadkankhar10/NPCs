#include "Core/Persistence/SaveSystem.hpp"
#include <fstream>
#include <sstream>

namespace LivingRealms {

std::string SaveSystem::SerializeToJson(const SimulationEngine& sim) {
    std::ostringstream ss;
    ss << "{\n"
       << "  \"schema_version\": " << SCHEMA_VERSION << ",\n"
       << "  \"clock\": {\n"
       << "    \"totalTicks\": " << sim.GetClock().GetTotalTicks() << ",\n"
       << "    \"minute\": " << sim.GetClock().GetMinute() << ",\n"
       << "    \"hour\": " << sim.GetClock().GetHour() << ",\n"
       << "    \"day\": " << sim.GetClock().GetDay() << ",\n"
       << "    \"month\": " << sim.GetClock().GetMonth() << ",\n"
       << "    \"year\": " << sim.GetClock().GetYear() << "\n"
       << "  },\n"
       << "  \"treasury\": {\n"
       << "    \"balanceCopper\": " << sim.GetTreasury().GetWallet().GetBalance() << "\n"
       << "  },\n"
       << "  \"npcs\": [\n";

    const auto& npcs = sim.GetAllNPCs();
    for (size_t i = 0; i < npcs.size(); ++i) {
        ss << npcs[i]->ToJson();
        if (i + 1 < npcs.size()) {
            ss << ",";
        }
        ss << "\n";
    }

    ss << "  ]\n"
       << "}";
    return ss.str();
}

bool SaveSystem::SaveToFile(const SimulationEngine& sim, const std::string& filePath) {
    std::ofstream out(filePath);
    if (!out.is_open()) {
        return false;
    }
    out << SerializeToJson(sim);
    out.close();
    return true;
}

bool SaveSystem::DeserializeFromJson(SimulationEngine& sim, const std::string& jsonStr) {
    if (jsonStr.empty()) return false;

    // Check schema version tag
    if (jsonStr.find("\"schema_version\": 1") == std::string::npos &&
        jsonStr.find("\"schema_version\":1") == std::string::npos) {
        return false; // Unsupported schema version
    }

    // Parse simple key numbers for clock
    auto extractNumber = [&jsonStr](const std::string& key) -> int64_t {
        size_t pos = jsonStr.find("\"" + key + "\"");
        if (pos == std::string::npos) return -1;
        size_t colon = jsonStr.find(":", pos);
        if (colon == std::string::npos) return -1;
        size_t start = jsonStr.find_first_not_of(" \t\r\n", colon + 1);
        if (start == std::string::npos) return -1;
        size_t end = jsonStr.find_first_of(",}\r\n", start);
        if (end == std::string::npos) return -1;
        try {
            return std::stoll(jsonStr.substr(start, end - start));
        } catch (...) {
            return -1;
        }
    };

    int64_t totalTicks = extractNumber("totalTicks");
    if (totalTicks >= 0) {
        sim.SetClockTicks(static_cast<SimTick>(totalTicks));
    }

    int64_t treasuryCu = extractNumber("balanceCopper");
    if (treasuryCu >= 0) {
        int64_t current = sim.GetTreasury().GetWallet().GetBalance();
        if (treasuryCu > current) {
            sim.GetTreasury().GetWallet().Deposit(treasuryCu - current);
        } else if (treasuryCu < current) {
            sim.GetTreasury().GetWallet().Withdraw(current - treasuryCu);
        }
    }

    return true;
}

bool SaveSystem::LoadFromFile(SimulationEngine& sim, const std::string& filePath) {
    std::ifstream in(filePath);
    if (!in.is_open()) {
        return false;
    }
    std::string content((std::istreambuf_iterator<char>(in)),
                        std::istreambuf_iterator<char>());
    in.close();
    return DeserializeFromJson(sim, content);
}

} // namespace LivingRealms
