# cmsis-device-h7 has no upstream build system; this file installs the CMSIS
# device headers and the system/startup template sources, and optionally
# builds them into a single static library (WITH_SYSTEM / WITH_STARTUP from
# the startup / system features). The export uses the standard CMake package
# config machinery: install(EXPORT) generates the targets file with one
# import location per configuration, which vcpkg's Release and Debug build
# passes populate separately and vcpkg_cmake_config_fixup merges into a
# single multi-config package under share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(cmsis-st-h7 VERSION 1.10.8 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

find_package(cmsis-6 CONFIG REQUIRED)

# single-core models are CM7-only parts; the dual-core models (the DUAL_CORE
# define in their device headers: STM32H745/47/55/57) pair a CM7 with a CM4
set(_st_h7_single_core_series
    STM32H723xx
    STM32H725xx
    STM32H730xx
    STM32H730xxQ
    STM32H733xx
    STM32H735xx
    STM32H742xx
    STM32H743xx
    STM32H750xx
    STM32H753xx
    STM32H7A3xx
    STM32H7A3xxQ
    STM32H7B0xx
    STM32H7B0xxQ
    STM32H7B3xx
    STM32H7B3xxQ
)
set(_st_h7_dual_core_series
    STM32H745xx
    STM32H745xG
    STM32H747xx
    STM32H747xG
    STM32H755xx
    STM32H757xx
)

# combined iteration order: single-core block first, then the dual-core
# supersets, each tracking chip configurations from low to high
set(_st_h7_series ${_st_h7_single_core_series} ${_st_h7_dual_core_series})

set(_st_startup_device "")
set(_st_startup_macro "")
set(_st_define_device "")
foreach(device IN LISTS _st_h7_series)
    if(DEFINED ${device} AND ${device})
        # startup file must be only one, because there is only one entry
        # point in the ld file; the macro order tracks chip configurations
        # from low to high, so keeping the last (highest) startup stays
        # compatible with the lower device identifiers
        string(TOLOWER "${device}" _st_startup_device)
        set(_st_startup_macro "${device}")
        list(APPEND _st_define_device "${device}")
    endif()
endforeach()

# the compiled library needs a series to pick the startup/system sources;
# the plain header-only install may legitimately ship without one
if((WITH_SYSTEM OR WITH_STARTUP) AND NOT _st_define_device)
    message(FATAL_ERROR "system / startup need at least one STM32H7 series feature selected (e.g. stm32h743xx)")
endif()

set(CMSIS_ST_CPU "cortex-m7" CACHE STRING "the dual-core device core")
set(cmsis_st_h7_cpu_values cortex-m7 cortex-m4)
set_property(CACHE CMSIS_ST_CPU PROPERTY STRINGS ${cmsis_st_h7_cpu_values})

if(CMSIS_ST_CPU AND NOT CMSIS_ST_CPU IN_LIST cmsis_st_h7_cpu_values)
    message(FATAL_ERROR "CMSIS_ST_CPU '${CMSIS_ST_CPU}' is invalid; valid values: ${cmsis_st_h7_cpu_values}")
endif()

# CORE_CM4 / CORE_CM7: the dual-core device headers pick core_cm4.h or
# core_cm7.h through them, and the define rides next to the device macro so
# the HAL build and applications see the same core. All core-compatibility
# checks live here, not in the portfile: CMSIS_ST_CPU is the portfile's
# explicit pass-through of the triplet's ARM_NONE_EABI_CPU (never read here
# directly). A single-core series fixes CORE_CM7 and the -mcpu (CM7-only
# parts, a cortex-m4 selection is rejected); a dual-core series — and the
# plain header-only install without a series — infers the core from
# CMSIS_ST_CPU, whose cpu/fpu flags stay with the triplet's toolchain. The
# startup's ".cpu cortex-m7" directive is inert for the generic Thumb-2 the
# file contains.
set(_st_core_define "")
set(_st_cpu_flags "")
if(NOT CMSIS_ST_CPU OR CMSIS_ST_CPU STREQUAL "cortex-m7")
    set(_st_core_define CORE_CM7)
    if(_st_startup_macro AND NOT _st_startup_macro IN_LIST _st_h7_dual_core_series)
        set(_st_cpu_flags -mcpu=cortex-m7)
    endif()
elseif(CMSIS_ST_CPU STREQUAL "cortex-m4")
    if(_st_startup_macro AND NOT _st_startup_macro IN_LIST _st_h7_dual_core_series)
        message(
            FATAL_ERROR
            "the single-core STM32H7 series (${_st_startup_macro}) build for the Cortex-M7 core only;"
            " the CM4 side exists on the dual-core series (STM32H745/47/55/57)"
        )
    endif()
    set(_st_core_define CORE_CM4)
else()
    message(
        FATAL_ERROR
        "CMSIS_ST_CPU is '${CMSIS_ST_CPU}' but STM32H7 needs cortex-m7, or cortex-m4 for the CM4 side of the dual-core series"
    )
endif()

set(_st_cmsis_lib_srcs "")
if(WITH_SYSTEM)
    list(APPEND _st_cmsis_lib_srcs Source/Templates/system_stm32h7xx.c)
endif()
if(WITH_STARTUP)
    list(APPEND _st_cmsis_lib_srcs "Source/Templates/gcc/startup_${_st_startup_device}.s")
endif()

if(WITH_SYSTEM OR WITH_STARTUP)
    add_library(cmsis-st-h7 STATIC ${_st_cmsis_lib_srcs})
    target_include_directories(
        cmsis-st-h7
        PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_compile_definitions(cmsis-st-h7 PUBLIC ${_st_define_device} ${_st_core_define})
    target_link_libraries(cmsis-st-h7 PUBLIC unofficial::cmsis-6::core)
    target_compile_options(cmsis-st-h7 PRIVATE ${_st_cpu_flags})
else()
    add_library(cmsis-st-h7 INTERFACE)
    target_include_directories(
        cmsis-st-h7
        INTERFACE
            $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include>
            $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_link_libraries(cmsis-st-h7 INTERFACE unofficial::cmsis-6::core)
    target_compile_definitions(cmsis-st-h7 INTERFACE ${_st_define_device} ${_st_core_define})
endif()

set_target_properties(cmsis-st-h7 PROPERTIES EXPORT_NAME "cmsis::h7")

install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Include/" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

# the template sources are always shipped for the consumer to add to their
# build (STM32CubeMX projects generate their own); the startup / system
# features add a ready-made static library on top
install(
    FILES "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/system_stm32h7xx.c"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src"
)

# upstream ships one startup per series written for the CM7; the CM4 side of
# the dual-core devices reuses the same file (ST convention — it contains
# only generic Thumb-2). The gcc/linker subdirectory carries ST's reference
# linker scripts, including the per-core variants of the dual-core devices.
install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/gcc/"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src/gcc"
    FILES_MATCHING
    PATTERN "*.s"
    PATTERN "*.ld"
)

set(_st_h7_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS cmsis-st-h7
    EXPORT cmsis-st-h7-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT cmsis-st-h7-targets
    FILE cmsis-st-h7-targets.cmake
    NAMESPACE unofficial::st::
    DESTINATION "${_st_h7_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_st_h7_cmakedir}"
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
    DESTINATION "${_st_h7_cmakedir}"
)
