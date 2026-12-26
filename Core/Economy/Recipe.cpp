#include "Core/Economy/Recipe.hpp"

namespace LivingRealms {

RecipeRegistry& RecipeRegistry::Instance() {
    static RecipeRegistry instance;
    return instance;
}

RecipeRegistry::RecipeRegistry() {
    ResetToDefaultRecipes();
}

void RecipeRegistry::RegisterRecipe(const Recipe& recipe) {
    m_recipes[recipe.id] = recipe;
}

const Recipe* RecipeRegistry::GetRecipe(const std::string& id) const {
    auto it = m_recipes.find(id);
    if (it != m_recipes.end()) {
        return &it->second;
    }
    return nullptr;
}

std::vector<Recipe> RecipeRegistry::GetAllRecipes() const {
    std::vector<Recipe> result;
    result.reserve(m_recipes.size());
    for (const auto& pair : m_recipes) {
        result.push_back(pair.second);
    }
    return result;
}

void RecipeRegistry::ResetToDefaultRecipes() {
    m_recipes.clear();

    // 1. Blacksmith (Karan)
    RegisterRecipe({
        "craft_sickle", "Forge Iron Sickle",
        {{"iron_ore", 1}, {"charcoal", 1}},
        {{"iron_sickle", 1}},
        60, "blacksmith_workshop"
    });

    RegisterRecipe({
        "craft_hoe", "Forge Farming Hoe",
        {{"iron_ore", 2}, {"charcoal", 1}},
        {{"iron_hoe", 1}},
        90, "blacksmith_workshop"
    });

    RegisterRecipe({
        "craft_sword", "Forge Talwar Sword",
        {{"iron_ore", 3}, {"charcoal", 2}},
        {{"iron_sword", 1}},
        180, "blacksmith_workshop"
    });

    // 2. Farmer (Aditya)
    RegisterRecipe({
        "harvest_crops", "Harvest Wheat & Grain",
        {},
        {{"wheat_grain", 3}, {"spiced_lentils", 2}},
        120, "farm_fields"
    });

    // 3. Healer (Aishwarya)
    RegisterRecipe({
        "brew_salve", "Prepare Healing Salve",
        {{"medicinal_herbs", 2}},
        {{"healing_salve", 1}},
        45, "healing_house"
    });

    RegisterRecipe({
        "brew_tonic", "Compound Fever Tonic",
        {{"medicinal_herbs", 3}},
        {{"fever_tonic", 1}},
        60, "healing_house"
    });

    // 4. Cooking
    RegisterRecipe({
        "cook_meal", "Cook Roti and Lentil Meal",
        {{"wheat_grain", 1}, {"spiced_lentils", 1}},
        {{"cooked_meal", 2}},
        30, ""
    });
}

} // namespace LivingRealms
