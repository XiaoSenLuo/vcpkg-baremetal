# littlefs ships plain sources with no library build system (its Makefile
# only drives the python tests); this port builds lfs.c/lfs_util.c into a
# static library with its own CMakeLists.txt and uses the standard CMake
# package config machinery. Headers install to include/littlefs (lfs.h and
# lfs_util.h are too generic for the include root). lfs_util.h is overridable
# wholesale through the LFS_CONFIG macro: the prebuilt library uses the
# bundled defaults, and the LITTLEFS_CUSTOM_CONF_FILE triplet variable
# rebuilds it against a replacement header — the define and the config
# include path ride on the target so consumers compile against the same
# settings.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO littlefs-project/littlefs
    REF 6cb4e86540eca0d9ba62500a298385c9d863c8be # v2.11.3
    SHA512
        8ff199ab2f4b8c8535734786580cedd1e510ed6faf73ea73608e8a55e7f8da8a74deb79a6b4029b23cac870dfda299f0c321c525a5f48ba51c44e1e4efee0941
    HEAD_REF master
)

set(LITTLEFS_OPTIONS "")
if(DEFINED LITTLEFS_CUSTOM_CONF_FILE AND EXISTS "${LITTLEFS_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${LITTLEFS_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/lfs_config.h")
    list(APPEND LITTLEFS_OPTIONS "-DLITTLEFS_CONF_DIR=${SOURCE_PATH}")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/littlefsConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${LITTLEFS_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME littlefs CONFIG_PATH lib/cmake/littlefs)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
