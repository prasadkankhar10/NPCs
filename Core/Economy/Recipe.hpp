#pragma once

#include "Core/Common/Types.hpp"
#include <string>
#include <unordered_map>
#include <vector>

namespace LivingRealms {

struct Ingredient {
    std::string itemId;
    uint32_t quantity{1};
};

struct Recipe {
    std::string id;
    std::string name;
    std::vector<Ingredient> inputs;
    std::vector<Ingredient> outputs;
    uint32_t craftingTimeMinutes{60};
    std::string requiredWorkplaceId;
};

class RecipeRegistry {
public:
    static RecipeRegistry& Instance();

    void RegisterRecipe(const Recipe& recipe);
    const Recipe* GetRecipe(const std::string& id) const;
    std::vector<Recipe> GetAllRecipes() const;

    void ResetToDefaultRecipes();

private:
    RecipeRegistry();
    std::unordered_map<std::string, Recipe> m_recipes;
};

} // namespace LivingRealms
