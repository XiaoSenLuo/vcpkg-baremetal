# Port-owned build for lwdtc: upstream ships no install rules (library.cmake
# only add_library()s the target), so this file builds and exports the
# library. The portfile has already placed lwdtc_opts.h next to lwdtc_opt.h
# (renamed template or the triplet's LWDTC_OPTS_FILE).

cmake_minimum_required(VERSION 3.20)
project(lwdtc VERSION 1.0.0 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(lwdtc STATIC "${CMAKE_CURRENT_SOURCE_DIR}/lwdtc/src/lwdtc/lwdtc.c")
target_include_directories(
    lwdtc
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/lwdtc/src/include>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

set_target_properties(lwdtc PROPERTIES EXPORT_NAME "lwdtc")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/lwdtc/src/include/lwdtc/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwdtc"
    PATTERN "*_template.h" EXCLUDE
)

set(_lwdtc_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS lwdtc
    EXPORT lwdtc-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(EXPORT lwdtc-targets FILE lwdtc-targets.cmake NAMESPACE unofficial:: DESTINATION "${_lwdtc_cmakedir}")

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_lwdtc_cmakedir}"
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
    DESTINATION "${_lwdtc_cmakedir}"
)
