# stm32f1xx_hal_driver has no upstream build system; this file builds the
# HAL and LL sources into two static libraries. The device macros and the
# CMSIS device/core headers come in transitively from unofficial::st::cmsis::f1
# — every series feature selected there may coexist, one macro set of objects
# serves them all. The export uses the standard CMake package config
# machinery: install(EXPORT) generates the targets file with one import
# location per configuration, which vcpkg's Release and Debug build passes
# populate separately and vcpkg_cmake_config_fixup merges into a single
# multi-config package under share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(st-hal-f1 VERSION 1.1.10 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

find_package(cmsis-st-f1 CONFIG REQUIRED)

file(GLOB HAL_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/Src/stm32f1xx_hal*.c")
list(FILTER HAL_SOURCES EXCLUDE REGEX "_template")
file(GLOB LL_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/Src/stm32f1xx_ll_*.c")

# the whole F1 family is Cortex-M3 without an FPU; the triplet's toolchain
# injects the same core flags, so these are the family-typical defaults
set(_st_hal_cpu_flags
    -mcpu=cortex-m3
    -mfpu=auto
    -mfloat-abi=soft
    -mthumb
    -mthumb-interwork
)

add_library(st-hal-f1 STATIC ${HAL_SOURCES})
target_include_directories(
    st-hal-f1
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Inc> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
# the delegating stm32f1xx_hal_conf.h placeholder sits in Inc/ (the portfile
# renames the template there); the application's own configuration must win
# on the consumer side
target_link_libraries(st-hal-f1 PUBLIC unofficial::st::cmsis::f1)
# USE_HAL_DRIVER pulls in the HAL configuration header
target_compile_definitions(st-hal-f1 PUBLIC USE_HAL_DRIVER)
if(USE_FULL_ASSERT)
    target_compile_definitions(st-hal-f1 PUBLIC USE_FULL_ASSERT)
endif()
target_compile_options(st-hal-f1 PRIVATE ${_st_hal_cpu_flags})
set_target_properties(st-hal-f1 PROPERTIES EXPORT_NAME "hal::f1")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Inc/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
    PATTERN "stm32f1xx_hal*.h"
    PATTERN "stm32_hal_*.h"
    PATTERN "*_template.h" EXCLUDE
    PATTERN "stm32f1xx_ll_*.h" EXCLUDE
)

if(USE_FULL_ASSERT)
    install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/Inc/stm32_assert.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

add_library(st-ll-f1 STATIC ${LL_SOURCES})
target_include_directories(
    st-ll-f1
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Inc> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
target_link_libraries(st-ll-f1 PUBLIC unofficial::st::cmsis::f1)
# USE_FULL_LL_DRIVER enables the LL headers — it rides on the target for
# consumers too
target_compile_definitions(st-ll-f1 PUBLIC USE_FULL_LL_DRIVER)
if(USE_FULL_ASSERT)
    target_compile_definitions(st-ll-f1 PUBLIC USE_FULL_ASSERT)
endif()
target_compile_options(st-ll-f1 PRIVATE ${_st_hal_cpu_flags})
# hardware oscillator values (HSE_VALUE ...) baked into the LL frequency
# helpers: the portfile passes the triplet's ST_HAL_LL_CUSTOM_DEFINITIONS
# space-joined (lists cannot travel through vcpkg_cmake_configure) — PUBLIC
# bakes them into the archive AND re-exports them, so consumer code compiles
# LL headers against the same values (closed loop via the triplet)
if(NOT "${ST_HAL_LL_CUSTOM_DEFINITIONS}" STREQUAL "")
    separate_arguments(ST_HAL_LL_CUSTOM_DEFINITIONS NATIVE_COMMAND "${ST_HAL_LL_CUSTOM_DEFINITIONS}")
    target_compile_definitions(st-ll-f1 PUBLIC ${ST_HAL_LL_CUSTOM_DEFINITIONS})
endif()
set_target_properties(st-ll-f1 PROPERTIES EXPORT_NAME "ll::f1")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Inc/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
    PATTERN "stm32f1xx_ll_*.h"
)

# per-board MSP/timebase templates for the consumer to adapt
file(GLOB HAL_TEMPLATES "${CMAKE_CURRENT_SOURCE_DIR}/Src/*_template.c")
install(FILES ${HAL_TEMPLATES} DESTINATION "${CMAKE_INSTALL_PREFIX}/src")

set(_st_hal_f1_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS st-hal-f1 st-ll-f1
    EXPORT st-hal-f1-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT st-hal-f1-targets
    FILE st-hal-f1-targets.cmake
    NAMESPACE unofficial::st::
    DESTINATION "${_st_hal_f1_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_st_hal_f1_cmakedir}"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)

install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    DESTINATION "${_st_hal_f1_cmakedir}"
)
