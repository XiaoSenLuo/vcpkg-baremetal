# cmsis_device_l5 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32l562xx
# etc.) becomes an INTERFACE compile definition (-DSTM32L562xx) on the
# unofficial::st::cmsis::l5 target, which is picked up by the HAL library build
# (st-hal-l5) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-l5.a), which unofficial::st::cmsis::l5 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_l5
    REF e237398c0cbae890f4659f74fe6b64cae339b6a0 # v1.0.7
    SHA512
        f156ed1406aa181a43b5a008157567a1c689aa466588b6fcf27696584c4525f47ea981188da507781df0abc3d2deaf5aafca331ad09f8c815cf259e48d901c66
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32L552xx, STM32L562xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES stm32l552xx STM32L552xx stm32l562xx STM32L562xx startup WITH_STARTUP system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m33")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m33.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-l5Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-l5 CONFIG_PATH lib/cmake/cmsis-st-l5)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-l5.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
