# cmsis_device_l1 has no build system of its own; this port installs the
# CMSIS device headers and the system/startup template sources with its own
# CMakeLists.txt. The series feature selected in the manifest (stm32l162xe
# etc.) becomes an INTERFACE compile definition (-DSTM32L162xE) on the
# unofficial::st::cmsis::l1 target, which is picked up by the HAL library build
# (st-hal-l1) and by applications. The optional startup / system features
# compile the selected series' templates into one static library
# (libcmsis-st-l1.a), which unofficial::st::cmsis::l1 then exports in place of
# the header-only interface.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/cmsis_device_l1
    REF 69ed99e32827a72ea9594c081fb3efc7d47ef723 # v2.3.4
    SHA512
        2d5c610583a6bd7f89ee5a8896687bc273823d270f1780dd8a63ccfe533a4db998997fa536a2e8692e53d8a97043d8e00b35bcc093340dac99fa780c70811bc0
    HEAD_REF master
)

# FEATURES holds the port's active features (VCPKG_MANIFEST_FEATURES is a
# consumer-side toolchain variable and is empty in portfiles). Each series
# feature maps to its exact ST device macro — the placeholder letters keep
# their case in the macro names (STM32L100xB, STM32L100xBA, ...), so they are
# spelled out instead of being derived from the feature name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        stm32l100xb STM32L100xB
        stm32l100xba STM32L100xBA
        stm32l100xc STM32L100xC
        stm32l151xb STM32L151xB
        stm32l151xba STM32L151xBA
        stm32l151xc STM32L151xC
        stm32l151xca STM32L151xCA
        stm32l151xd STM32L151xD
        stm32l151xdx STM32L151xDX
        stm32l151xe STM32L151xE
        stm32l152xb STM32L152xB
        stm32l152xba STM32L152xBA
        stm32l152xc STM32L152xC
        stm32l152xca STM32L152xCA
        stm32l152xd STM32L152xD
        stm32l152xdx STM32L152xDX
        stm32l152xe STM32L152xE
        stm32l162xc STM32L162xC
        stm32l162xca STM32L162xCA
        stm32l162xd STM32L162xD
        stm32l162xdx STM32L162xDX
        stm32l162xe STM32L162xE
        startup WITH_STARTUP
        system WITH_SYSTEM
)

# options for the system/startup library build: feature switches
set(ST_CMSIS_OPTIONS "${FEATURE_OPTIONS}")

# core validation (ARM_NONE_EABI_* are cache variables defined by
# arm-none-eabi-config.cmake, which the triplet includes)
if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "cortex-m3")
        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n" "Please configure the target to cortex-m3.")
    endif()
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cmsis-st-l1Config.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${ST_CMSIS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cmsis-st-l1 CONFIG_PATH lib/cmake/cmsis-st-l1)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# header-only build (no system/startup): no library artifact exists, drop the
# empty lib dirs left behind by the config fixup
if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/lib/libcmsis-st-l1.a")
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/lib" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/License.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
