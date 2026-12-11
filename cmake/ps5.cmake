# PS5-specific build configuration
# Builds the PS5 payload and runtime, using the portable engine from the main repo

enable_testing()

# Build samples as mods
shvi_add_mod(hello_engine SOURCES ${SHVI_ROOT}/samples/hello_engine/hello_engine.c)
shvi_add_mod(menu_demo SOURCES ${SHVI_ROOT}/samples/menu_demo/menu_demo.cpp)
shvi_add_mod(trainer SOURCES ${SHVI_ROOT}/samples/trainer/trainer_main.cpp)

# PS5 payload: the ELF loader that injects into the game
# This would be built from platforms/ps5/payload/main.c with the PS5 SDK
# For now, the payload build is external and brings in pre-built artifacts

# PS5 runtime: the mod runtime that runs inside the game
# This builds with the portable engine + PS5-specific code
message(STATUS "PS5 build configuration loaded")
message(STATUS "  Portable engine: ${SHVI_ROOT}/src/engine")
message(STATUS "  PS5 runtime: ${CMAKE_CURRENT_SOURCE_DIR}/platforms/ps5/runtime")
message(STATUS "  PS5 payload: ${CMAKE_CURRENT_SOURCE_DIR}/platforms/ps5/payload")
