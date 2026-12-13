# cmsis_device_f1 has no upstream build system; this file installs the CMSIS
# device headers and the system/startup template sources, and optionally
# builds them into a single static library (WITH_SYSTEM / WITH_STARTUP from
# the startup / system features). The export uses the standard CMake package
# config machinery: install(EXPORT) generates the targets file with one
# import location per configuration, which vcpkg's Release and Debug build
# passes populate separately and vcpkg_cmake_config_fixup merges into a
# single multi-config package under share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(cmsis-st-f1 VERSION 4.3.5 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

find_package(cmsis-6 CONFIG REQUIRED)

set(_st_f1_series
    STM32F100xB
    STM32F100xE
    STM32F101x6
    STM32F101xB
    STM32F101xE
    STM32F101xG
    STM32F102x6
    STM32F102xB
    STM32F103x6
    STM32F103xB
    STM32F103xE
    STM32F103xG
    STM32F105xC
    STM32F107xC
)

set(_st_startup_device "")
set(_st_define_device "")
foreach(device IN LISTS _st_f1_series)
    if(DEFINED ${device} AND ${device})
        # startup file must be only one, because there is only one entry
        # point in the ld file; the macro order tracks chip configurations
        # from low to high (ST's own order in stm32f1xx.h), so keeping the
        # last (highest) startup stays compatible with the lower device
        # identifiers
        string(TOLOWER "${device}" _st_startup_device)
        list(APPEND _st_define_device "${device}")
    endif()
endforeach()

# the compiled library needs a series to pick the startup/system sources;
# the plain header-only install may legitimately ship without one
if((WITH_SYSTEM OR WITH_STARTUP) AND NOT _st_startup_device)
    message(FATAL_ERROR "system / startup need at least one STM32F1 series feature selected (e.g. stm32f103xb)")
endif()

# the whole F1 family is Cortex-M3 without an FPU; the triplet's toolchain
# injects the same core flags, so these are the family-typical defaults
set(_st_cmsis_cpu_flags
    -mcpu=cortex-m3
    -mfpu=auto
    -mfloat-abi=soft
    -mthumb
    -mthumb-interwork
)

set(_st_cmsis_lib_srcs "")
if(WITH_SYSTEM)
    list(APPEND _st_cmsis_lib_srcs Source/Templates/system_stm32f1xx.c)
endif()
if(WITH_STARTUP)
    list(APPEND _st_cmsis_lib_srcs "Source/Templates/gcc/startup_${_st_startup_device}.s")
endif()

if(WITH_SYSTEM OR WITH_STARTUP)
    add_library(cmsis-st-f1 STATIC ${_st_cmsis_lib_srcs})
    target_include_directories(
        cmsis-st-f1
        PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_compile_definitions(cmsis-st-f1 PUBLIC ${_st_define_device})
    target_link_libraries(cmsis-st-f1 PUBLIC unofficial::cmsis-6::core)
    target_compile_options(cmsis-st-f1 PRIVATE ${_st_cmsis_cpu_flags})
else()
    add_library(cmsis-st-f1 INTERFACE)
    target_include_directories(
        cmsis-st-f1
        INTERFACE
            $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Include>
            $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    target_link_libraries(cmsis-st-f1 INTERFACE unofficial::cmsis-6::core)
    target_compile_definitions(cmsis-st-f1 INTERFACE ${_st_define_device})
endif()

set_target_properties(cmsis-st-f1 PROPERTIES EXPORT_NAME "cmsis::f1")

install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Include/" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

# the template sources are always shipped for the consumer to add to their
# build (STM32CubeMX projects generate their own); the startup / system
# features add a ready-made static library on top
install(
    FILES "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/system_stm32f1xx.c"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src"
)

# the gcc/linker subdirectory carries ST's reference linker scripts
install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/Source/Templates/gcc/"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/src/gcc"
    FILES_MATCHING
    PATTERN "*.s"
    PATTERN "*.ld"
)

set(_st_f1_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS cmsis-st-f1
    EXPORT cmsis-st-f1-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT cmsis-st-f1-targets
    FILE cmsis-st-f1-targets.cmake
    NAMESPACE unofficial::st::
    DESTINATION "${_st_f1_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_st_f1_cmakedir}"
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
    DESTINATION "${_st_f1_cmakedir}"
)
