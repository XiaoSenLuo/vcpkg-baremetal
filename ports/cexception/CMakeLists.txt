# CException has no upstream install rules; this file builds the single
# translation unit and exports it as unofficial::cexception::cexception using
# the standard CMake package config machinery: install(EXPORT) generates the
# targets file with one import location per configuration, which vcpkg's
# Release and Debug build passes populate separately and
# vcpkg_cmake_config_fixup merges into a single multi-config package under
# share/<port>/.

cmake_minimum_required(VERSION 3.20)
project(cexception VERSION 1.3.4 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

add_library(cexception STATIC lib/CException.c)
target_include_directories(
    cexception
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/lib> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

# the portfile copies a triplet-provided CExceptionConfig.h into port_config/
# (CEXCEPTION_CONF_DIR); the define stays PUBLIC and the config header
# installs next to CException.h, so consumer code compiles against the same
# settings the archive was built with (closed loop via the triplet)
if(CEXCEPTION_CONF_DIR)
    target_compile_definitions(cexception PUBLIC CEXCEPTION_USE_CONFIG_FILE)
    target_include_directories(
        cexception
        PUBLIC $<BUILD_INTERFACE:${CEXCEPTION_CONF_DIR}> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    install(FILES "${CEXCEPTION_CONF_DIR}/CExceptionConfig.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

set_target_properties(cexception PROPERTIES EXPORT_NAME "cexception")

install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/lib/CException.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

set(_cexception_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS cexception
    EXPORT cexception-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT cexception-targets
    FILE cexception-targets.cmake
    NAMESPACE unofficial::
    DESTINATION "${_cexception_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_cexception_cmakedir}"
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
    DESTINATION "${_cexception_cmakedir}"
)
