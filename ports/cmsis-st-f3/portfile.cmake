# cmsis_device_f3 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32f378xx
# etc.) becomes an INTERFACE compile definition (-DSTM32F378xx) on the
# unofficial::st::cmsis::f3 target, which is picked up by the HAL library build
# (st-hal-f3) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-f3.a), which unofficial::st::cmsis::f3 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_f3
    REF 402c039a0a6d73c31303a05e6a1d6b8b59474fa1 # v2.3.9
    SHA512
        7239a93f57ee8cf1eb9d42496b458a48b806429b14f5b40f5a84152d598ad77c68259b0f59dd67bb837c4b4bbd6df426bcb328f69deeecd2a0b45d827e93495f
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32F301x8, STM32F302x8, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32f301x8 STM32F301x8
        stm32f302x8 STM32F302x8
        stm32f318xx STM32F318xx
        stm32f302xc STM32F302xC
        stm32f303xc STM32F303xC
        stm32f358xx STM32F358xx
        stm32f303x8 STM32F303x8
        stm32f334x8 STM32F334x8
        stm32f328xx STM32F328xx
        stm32f302xe STM32F302xE
        stm32f303xe STM32F303xE
        stm32f398xx STM32F398xx
        stm32f373xc STM32F373xC
        stm32f378xx STM32F378xx
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m4")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m4.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-f3Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-f3 CONFIG_PATH lib/cmake/cmsis-st-f3)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-f3.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
