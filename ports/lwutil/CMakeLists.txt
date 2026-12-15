# Port-owned build for lwutil: upstream ships no install rules (library.cmake
# only add_library()s the target), so this file builds and exports the
# library.

cmake_minimum_required(VERSION 3.20)
project(lwutil VERSION 1.6.1 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(
    lwutil
    STATIC
    "${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/lwutil/lwutil.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/lwutil/lwutil_rregslope.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/lwutil/lwutil_tutil.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/lwutil/lwutil_varint.c"
)
target_include_directories(
    lwutil
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/include>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

set_target_properties(lwutil PROPERTIES EXPORT_NAME "lwutil")

install(
    FILES "${CMAKE_CURRENT_SOURCE_DIR}/lwutil/src/include/lwutil/lwutil.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwutil"
)

set(_lwutil_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS lwutil
    EXPORT lwutil-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(EXPORT lwutil-targets FILE lwutil-targets.cmake NAMESPACE unofficial:: DESTINATION "${_lwutil_cmakedir}")

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_lwutil_cmakedir}"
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
    DESTINATION "${_lwutil_cmakedir}"
)
