cmake_minimum_required(VERSION 3.20)
project(segger-rtt VERSION 8.58.0 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(RTT_SYSCALL "Low-level functions for using printf() via RTT in GCC" OFF)

add_library(
    ${PROJECT_NAME}
    STATIC
    "${CMAKE_CURRENT_SOURCE_DIR}/RTT/SEGGER_RTT.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/RTT/SEGGER_RTT_printf.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/RTT/SEGGER_RTT_ASM_ARMv7M.S"
)

target_compile_options(${PROJECT_NAME} PRIVATE $<$<COMPILE_LANGUAGE:ASM>:-x$<SEMICOLON>assembler-with-cpp>)

target_include_directories(
    ${PROJECT_NAME}
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/RTT>
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/Config>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

if(RTT_SYSCALL)
    if(CMAKE_C_COMPILER_ID MATCHES "GNU")
        target_sources(${PROJECT_NAME} PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/Syscalls/SEGGER_RTT_Syscalls_GCC.c")
    endif()
endif()

set_target_properties(${PROJECT_NAME} PROPERTIES EXPORT_NAME "rtt" OUTPUT_NAME "rtt")

install(
    FILES
        "${CMAKE_CURRENT_SOURCE_DIR}/Config/SEGGER_RTT_Conf.h"
        "${CMAKE_CURRENT_SOURCE_DIR}/RTT/SEGGER_RTT.h"
        "${CMAKE_CURRENT_SOURCE_DIR}/RTT/SEGGER_RTT_ConfDefaults.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)

set(_share_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS ${PROJECT_NAME}
    EXPORT ${PROJECT_NAME}-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(
    EXPORT ${PROJECT_NAME}-targets
    FILE ${PROJECT_NAME}-targets.cmake
    NAMESPACE unofficial::segger::
    DESTINATION "${_share_cmakedir}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_share_cmakedir}"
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
    DESTINATION "${_share_cmakedir}"
)
