#pragma once

#include "Core/Common/Types.hpp"
#include <string>

namespace LivingRealms {

enum class Occupation {
    Blacksmith,
    Farmer,
    Merchant,
    Healer,
    Guard,
    Villager
};

inline const char* OccupationToString(Occupation occ) {
    switch (occ) {
        case Occupation::Blacksmith: return "Blacksmith";
        case Occupation::Farmer: return "Farmer";
        case Occupation::Merchant: return "Merchant";
        case Occupation::Healer: return "Healer";
        case Occupation::Guard: return "Village Guard";
        case Occupation::Villager: return "Villager";
    }
    return "Unknown";
}

struct Identity {
    NPCId id{0};
    std::string name;
    uint32_t age{25};
    Occupation occupation{Occupation::Villager};
    LocationId homeLocationId;
    LocationId workplaceLocationId;
    std::string shortTermGoal;
    std::string longTermGoal;
};

} // namespace LivingRealms
