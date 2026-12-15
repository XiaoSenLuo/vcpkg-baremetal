# cmsis_device_u5 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32u545xx
# etc.) becomes an INTERFACE compile definition (-DSTM32U545xx) on the
# unofficial::st::cmsis::u5 target, which is picked up by the HAL library build
# (st-hal-u5) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-u5.a), which unofficial::st::cmsis::u5 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_u5
    REF 624374fa1e21ca195d6f2102ac0caaa50d0ea4c8 # v1.4.3
    SHA512
        e1014a61618b67854f799717a43027e17edffeef56820fdf5a755396fd56bb2718fe257aead2814b26f41787f5fdd664c9718b432ac20a4f4f676f74ec129ddf
    HEAD_REF main
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32U575xx, STM32U585xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32u575xx STM32U575xx
        stm32u585xx STM32U585xx
        stm32u595xx STM32U595xx
        stm32u599xx STM32U599xx
        stm32u5a5xx STM32U5A5xx
        stm32u5a9xx STM32U5A9xx
        stm32u5f7xx STM32U5F7xx
        stm32u5g7xx STM32U5G7xx
        stm32u5f9xx STM32U5F9xx
        stm32u5g9xx STM32U5G9xx
        stm32u535xx STM32U535xx
        stm32u545xx STM32U545xx
        startup WITH_STARTUP
        system WITH_SYSTEM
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
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-u5Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-u5 CONFIG_PATH lib/cmake/cmsis-st-u5)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-u5.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
