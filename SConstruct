#!/usr/bin/env python
import os

env = SConscript("godot-cpp/SConstruct")

env.Append(CPPPATH=[
    ".",
    "godot-cpp/include",
    "godot-cpp/gen/include",
    "godot-cpp/gdextension"
])

sources = [
    "Extension/register_types.cpp",
    "Extension/LivingRealmsSimulator.cpp",
    "Core/World/WorldClock.cpp",
    "Core/World/Location.cpp",
    "Core/NPC/Needs.cpp",
    "Core/NPC/Wallet.cpp",
    "Core/NPC/NPC.cpp",
    "Core/Schedules/Schedule.cpp",
    "Core/AI/UtilityAI.cpp",
    "Core/AI/GOAP.cpp",
    "Core/AI/ActionStateMachine.cpp",
    "Core/Economy/Item.cpp",
    "Core/Economy/Inventory.cpp",
    "Core/Economy/Recipe.cpp",
    "Core/Economy/TransactionSystem.cpp",
    "Core/Relationships/Relationship.cpp",
    "Core/Memory/Memory.cpp",
    "Core/Persistence/SaveSystem.cpp",
    "Core/Simulation/SimulationEngine.cpp"
]

library = env.SharedLibrary(
    "GodotProject/bin/living_realms_extension",
    source=sources
)

env.NoCache(library)
Default(library)
