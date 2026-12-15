# lwdtc ships as a drop-in pair of sources with no install rules (the upstream
# library.cmake only add_library()s the target); this port builds and exports
# them with its own CMakeLists.txt. The options header follows the st-hal
# pattern: lwdtc_opt.h includes "lwdtc_opts.h", the port renames the bundled
# empty template (all defaults from lwdtc_opt.h) unless the triplet variable
# LWDTC_OPTS_FILE points at the application's own options file. Pinned to the
# repository HEAD (commit 60adba5, 2026-11-30) — the latest tag predates the
# current sources.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MaJerle/lwdtc
    REF 60adba558bf146e268541af6f53c7672e4f28c3c # 2026-11-30
    SHA512
        6e0356943ae29094bc9ff6b81883d04ea5319b4742d1658c0d590b7a0fe350a38d74fedd0d5b74422d731707fc8933b515eb5beb9402c752344c1e1460100137
    HEAD_REF develop
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/lwdtcConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

# user can use a custom options file to build, LWDTC_OPTS_FILE defined in the triplet
if(DEFINED LWDTC_CUSTOM_CONF_FILE AND EXISTS "${LWDTC_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${LWDTC_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/lwdtc/src/include/lwdtc/lwdtc_opts.h")
else()
    file(
        RENAME "${SOURCE_PATH}/lwdtc/src/include/lwdtc/lwdtc_opts_template.h"
        "${SOURCE_PATH}/lwdtc/src/include/lwdtc/lwdtc_opts.h"
    )
endif()

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME lwdtc CONFIG_PATH lib/cmake/lwdtc)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
