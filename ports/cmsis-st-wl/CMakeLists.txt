# cmsis_device_wl has no upstream build system; this file installs the CMSIS
# device headers and the system/startup template sources, and optionally
# builds them into a single static library (WITH_SYSTEM / WITH_STARTUP from
# the startup / system features). The export uses the standard CMake package
# config machinery: install(EXPORT) generates the targets file with one
# import location per configuration, which vcpkg's Release and Debug build
# passes populate separately and vcpkg_cmake_config_fixup merges into a
# single multi-config package under share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(cmsis-st-wl VERSION 1.4.0 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

find_package(cmsis-6 CONFIG REQUIRED)

# the WL family pairs a Cortex-M4 application core with a Cortex-M0+
# radio core (dual-core devices), and also ships single-core devices on
# either core — the lists below record which startup file upstream provides
# per device: WL_CM4_DEVICES have startup_<device>_cm4.s (or the plain
# Cortex-M4 file), WL_M0PLUS_DEVICES have startup_<device>_cm0plus.s,
# WL_PLAIN_STARTUPS are the Cortex-M4 devices whose startup file carries
# no core suffix
set(_st_wl_cm4_devices
    STM32WL54xx
    STM32WL55xx
    STM32WL5Mxx
    STM32WLE4xx
    STM32WLE5xx
)
set(_st_wl_m0plus_devices STM32WL54xx STM32WL55xx STM32WL5Mxx)
set(_st_wl_plain_startups STM32WLE4xx STM32WLE5xx)

# every device macro in the upstream ladder order (chip configurations from
# low to high — the highest selected series wins the startup slot)
set(_st_wl_series
    STM32WL55xx
    STM32WL54xx
    STM32WLE5xx
    STM32WLE4xx
    STM32WL5Mxx
)

set(_st_startup_device "")
set(_st_startup_macro "")
set(_st_define_device "")
foreach(device IN LISTS _st_wl_series)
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
    message(FATAL_ERROR "system / startup need at least one STM32WL series feature selected (e.g. stm32wl5mxx)")
endif()

# core selection: CMSIS_ST_CPU is the portfile's explicit pass-through of the
# triplet's ARM_NONE_EABI_CPU (never read here directly); cpu/fpu flags stay
# with the triplet's toolchain, which injects them into every port build.
# CORE_CM4 / CORE_CM0PLUS make the device headers pick core_cm4.h or
# core_cm0plus.h, and the define rides next to the device macro so the HAL
# build and applications see the same core
set(CMSIS_ST_CPU "cortex-m4" CACHE STRING "the device core")
set(cmsis_st_wl_cpu_values cortex-m4 cortex-m0plus)
set_property(CACHE CMSIS_ST_CPU PROPERTY STRINGS ${cmsis_st_wl_cpu_values})

if(CMSIS_ST_CPU AND NOT CMSIS_ST_CPU IN_LIST cmsis_st_wl_cpu_values)
    message(FATAL_ERROR "CMSIS_ST_CPU '${CMSIS_ST_CPU}' is invalid; valid values: ${cmsis_st_wl_cpu_values}")
endif()

set(_st_core_define "CORE_CM4")
set(_st_startup_core_suffix "_cm4")
if(CMSIS_ST_CPU STREQUAL "cortex-m0plus")
    set(_st_core_define CORE_CM0PLUS)
    set(_st_startup_core_suffix "_cm0plus")
endif()

# the selected device must have a startup file for the selected core
if(WITH_STARTUP AND _st_startup_macro)
    if(CMSIS_ST_CPU STREQUAL "cortex-m0plus")
        if(NOT _st_startup_macro IN_LIST _st_wl_m0plus_devices)
            message(
                FATAL_ERROR
                "${_st_startup_macro} runs on the Cortex-M4 application core; the Cortex-M0+ core belongs to the radio sub-system"
            )
        endif()
    elseif(NOT _st_startup_macro IN_LIST _st_wl_cm4_devices)
        message(
            FATAL_ERROR
            "${_st_startup_macro} runs on the Cortex-M0+ core (single-core radio devices); configure the target to cortex-m0plus"
        )
    elseif(_st_startup_macro IN_LIST _st_wl_plain_startups)
        set(_st_startup_core_suffix "")
    endif()
endif()

set(_st_cmsis_lib_srcs "")
if(WITH_SYSTEM)
    list(APPEND _st_cmsis_lib_srcs Source/Templates/system_stm32wlxx.c)
endif()
if(WITH_STARTUP)
    list(APPEND _st_cmsis_lib_srcs "Source/Templates/gcc/startup_${_st_startup_device}${_st_startup_core_suffix}.s")
endif()

if(WITH_SYSTEM OR WITH_STARTUP)
    add_library(cmsis-st-wl STATIC ${_st_cmsis_lib_srcs})
    target_include_directories(
        cmsis-st-wl
        PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_compile_definitions(cmsis-st-wl PUBLIC ${_st_define_device} ${_st_core_define})
    target_link_libraries(cmsis-st-wl PUBLIC unofficial::cmsis-6::core)
else()
    add_library(cmsis-st-wl INTERFACE)
    target_include_directories(
        cmsis-st-wl
        INTERFACE
            $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include>
            $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_link_libraries(cmsis-st-wl INTERFACE unofficial::cmsis-6::core)
    target_compile_definitions(cmsis-st-wl INTERFACE ${_st_define_device} ${_st_core_define})
endif()

set_target_properties(cmsis-st-wl PROPERTIES EXPORT_NAME "cmsis::wl")

install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Include/" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

# the template sources are always shipped for the consumer to add to their
# build (STM32CubeMX projects generate their own); the startup / system
# features add a ready-made static library on top
install(
    FILES "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/system_stm32wlxx.c"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src"
)

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/gcc/"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src/gcc"
    FILES_MATCHING
    PATTERN "*.s"
    PATTERN "*.ld"
)

set(_st_wl_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS cmsis-st-wl
    EXPORT cmsis-st-wl-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT cmsis-st-wl-targets
    FILE cmsis-st-wl-targets.cmake
    NAMESPACE unofficial::st::
    DESTINATION "${_st_wl_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_st_wl_cmakedir}"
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
    DESTINATION "${_st_wl_cmakedir}"
)
