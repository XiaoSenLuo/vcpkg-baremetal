# Port-owned build for lwrb: upstream ships no install rules (library.cmake
# only add_library()s the target), so this file builds and exports the
# library. The default-features opt-out maps to upstream's
# LWRB_DISABLE_ATOMIC and rides PUBLIC on the target so the library archive
# and consumer translation units see the same pointer-access semantics.

cmake_minimum_required(VERSION 3.20)
project(lwrb VERSION 3.4.0 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(
    LWRB_ENABLE_ATOMIC
    "Use C11 atomic read/write pointer access with acquire/release ordering (upstream default)."
    ON
)
option(
    LWRB_ENABLE_EX
    "Compile lwrb_ex.c into the library: lwrb_overwrite and lwrb_move (upstream LWRB_DEV development mode sources)."
    OFF
)

add_library(lwrb STATIC "${CMAKE_CURRENT_SOURCE_DIR}/lwrb/src/lwrb/lwrb.c")
target_include_directories(
    lwrb
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/lwrb/src/include>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
if(NOT LWRB_ENABLE_ATOMIC)
    target_compile_definitions(lwrb PUBLIC LWRB_DISABLE_ATOMIC)
endif()
if(LWRB_ENABLE_EX)
    target_sources(lwrb PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/lwrb/src/lwrb/lwrb_ex.c")
    # only lwrb_ex.c checks LWRB_DEV; a target-level define is inert for lwrb.c
    target_compile_definitions(lwrb PRIVATE LWRB_DEV)
    target_compile_definitions(lwrb PUBLIC LWRB_EXTENDED)
endif()

set_target_properties(lwrb PROPERTIES EXPORT_NAME "lwrb")

install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/lwrb/src/include/lwrb/lwrb.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwrb")

set(_lwrb_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS lwrb
    EXPORT lwrb-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(EXPORT lwrb-targets FILE lwrb-targets.cmake NAMESPACE unofficial:: DESTINATION "${_lwrb_cmakedir}")

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_lwrb_cmakedir}"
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
    DESTINATION "${_lwrb_cmakedir}"
)
