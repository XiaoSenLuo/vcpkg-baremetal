# stm32h7xx-hal-driver has no build system of its own; this port builds the
# HAL and LL sources into two static libraries with its own CMakeLists.txt.
# The device macros and CMSIS headers come transitively from the
# unofficial::st::cmsis::h7 dependency — H7 allows exactly ONE series feature
# there (mixed selections can lack peripherals). The HAL configuration header
# (stm32h7xx_hal_conf.h) is NOT provided by this port — it belongs to the
# application (STM32CubeMX output or a copy of the bundled template); the
# build uses a placeholder that delegates to the bundled template. LL has no
# configuration header; its oscillator values arrive as compile definitions
# from the ST_HAL_LL_CUSTOM_DEFINITIONS triplet variable.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/stm32h7xx-hal-driver
    REF 983e052cab4ff085978aaa7c598911b97561970c # v1.11.7 + CRYP/ADC/FMC fixes
    SHA512
        12aba2358d76f166169b2eaebfe5c6147e709b6c5160751de0a88948cb9df86b72fc190a3235fe64426bc9b1835d0d4d3b180662586e5d742a326a60c7867457
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES assert USE_FULL_ASSERT)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
# user can use custom conf file to build, ST_HAL_CUSTOM_CONF_FILE defined in triplet
if(DEFINED ST_HAL_CUSTOM_CONF_FILE AND EXISTS "${ST_HAL_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${ST_HAL_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/Inc/stm32h7xx_hal_conf.h")
else()
    file(RENAME "${SOURCE_PATH}/Inc/stm32h7xx_hal_conf_template.h" "${SOURCE_PATH}/Inc/stm32h7xx_hal_conf.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/st-hal-h7Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

if(USE_FULL_ASSERT)
    file(RENAME "${SOURCE_PATH}/Inc/stm32_assert_template.h" "${SOURCE_PATH}/Inc/stm32_assert.h")
endif()

set(ST_HAL_OPTIONS "")
# core validation only — the triplet's toolchain injects the ARM_NONE_EABI_*
# flags into every port build; forwarding them through cache variables is
# obsolete handling (see the cmsis-st-g0 validation-only convergence). The
# H7 family spans the CM7 core and the CM4 side of the dual-core devices, so
# both are legal.
if(DEFINED ARM_NONE_EABI_CPU AND NOT "${ARM_NONE_EABI_CPU}" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" MATCHES "^cortex-m(4|7)$")
        message(
            FATAL_ERROR
            "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n"
            "Please configure the target to cortex-m7, or cortex-m4 for the CM4 side of the dual-core devices."
        )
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
vcpkg_cmake_config_fixup(PACKAGE_NAME st-hal-h7 CONFIG_PATH lib/cmake/st-hal-h7)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
