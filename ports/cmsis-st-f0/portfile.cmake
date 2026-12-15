# cmsis_device_f0 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32f098xx
# etc.) becomes an INTERFACE compile definition (-DSTM32F098xx) on the
# unofficial::st::cmsis::f0 target, which is picked up by the HAL library build
# (st-hal-f0) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-f0.a), which unofficial::st::cmsis::f0 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_f0
    REF f6fbbfcdc80797779a7a1eec87f1002516ef0483 # v2.3.8
    SHA512
        a52d7fccde5042b1672e2201a1f13248ed32a3d3c03165c4ce313c22c36eb0a4288e7499a1474b9e308b6816a48fecec0abc554da6b7c111f009d6b94858cbee
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32F030x6, STM32F030x8, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32f030x6 STM32F030x6
        stm32f030x8 STM32F030x8
        stm32f031x6 STM32F031x6
        stm32f038xx STM32F038xx
        stm32f042x6 STM32F042x6
        stm32f048xx STM32F048xx
        stm32f070x6 STM32F070x6
        stm32f051x8 STM32F051x8
        stm32f058xx STM32F058xx
        stm32f071xb STM32F071xB
        stm32f072xb STM32F072xB
        stm32f078xx STM32F078xx
        stm32f070xb STM32F070xB
        stm32f091xc STM32F091xC
        stm32f098xx STM32F098xx
        stm32f030xc STM32F030xC
        stm32f048x6 STM32F048x6
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m0")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m0.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-f0Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-f0 CONFIG_PATH lib/cmake/cmsis-st-f0)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-f0.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
