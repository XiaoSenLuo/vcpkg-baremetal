# cmsis-device-h7 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32h743xx
# etc.) becomes an INTERFACE compile definition (-DSTM32H743xx) on the
# unofficial::st::cmsis::h7 target, which is picked up by the HAL library build
# (st-hal-h7) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-h7.a), which unofficial::st::cmsis::h7 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis-device-h7
    REF 693f8f0a37e7396b234e177f7570b818de0f45bd # v1.10.8 + LPUART1 IS_UART_INSTANCE fix
    SHA512
        924377768f3df684c31719f972738ec31759550e6dc44fad621faca5e913aa68b1881662ee070c9b8efe460ac1cff3c049555c18fdf90e7a099f6922d0e0fad4
    HEAD_REF main
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32H745xG, STM32H730xxQ, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32h723xx STM32H723xx
        stm32h725xx STM32H725xx
        stm32h730xx STM32H730xx
        stm32h730xxq STM32H730xxQ
        stm32h733xx STM32H733xx
        stm32h735xx STM32H735xx
        stm32h742xx STM32H742xx
        stm32h743xx STM32H743xx
        stm32h750xx STM32H750xx
        stm32h753xx STM32H753xx
        stm32h745xx STM32H745xx
        stm32h745xg STM32H745xG
        stm32h747xx STM32H747xx
        stm32h747xg STM32H747xG
        stm32h755xx STM32H755xx
        stm32h757xx STM32H757xx
        stm32h7a3xx STM32H7A3xx
        stm32h7a3xxq STM32H7A3xxQ
        stm32h7b0xx STM32H7B0xx
        stm32h7b0xxq STM32H7B0xxQ
        stm32h7b3xx STM32H7B3xx
        stm32h7b3xxq STM32H7B3xxQ
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build plus the core selection,
# passed explicitly as CMSIS_ST_CPU — ARM_NONE_EABI_CPU is never read in the
# project directly, and every core-compatibility check (single-core vs
# dual-core series vs cortex-m4/cortex-m7) lives in the CMakeLists. FPU/ABI
# flags stay with the triplet's toolchain, which injects them into every
# port build.
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    list(APPEND ST_CMSIS_OPTIONS "-DCMSIS_ST_CPU=${ARM_NONE_EABI_CPU}")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-h7Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-h7 CONFIG_PATH lib/cmake/cmsis-st-h7)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-h7.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
