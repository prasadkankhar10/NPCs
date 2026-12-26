#pragma once

#include "Core/Common/Types.hpp"
#include "Core/Common/Vector3.hpp"
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

struct Location {
    LocationId id;
    std::string name;
    std::string description;
    Vector3 coordinates;
    bool isIndoor{false};
    float safetyRating{1.0f}; // 0.0 (dangerous) to 1.0 (very safe)
};

class LocationRegistry {
public:
    static LocationRegistry& Instance();

    void RegisterLocation(const Location& loc);
    const Location* GetLocation(const LocationId& id) const;
    bool HasLocation(const LocationId& id) const;
    std::vector<Location> GetAllLocations() const;

    void ResetToDefaultVillage();

private:
    LocationRegistry();
    std::unordered_map<LocationId, Location> m_locations;
};

} // namespace LivingRealms
