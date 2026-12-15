# cmsis_device_f7 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32f750xx
# etc.) becomes an INTERFACE compile definition (-DSTM32F750xx) on the
# unofficial::st::cmsis::f7 target, which is picked up by the HAL library build
# (st-hal-f7) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-f7.a), which unofficial::st::cmsis::f7 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_f7
    REF 52e4aad017cd5daa760cb5803f96dfa77a0d6d85 # v1.2.11
    SHA512
        7385fa4f18dfb1b5c54e47cd6090bb25ca3ba5f402d531e2ec5a5bc57bf85aa6e6075a345a476879ebd87135f32f0af996041f16ff14c1e6a9073ec82c25fbe1
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32F756xx, STM32F746xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32f756xx STM32F756xx
        stm32f746xx STM32F746xx
        stm32f745xx STM32F745xx
        stm32f765xx STM32F765xx
        stm32f767xx STM32F767xx
        stm32f769xx STM32F769xx
        stm32f777xx STM32F777xx
        stm32f779xx STM32F779xx
        stm32f722xx STM32F722xx
        stm32f723xx STM32F723xx
        stm32f732xx STM32F732xx
        stm32f733xx STM32F733xx
        stm32f730xx STM32F730xx
        stm32f750xx STM32F750xx
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m7")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m7.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-f7Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-f7 CONFIG_PATH lib/cmake/cmsis-st-f7)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-f7.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
