# littlefs has no upstream library build system; this file builds lfs.c and
# lfs_util.c into a static library and exports it as
# unofficial::littlefs::lfs using the standard CMake package config
# machinery: install(EXPORT) generates the targets file with one import
# location per configuration, which vcpkg's Release and Debug build passes
# populate separately and vcpkg_cmake_config_fixup merges into a single
# multi-config package under share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(littlefs VERSION 2.11.3 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(littlefs STATIC lfs.c lfs_util.c)
target_include_directories(
    littlefs
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

# the portfile copies a triplet-provided replacement header to lfs_config.h
# (LITTLEFS_CONF_DIR), taking over lfs_util.h through the LFS_CONFIG macro;
# the define stays PUBLIC and the replacement header installs next to the
# stock headers, so consumer code compiles against the same settings the
# archive was built with (closed loop via the triplet)
if(LITTLEFS_CONF_DIR)
    target_compile_definitions(littlefs PUBLIC LFS_CONFIG=lfs_config.h)
    target_include_directories(
        littlefs
        PUBLIC $<BUILD_INTERFACE:${LITTLEFS_CONF_DIR}> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    install(FILES "${LITTLEFS_CONF_DIR}/lfs_config.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

set_target_properties(littlefs PROPERTIES EXPORT_NAME "lfs")

install(
    FILES "${CMAKE_CURRENT_SOURCE_DIR}/lfs.h" "${CMAKE_CURRENT_SOURCE_DIR}/lfs_util.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)

set(_littlefs_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS littlefs
    EXPORT littlefs-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT littlefs-targets
    FILE littlefs-targets.cmake
    NAMESPACE unofficial::littlefs::
    DESTINATION "${_littlefs_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_littlefs_cmakedir}"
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
    DESTINATION "${_littlefs_cmakedir}"
)
