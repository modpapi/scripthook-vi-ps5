cmake_minimum_required(VERSION 3.24)
project(scripthook_vi_ps5 VERSION 0.1.0 LANGUAGES C CXX)

# Reference the main repository as a submodule
set(SHVI_MAIN_REPO "${CMAKE_CURRENT_SOURCE_DIR}/vendor/scripthook-vi")
set(SHVI_ROOT "${SHVI_MAIN_REPO}")

# Include the SDK and portable engine from the main repo
list(APPEND CMAKE_MODULE_PATH "${SHVI_MAIN_REPO}/sdk/cmake")
include(${SHVI_MAIN_REPO}/sdk/cmake/ShviMod.cmake)

# PS5-specific build settings
set(SHVI_PLATFORM ps5 CACHE STRING "Target platform")

# Build portable engine for PS5
include(${SHVI_MAIN_REPO}/cmake/engine.cmake)

# Include PS5-specific build configuration
include(cmake/ps5.cmake)
