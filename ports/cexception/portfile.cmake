# CException is a single .c/.h pair with no usable upstream build system (its
# meson.build declares the library but installs nothing); this port builds it
# with its own CMakeLists.txt and exports unofficial::cexception::cexception.
# The exception type and abort behavior are compile-time configuration
# (CException.h reads CExceptionConfig.h when CEXCEPTION_USE_CONFIG_FILE is
# defined): the prebuilt library uses the built-in defaults, and the
# CEXCEPTION_CUSTOM_CONF_FILE triplet variable rebuilds it against the
# application's config — the define and the config include path ride on the
# target so consumers compile against the same settings.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO throwtheswitch/cexception
    REF 372f60a021aafafe8082d4dcc8da7ce41b44a732 # v1.3.4
    SHA512
        92626291a8e23ec0e31d7e4d1378b5d3ea9953976f87d0fd28e462bdb240545670594b5651166c80d5f9654526532cb9d177892da10560a11a6a4f0dc0484866
    HEAD_REF master
)

set(CEXCEPTION_OPTIONS "")
if(DEFINED CEXCEPTION_CUSTOM_CONF_FILE AND EXISTS "${CEXCEPTION_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${CEXCEPTION_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/lib/CExceptionConfig.h")
    list(APPEND CEXCEPTION_OPTIONS "-DCEXCEPTION_CONF_DIR=${SOURCE_PATH}/lib")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/cexceptionConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${CEXCEPTION_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME cexception CONFIG_PATH lib/cmake/cexception)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# the runtime is a single translation unit: ship the sources for
# consumer-side compilation with the application's own configuration
file(
    INSTALL "${SOURCE_PATH}/lib/CException.c" "${SOURCE_PATH}/lib/CException.h"
    DESTINATION "${CURRENT_PACKAGES_DIR}/src"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/license.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
