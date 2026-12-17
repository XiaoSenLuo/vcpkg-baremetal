# LevelX ships a CMakeLists.txt but has no install rules and no exported
# package; the patch rewires the links to the overlay's exported targets and
# adds install rules. LevelX is pure common code — no ports/ directory, so
# THREADX_ARCH is only checked by upstream, not used for selection. The
# feature set follows the lx_user_sample.h switches (value knobs like
# LX_NOR_EXTENDED_CACHE_SIZE are not features; override the whole generated
# lx_user.h through LEVELX_CUSTOM_USER_FILE).

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/levelx
    REF d00483d4d457550704fe136595ea133715c93f9f # v6.5.2.202603_rel
    SHA512
        8f3545a5e05f026c96545bc6b8717a23aa7ba9bb3e01d19b1b79debbab5b572c7016f2b7ff1a4b1fb393dee5145c98505f47373162d5ebd938927f1dc61f3d61
    HEAD_REF master
    PATCHES patches/0001-export-and-install.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        direct-read LX_DIRECT_READ
        free-sector-data-verify LX_FREE_SECTOR_DATA_VERIFY
        nor-mapping-bitmap LX_NOR_ENABLE_MAPPING_BITMAP
        nor-obsolete-count-cache LX_NOR_ENABLE_OBSOLETE_COUNT_CACHE
        standalone LX_STANDALONE_ENABLE
    INVERTED_FEATURES nor-extended-cache LX_NOR_DISABLE_EXTENDED_CACHE
)

set(_lx_option "")
if(LX_STANDALONE_ENABLE)
    list(APPEND _lx_option "-DLX_STANDALONE_ENABLE=ON")
else()
    set(LX_THREAD_SAFE_ENABLE ON)
endif()

# generate lx_user.h from the feature variables; upstream copies LX_USER_FILE
# verbatim into its include path, so hand it the configured file
if(DEFINED LEVELX_CUSTOM_CONF_FILE AND EXISTS "${LEVELX_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${LEVELX_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/common/inc/lx_custom.h")
    set(LX_INCLUDE_CUSTOM_CONF_FILE "#include \"lx_custom.h\"")
endif()
configure_file("${CMAKE_CURRENT_LIST_DIR}/lx_user.h.in" "${SOURCE_PATH}/lx_user.h")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DTHREADX_ARCH=generic"
        "-DTHREADX_TOOLCHAIN=generic"
        "-DLX_USER_FILE=${SOURCE_PATH}/lx_user.h"
        ${_lx_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/levelxConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/levelxConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/lx_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
