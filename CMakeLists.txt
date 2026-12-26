cmake_minimum_required(VERSION 3.16)
project(LIVING_REALMS VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(MSVC)
    add_compile_options(/W4 /permissive- /utf-8)
else()
    add_compile_options(-Wall -Wextra -Wpedantic)
endif()

# Core static library
set(CORE_SOURCES
    Core/World/WorldClock.cpp
    Core/World/Location.cpp
    Core/NPC/Needs.cpp
    Core/NPC/Wallet.cpp
    Core/NPC/NPC.cpp
    Core/Schedules/Schedule.cpp
    Core/AI/UtilityAI.cpp
    Core/AI/GOAP.cpp
    Core/AI/ActionStateMachine.cpp
    Core/Economy/Item.cpp
    Core/Economy/Inventory.cpp
    Core/Economy/Recipe.cpp
    Core/Economy/TransactionSystem.cpp
    Core/Relationships/Relationship.cpp
    Core/Memory/Memory.cpp
    Core/Persistence/SaveSystem.cpp
    Core/Simulation/SimulationEngine.cpp
)

set(CORE_HEADERS
    Core/Common/Types.hpp
    Core/Common/Vector3.hpp
    Core/World/WorldClock.hpp
    Core/World/Location.hpp
    Core/NPC/Identity.hpp
    Core/NPC/Personality.hpp
    Core/NPC/Needs.hpp
    Core/NPC/Wallet.hpp
    Core/NPC/NPC.hpp
    Core/Schedules/Schedule.hpp
    Core/AI/UtilityAI.hpp
    Core/AI/GOAP.hpp
    Core/AI/ActionStateMachine.hpp
    Core/Economy/Item.hpp
    Core/Economy/Inventory.hpp
    Core/Economy/Recipe.hpp
    Core/Economy/TransactionSystem.hpp
    Core/Relationships/Relationship.hpp
    Core/Memory/Memory.hpp
    Core/Persistence/SaveSystem.hpp
    Core/Simulation/SimulationEngine.hpp
)

add_library(LivingRealmsCore STATIC ${CORE_SOURCES} ${CORE_HEADERS})
target_include_directories(LivingRealmsCore PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})

# Console Application
add_executable(living_realms_app App/Main.cpp)
target_link_libraries(living_realms_app PRIVATE LivingRealmsCore)

# Unit & Invariant Tests
add_executable(living_realms_tests
    Tests/TestMain.cpp
    Tests/Test_NPC.cpp
    Tests/Test_Simulation.cpp
    Tests/Test_AI.cpp
    Tests/Test_Economy.cpp
    Tests/Test_Social_Memory.cpp
    Tests/Test_Persistence.cpp
)
target_link_libraries(living_realms_tests PRIVATE LivingRealmsCore)

# GDExtension Native Shared Library for Godot 4
add_library(living_realms_extension SHARED
    Extension/register_types.cpp
    Extension/LivingRealmsSimulator.cpp
)

target_include_directories(living_realms_extension PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/godot-cpp/include
    ${CMAKE_CURRENT_SOURCE_DIR}/godot-cpp/gen/include
    ${CMAKE_CURRENT_SOURCE_DIR}/godot-cpp/gdextension
)

target_compile_definitions(living_realms_extension PRIVATE
    TYPED_METHOD_BIND
    NOMINMAX
)

if(MSVC)
    target_compile_options(living_realms_extension PRIVATE
        /wd4244 /wd4305 /wd4101 /wd4018 /wd4267 /wd4100 /wd4201 /wd4127
    )
    set_property(TARGET living_realms_extension PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
    set_property(TARGET LivingRealmsCore PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
    set_property(TARGET living_realms_app PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
    set_property(TARGET living_realms_tests PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
endif()

target_link_libraries(living_realms_extension PRIVATE
    LivingRealmsCore
    ${CMAKE_CURRENT_SOURCE_DIR}/godot-cpp/bin/libgodot-cpp.windows.template_release.x86_64.lib
)

set_target_properties(living_realms_extension PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/GodotProject/bin"
    RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_SOURCE_DIR}/GodotProject/bin"
    RUNTIME_OUTPUT_DIRECTORY_DEBUG "${CMAKE_CURRENT_SOURCE_DIR}/GodotProject/bin"
    OUTPUT_NAME "living_realms_extension"
)

# Enable CTest
enable_testing()
add_test(NAME CoreSystemTests COMMAND living_realms_tests)
