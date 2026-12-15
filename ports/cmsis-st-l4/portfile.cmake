# cmsis_device_l4 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32l4s9xx
# etc.) becomes an INTERFACE compile definition (-DSTM32L4S9xx) on the
# unofficial::st::cmsis::l4 target, which is picked up by the HAL library build
# (st-hal-l4) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-l4.a), which unofficial::st::cmsis::l4 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_l4
    REF dc04e41afbd7c204cd09f2fa5dd29658efbaff6c # v1.7.5
    SHA512
        142fbd2d6adfc348dfa39424f423df405415116b282ee039906e6857649810f9a33553d567bf8bbecada66aa2b54b606903d86c892a6b06bc5ed75222afb7ed8
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32L412xx, STM32L422xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32l412xx STM32L412xx
        stm32l422xx STM32L422xx
        stm32l431xx STM32L431xx
        stm32l432xx STM32L432xx
        stm32l433xx STM32L433xx
        stm32l442xx STM32L442xx
        stm32l443xx STM32L443xx
        stm32l451xx STM32L451xx
        stm32l452xx STM32L452xx
        stm32l462xx STM32L462xx
        stm32l471xx STM32L471xx
        stm32l475xx STM32L475xx
        stm32l476xx STM32L476xx
        stm32l485xx STM32L485xx
        stm32l486xx STM32L486xx
        stm32l496xx STM32L496xx
        stm32l4a6xx STM32L4A6xx
        stm32l4p5xx STM32L4P5xx
        stm32l4q5xx STM32L4Q5xx
        stm32l4r5xx STM32L4R5xx
        stm32l4r7xx STM32L4R7xx
        stm32l4r9xx STM32L4R9xx
        stm32l4s5xx STM32L4S5xx
        stm32l4s7xx STM32L4S7xx
        stm32l4s9xx STM32L4S9xx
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
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-l4Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-l4 CONFIG_PATH lib/cmake/cmsis-st-l4)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-l4.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
