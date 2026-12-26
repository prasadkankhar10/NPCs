#pragma once

#include "Core/Simulation/SimulationEngine.hpp"
#include <string>

namespace LivingRealms {

class SaveSystem {
public:
    static constexpr int SCHEMA_VERSION = 1;

    static bool SaveToFile(const SimulationEngine& sim, const std::string& filePath);
    static bool LoadFromFile(SimulationEngine& sim, const std::string& filePath);

    static std::string SerializeToJson(const SimulationEngine& sim);
    static bool DeserializeFromJson(SimulationEngine& sim, const std::string& jsonStr);
};

} // namespace LivingRealms
