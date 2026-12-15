# stm32l5xx_hal_driver has no build system of its own; this port builds the
# HAL and LL sources into two static libraries with its own CMakeLists.txt.
# The device macros and CMSIS headers come transitively from the
# unofficial::st::cmsis::l5 dependency — STM32L5 allows exactly ONE series feature there
# (mixed selections can lack peripherals). The HAL configuration header
# (stm32l5xx_hal_conf.h) is NOT provided by this port — it belongs to the
# application (STM32CubeMX output or a copy of the bundled template); the
# build uses a placeholder that delegates to the bundled template. LL has no
# configuration header; its oscillator values arrive as compile definitions
# from the ST_HAL_LL_CUSTOM_DEFINITIONS triplet variable.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/stm32l5xx_hal_driver
    REF e90a3a1a9743def142ed987929cdda8b705fa4ce # v1.0.7
    SHA512
        023fc2503b650e93d271a5346e282e387b72998fd3e8e564a7cd5ee13fc2a912997e895e9774d3238fd3a9fbfd7426ec4802d0daf227640bc7b2603413dd282b
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES assert USE_FULL_ASSERT)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
# user can use custom conf file to build, ST_HAL_CUSTOM_CONF_FILE defined in triplet
if(DEFINED ST_HAL_CUSTOM_CONF_FILE AND EXISTS "${ST_HAL_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${ST_HAL_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/Inc/stm32l5xx_hal_conf.h")
else()
    file(RENAME "${SOURCE_PATH}/Inc/stm32l5xx_hal_conf_template.h" "${SOURCE_PATH}/Inc/stm32l5xx_hal_conf.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/st-hal-l5Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

if(USE_FULL_ASSERT)
    file(RENAME "${SOURCE_PATH}/Inc/stm32_assert_template.h" "${SOURCE_PATH}/Inc/stm32_assert.h")
endif()

set(ST_HAL_OPTIONS "")
# core validation only — the triplet's toolchain injects the ARM_NONE_EABI_*
# flags into every port build (ARM_NONE_EABI_* are cache variables defined
# by arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m33")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m33.")
    endif()
endif()

# LL oscillator values (HSE_VALUE ...) come from the triplet as a list; lists
# cannot travel through vcpkg_cmake_configure(OPTIONS) — join to a
# space-separated string, the project side splits it back apart
if(DEFINED ST_HAL_LL_CUSTOM_DEFINITIONS AND NOT "${ST_HAL_LL_CUSTOM_DEFINITIONS}" STREQUAL "")
    string(JOIN " " ST_HAL_LL_CUSTOM_DEFINITIONS_JOINED ${ST_HAL_LL_CUSTOM_DEFINITIONS})
    list(APPEND ST_HAL_OPTIONS "-DST_HAL_LL_CUSTOM_DEFINITIONS=${ST_HAL_LL_CUSTOM_DEFINITIONS_JOINED}")
endif()
if(USE_FULL_ASSERT)
    list(APPEND ST_HAL_OPTIONS "-DUSE_FULL_ASSERT=1")
endif()

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_HAL_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME st-hal-l5 CONFIG_PATH lib/cmake/st-hal-l5)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
