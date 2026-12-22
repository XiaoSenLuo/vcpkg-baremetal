set(VCPKG_POLICY_SKIP_COPYRIGHT_CHECK enabled)

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO espressif/tlsf
    REF 8b708646d92c05ab866d2b515ee087d87290bdbc # 2026-12-22
    SHA512
        4afd87dea3c1af3b072244f84ca11c69fa7ece16c81402cd95df655209e170ab7f58c18b08a3ad423f97507e443f7fc36ef1c94cbe8be14c2ca103bfb10efe3b
    HEAD_REF idf
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/tlsfConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME tlsf CONFIG_PATH lib/cmake/tlsf)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

# vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
