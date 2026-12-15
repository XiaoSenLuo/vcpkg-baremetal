# cmsis_device_h5 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32h5e5xx
# etc.) becomes an INTERFACE compile definition (-DSTM32H5E5xx) on the
# unofficial::st::cmsis::h5 target, which is picked up by the HAL library build
# (st-hal-h5) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-h5.a), which unofficial::st::cmsis::h5 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_h5
    REF 884b8dc78e41cbfca008363342b17f4a9e8641f7 # v1.7.0
    SHA512
        60c410ef8bd33c2e008fcb67b6c32044fe87f170173a53af39948282fa9c4f241d7b1641adafdbe04dd03c0650cce711e3fd7fe9ab939c6b8a1b896d9b95f696
    HEAD_REF main
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32H5F5xx, STM32H5F4xx, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32h5f5xx STM32H5F5xx
        stm32h5f4xx STM32H5F4xx
        stm32h5e4xx STM32H5E4xx
        stm32h573xx STM32H573xx
        stm32h563xx STM32H563xx
        stm32h562xx STM32H562xx
        stm32h503xx STM32H503xx
        stm32h533xx STM32H533xx
        stm32h523xx STM32H523xx
        stm32h543xx STM32H543xx
        stm32h553xx STM32H553xx
        stm32h5e5xx STM32H5E5xx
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
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-h5Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-h5 CONFIG_PATH lib/cmake/cmsis-st-h5)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-h5.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
