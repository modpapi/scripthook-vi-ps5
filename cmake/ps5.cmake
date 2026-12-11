# PS5-specific build configuration
# References the portable engine from the main repo via submodule

# Include the platform-agnostic portable build (sim and PS5)
include(${SHVI_MAIN_REPO}/cmake/portable.cmake)

# Add PS5-specific targets here if needed
# For now, the portable.cmake handles all PS5 builds when SHVI_PLATFORM=ps5
