# stm32l0xx_hal_driver has no upstream build system; this file builds the
# HAL and LL sources into two static libraries. The device macros and the
# CMSIS device/core headers come in transitively from unofficial::st::cmsis::l0.
# The export uses the standard CMake package config machinery: install(EXPORT)
# generates the targets file with one import location per configuration,
# which vcpkg's Release and Debug build passes populate separately and
# vcpkg_cmake_config_fixup merges into a single multi-config package under
# share/<port>/. Core validation lives in the portfile; the cpu/fpu flags
# stay with the triplet's toolchain, which injects them into every port
# build.

cmake_minimum_required(VERSION 3.20)
project(st-hal-l0 VERSION 1.10.7 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

find_package(cmsis-st-l0 CONFIG REQUIRED)

file(GLOB HAL_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/Src/stm32l0xx_hal*.c")
list(FILTER HAL_SOURCES EXCLUDE REGEX "_template")
file(GLOB LL_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/Src/stm32l0xx_ll_*.c")

add_library(st-hal-l0 STATIC ${HAL_SOURCES})
target_include_directories(
    st-hal-l0
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Inc> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
target_link_libraries(st-hal-l0 PUBLIC unofficial::st::cmsis::l0)
# USE_HAL_DRIVER pulls in the HAL configuration header
target_compile_definitions(st-hal-l0 PUBLIC USE_HAL_DRIVER)
if(USE_FULL_ASSERT)
    target_compile_definitions(st-hal-l0 PUBLIC USE_FULL_ASSERT)
endif()
set_target_properties(st-hal-l0 PROPERTIES EXPORT_NAME "hal::l0")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Inc/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
    PATTERN "stm32l0xx_hal*.h"
    PATTERN "stm32_hal_*.h"
    PATTERN "*_template.h" EXCLUDE
    PATTERN "stm32l0xx_ll_*.h" EXCLUDE
)

if(USE_FULL_ASSERT)
    install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/Inc/stm32_assert.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

add_library(st-ll-l0 STATIC ${LL_SOURCES})
target_include_directories(
    st-ll-l0
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Inc> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
target_link_libraries(st-ll-l0 PUBLIC unofficial::st::cmsis::l0)
# USE_FULL_LL_DRIVER enables the LL headers — it rides on the target for
# consumers too
target_compile_definitions(st-ll-l0 PUBLIC USE_FULL_LL_DRIVER)
if(USE_FULL_ASSERT)
    target_compile_definitions(st-ll-l0 PUBLIC USE_FULL_ASSERT)
endif()
# hardware oscillator values (HSE_VALUE ...) baked into the LL frequency
# helpers: the portfile passes the triplet's ST_HAL_LL_CUSTOM_DEFINITIONS
# space-joined (lists cannot travel through vcpkg_cmake_configure) — PUBLIC
# bakes them into the archive AND re-exports them, so consumer code compiles
# LL headers against the same values (closed loop via the triplet)
if(NOT "${ST_HAL_LL_CUSTOM_DEFINITIONS}" STREQUAL "")
    separate_arguments(ST_HAL_LL_CUSTOM_DEFINITIONS NATIVE_COMMAND "${ST_HAL_LL_CUSTOM_DEFINITIONS}")
    target_compile_definitions(st-ll-l0 PUBLIC ${ST_HAL_LL_CUSTOM_DEFINITIONS})
endif()
set_target_properties(st-ll-l0 PROPERTIES EXPORT_NAME "ll::l0")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Inc/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
    PATTERN "stm32l0xx_ll_*.h"
)

# per-board MSP/timebase templates for the consumer to adapt
file(GLOB HAL_TEMPLATES "${CMAKE_CURRENT_SOURCE_DIR}/Src/*_template.c")
install(FILES ${HAL_TEMPLATES} DESTINATION "${CMAKE_INSTALL_PREFIX}/src")

set(_st_hal_l0_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS st-hal-l0 st-ll-l0
    EXPORT st-hal-l0-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT st-hal-l0-targets
    FILE st-hal-l0-targets.cmake
    NAMESPACE unofficial::st::
    DESTINATION "${_st_hal_l0_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_st_hal_l0_cmakedir}"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)

install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    DESTINATION "${_st_hal_l0_cmakedir}"
)
