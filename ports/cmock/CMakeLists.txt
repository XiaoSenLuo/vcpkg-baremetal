# CMock's C runtime has no consumer-facing build of its own (upstream only
# builds it as part of its test harness); this file compiles src/cmock.c
# into a static library exported as unofficial::cmock::cmock. The generated
# mocks link it together with unity::framework.

cmake_minimum_required(VERSION 3.20)
project(cmock VERSION 2.7.0 LANGUAGES C)

include(GNUInstallDirs)

find_package(unity CONFIG REQUIRED)

add_library(cmock STATIC src/cmock.c)
add_library(unofficial::cmock::cmock ALIAS cmock)

target_include_directories(
    cmock
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)
# cmock_internals.h includes unity.h and the generated mocks include both
# cmock.h and unity.h, so Unity propagates publicly
target_link_libraries(cmock PUBLIC unity::framework)

set_target_properties(
    cmock
    PROPERTIES C_STANDARD 11 C_STANDARD_REQUIRED ON C_EXTENSIONS OFF EXPORT_NAME cmock
)

install(TARGETS cmock EXPORT cmockTargets ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")
install(FILES src/cmock.h src/cmock_internals.h DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
install(EXPORT cmockTargets NAMESPACE unofficial::cmock:: DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/cmock")
