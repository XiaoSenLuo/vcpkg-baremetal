# cmsis_device_l0 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32l083xx
# etc.) becomes an INTERFACE compile definition (-DSTM32L083xx) on the
# unofficial::st::cmsis::l0 target, which is picked up by the HAL library build
# (st-hal-l0) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-l0.a), which unofficial::st::cmsis::l0 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_l0
    REF 7b7ae8cd71437331e1d7824f157d00c7bb4a5044 # v1.9.4
    SHA512
        283a45bdc30f7bf2cfda22e31e7cda9203f42536abd6c15115a683f290121e6dc973b936d2cefb926811190d5d21911329f74dd6e2545575d2410b2c489c43ee
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32L010x4, STM32L010x6, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32l010x4 STM32L010x4
        stm32l010x6 STM32L010x6
        stm32l010x8 STM32L010x8
        stm32l010xb STM32L010xB
        stm32l011xx STM32L011xx
        stm32l021xx STM32L021xx
        stm32l031xx STM32L031xx
        stm32l041xx STM32L041xx
        stm32l051xx STM32L051xx
        stm32l052xx STM32L052xx
        stm32l053xx STM32L053xx
        stm32l062xx STM32L062xx
        stm32l063xx STM32L063xx
        stm32l071xx STM32L071xx
        stm32l072xx STM32L072xx
        stm32l073xx STM32L073xx
        stm32l081xx STM32L081xx
        stm32l082xx STM32L082xx
        stm32l083xx STM32L083xx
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
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-l0Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-l0 CONFIG_PATH lib/cmake/cmsis-st-l0)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-l0.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
