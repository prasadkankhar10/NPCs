#pragma once

#include <algorithm>

namespace LivingRealms {

struct Personality {
    float hardworking{0.5f};
    float honesty{0.5f};
    float courage{0.5f};
    float greed{0.5f};
    float sociability{0.5f};
    float aggression{0.5f};
    float curiosity{0.5f};

    constexpr Personality() = default;

    constexpr Personality(float hw, float hon, float crg, float grd, float soc, float agg, float cur = 0.5f)
        : hardworking(hw), honesty(hon), courage(crg), greed(grd), sociability(soc), aggression(agg), curiosity(cur) {}

    void Clamp() {
        hardworking = std::clamp(hardworking, 0.0f, 1.0f);
        honesty = std::clamp(honesty, 0.0f, 1.0f);
        courage = std::clamp(courage, 0.0f, 1.0f);
        greed = std::clamp(greed, 0.0f, 1.0f);
        sociability = std::clamp(sociability, 0.0f, 1.0f);
        aggression = std::clamp(aggression, 0.0f, 1.0f);
        curiosity = std::clamp(curiosity, 0.0f, 1.0f);
    }
};

} // namespace LivingRealms
