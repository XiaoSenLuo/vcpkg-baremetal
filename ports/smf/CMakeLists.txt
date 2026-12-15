# Port-owned build for smf: upstream ships inside the zephyr monorepo with no
# build system of its own (the portfile stages smf.c + include/smf/smf.h and
# applies the zephyr-dependency patch). Features map 1:1 to the zephyr
# Kconfig symbols, and the resulting CONFIG_SMF_* defines ride PUBLIC on the
# target so consumer code sees the same SMF_CREATE_STATE argument count.

cmake_minimum_required(VERSION 3.20)
project(smf VERSION 4.4.2 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(
    SMF_ANCESTOR_SUPPORT
    "Enable ancestor state support in the state machine framework, allowing hierarchical state machines."
    OFF
)
option(
    SMF_INITIAL_TRANSITION
    "Enable initial transition support, allowing each state to define an initial transition to a sub-state upon entry."
    OFF
)
option(
    SMF_INSTRUMENTATION
    "If y, then the state machine framework includes instrumentation hooks for observing state transitions"
    OFF
)

add_library(smf STATIC "${CMAKE_CURRENT_SOURCE_DIR}/smf.c")
target_include_directories(
    smf
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

if(SMF_INITIAL_TRANSITION)
    target_compile_definitions(smf PUBLIC CONFIG_SMF_INITIAL_TRANSITION)
    set(SMF_ANCESTOR_SUPPORT ON CACHE BOOL "" FORCE)
endif()

if(SMF_ANCESTOR_SUPPORT)
    target_compile_definitions(smf PUBLIC CONFIG_SMF_ANCESTOR_SUPPORT)
endif()

if(SMF_INSTRUMENTATION)
    target_compile_definitions(smf PUBLIC CONFIG_SMF_INSTRUMENTATION)
endif()

set_target_properties(smf PROPERTIES EXPORT_NAME "smf")

install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/include/smf/smf.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/smf")

set(_smf_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS smf
    EXPORT smf-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(EXPORT smf-targets FILE smf-targets.cmake NAMESPACE unofficial:: DESTINATION "${_smf_cmakedir}")

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_smf_cmakedir}"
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
    DESTINATION "${_smf_cmakedir}"
)
