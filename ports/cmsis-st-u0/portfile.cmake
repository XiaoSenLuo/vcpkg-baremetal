# cmsis_device_u0 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32u031xx
# etc.) becomes an INTERFACE compile definition (-DSTM32U031xx) on the
# unofficial::st::cmsis::u0 target, which is picked up by the HAL library build
# (st-hal-u0) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-u0.a), which unofficial::st::cmsis::u0 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_u0
    REF e3a627c6a5bc4eb2388e1885a95cc155e1672253 # v1.3.0
    SHA512
        fef3b46ce7421fae9ecdca29df8ac2e2ac80428355bf24915a2d720b55f1a3875803357ca19c321cba1a49b0f330d239f139a478f82e15dcf5102291e7e61faf
    HEAD_REF main
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32U073xx, STM32U083xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32u073xx STM32U073xx
        stm32u083xx STM32U083xx
        stm32u031xx STM32U031xx
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m0plus")
        message(
            FATAL_ERROR
            "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n"
            "Please configure the target to cortex-m0plus."
        )
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-u0Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-u0 CONFIG_PATH lib/cmake/cmsis-st-u0)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-u0.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
