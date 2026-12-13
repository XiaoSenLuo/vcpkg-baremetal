# cmsis_device_f1 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32f103xb
# etc.) becomes an INTERFACE compile definition (-DSTM32F103xB) on the
# unofficial::st::cmsis::f1 target, which is picked up by the HAL library build
# (st-hal-f1) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-f1.a), which unofficial::st::cmsis::f1 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_f1
    REF c8e9a4a4f16b6d2cb2a2083cbe5161025280fb22 # v4.3.5
    SHA512
        5226bdbbb025b957935fb74b87326500ac35b7bb7fcba6867578d1e747f43682f4441de2997dd3a3cb07c5c811e1799cbd510f598f9ff57ec3e055b3c6d9f192
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder 'x' keeps its
# case in the macro names (STM32F103xB, STM32F105xC, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32f100xb STM32F100xB
        stm32f100xe STM32F100xE
        stm32f101x6 STM32F101x6
        stm32f101xb STM32F101xB
        stm32f101xe STM32F101xE
        stm32f101xg STM32F101xG
        stm32f102x6 STM32F102x6
        stm32f102xb STM32F102xB
        stm32f103x6 STM32F103x6
        stm32f103xb STM32F103xB
        stm32f103xe STM32F103xE
        stm32f103xg STM32F103xG
        stm32f105xc STM32F105xC
        stm32f107xc STM32F107xC
        startup WITH_STARTUP
        system WITH_SYSTEM
)

set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m3")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m3.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-f1Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-f1 CONFIG_PATH lib/cmake/cmsis-st-f1)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no startup/system): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-f1.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/License.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
