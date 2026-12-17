# Port-owned build for optimized-routines: upstream ships string/ and fp/ as
# loose sources under a test-oriented Makefile, so this file builds and
# exports them. The portfile passes the core-derived target set; every file
# assembles into one archive of namespaced symbols (__memcpy_arm, arm_fp_*).

cmake_minimum_required(VERSION 3.20)
project(optimized-routines VERSION 26.7.0 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

set(OPTIMIZED_ROUTINES_TARGET_SET "" CACHE STRING "Target set: ap (a/r-profile), v6m or t2m (thumb-2 M-profile)")

file(GLOB _or_string_all_c "${CMAKE_CURRENT_SOURCE_DIR}/string/arm/*.c")
file(GLOB _or_string_all_S "${CMAKE_CURRENT_SOURCE_DIR}/string/arm/*.S")
set(_or_string_all ${_or_string_all_c} ${_or_string_all_S})
list(FILTER _or_string_all EXCLUDE REGEX "check-arch")

set(_or_fp_dir "")
set(_or_string_sources "")
set(_or_at32 FALSE)
if(OPTIMIZED_ROUTINES_TARGET_SET STREQUAL "ap")
    set(_or_fp_dir fp/at32)
    set(_or_string_sources ${_or_string_all})
    set(_or_at32 TRUE)
elseif(OPTIMIZED_ROUTINES_TARGET_SET STREQUAL "v6m")
    set(_or_fp_dir fp/armv6-m)
    list(APPEND _or_string_sources "${CMAKE_CURRENT_SOURCE_DIR}/string/arm/strcmp-armv6m.S")
elseif(OPTIMIZED_ROUTINES_TARGET_SET STREQUAL "t2m")
    set(_or_fp_dir fp/at32)
    # no string sources: every string/arm file except strcmp-armv6m.S uses
    # a/r-profile-only instructions (ARM state, or uadd8/sel SIMD which fault
    # on v7-M even though .arch overrides make them assemble)
    set(_or_at32 TRUE)
else()
    message(
        FATAL_ERROR
        "OPTIMIZED_ROUTINES_TARGET_SET must be ap, v6m or t2m (the portfile derives it from the target core)"
    )
endif()

file(GLOB _or_fp_set_c "${CMAKE_CURRENT_SOURCE_DIR}/${_or_fp_dir}/*.c")
file(GLOB _or_fp_set_S "${CMAKE_CURRENT_SOURCE_DIR}/${_or_fp_dir}/*.S")
file(GLOB _or_fp_common "${CMAKE_CURRENT_SOURCE_DIR}/fp/common/*.[ch]")

add_library(optimized-routines STATIC ${_or_string_sources} ${_or_fp_set_c} ${_or_fp_set_S} ${_or_fp_common})
target_include_directories(optimized-routines PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/fp/include")
if(_or_at32)
    # upstream Dir.mk: at32 relies on implicit IT blocks under unified syntax
    target_compile_options(optimized-routines PRIVATE "-Wa,-mimplicit-it=always")
endif()

set_target_properties(optimized-routines PROPERTIES EXPORT_NAME "optimized-routines")

set(_or_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS optimized-routines
    EXPORT optimized-routines-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT optimized-routines-targets
    FILE optimized-routines-targets.cmake
    NAMESPACE unofficial::
    DESTINATION "${_or_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_or_cmakedir}"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
    # the consuming project's CMAKE_SIZEOF_VOID_P need not match the machine
    # that generated the port (bare-metal ARM cross builds)
    ARCH_INDEPENDENT
)

install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    DESTINATION "${_or_cmakedir}"
)
