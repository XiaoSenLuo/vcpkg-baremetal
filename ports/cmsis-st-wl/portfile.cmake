# cmsis_device_wl has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32wl5mxx
# etc.) becomes an INTERFACE compile definition (-DSTM32WL5Mxx) on the
# unofficial::st::cmsis::wl target, which is picked up by the HAL library build
# (st-hal-wl) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-wl.a), which unofficial::st::cmsis::wl then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_wl
    REF 71a0b7860e700f7ca11afe4c4afd6cef684ad9bb # v1.4.0
    SHA512
        03598703decab15c052b47d5f459c49e633cd20ad6fb0289589841a30f9281d6ee0eff9b684e33421b2ddea2c1c2a0d211bbbbec1e2c7b8c4cd931540399c4cf
    HEAD_REF main
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32WL55xx, STM32WL54xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32wl55xx STM32WL55xx
        stm32wl54xx STM32WL54xx
        stm32wle5xx STM32WLE5xx
        stm32wle4xx STM32WLE4xx
        stm32wl5mxx STM32WL5Mxx
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches, plus the core selection (see below)
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core selection for the library build, passed explicitly as CMSIS_ST_CPU —
# ARM_NONE_EABI_CPU is never read in the project directly, and every
# core-compatibility check (Cortex-M4 application core vs Cortex-M0+ radio
# core) lives in the CMakeLists. FPU/ABI flags stay with the triplet's
# toolchain, which injects them into every port build.
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" MATCHES "^cortex-m(4|0plus)$")
        message(
            FATAL_ERROR
            "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n"
            "Please configure the target to cortex-m4, or cortex-m0plus for the radio core of the dual-core devices."
        )
    endif()
    list(APPEND ST_CMSIS_OPTIONS "-DCMSIS_ST_CPU=${ARM_NONE_EABI_CPU}")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-wlConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-wl CONFIG_PATH lib/cmake/cmsis-st-wl)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-wl.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
