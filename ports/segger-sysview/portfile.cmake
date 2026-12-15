vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO SEGGERMicro/SystemView
    REF 92ca7a810c5765ba64911919acd511c61b6b083f # v4.12.0
    SHA512
        3a12152fb2051246a0c1ca7e7a3dfab265ea13c4e1addde360e6c9f3449581097d517d5074f8db207aa276afb14a5094ca0be4e95524db2362323d880cc51a45
    HEAD_REF main
    PATCHES patches/0001-rename-global-header-file.patch
)

if(DEFINED SEGGER_SYSVIEW_CUSTOM_CONF_FILE AND EXISTS "${SEGGER_SYSVIEW_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${SEGGER_SYSVIEW_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/Config/SEGGER_SYSVIEW_Conf.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/segger-sysviewConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${FEATURE_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME segger-sysview CONFIG_PATH lib/cmake/segger-sysview)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
