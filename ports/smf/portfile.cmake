# smf lives in the zephyr monorepo with no standalone release tarball; the
# port downloads the two source files pinned to the v4.4.2 tag. The direct
# per-file resource is raw.githubusercontent.com (the github.com blob URL
# serves an HTML page, not the file). The patch drops the zephyr kernel /
# logging dependencies and inlines the util macros SMF_CREATE_STATE needs.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_download_distfile(
    SMF_H
    URLS
        "https://raw.githubusercontent.com/zephyrproject-rtos/zephyr/dccb09599635bdff17633fa7e9dab014b91dce90/include/zephyr/smf.h"
    FILENAME "zephyr-smf-4.4.2.h"
    SHA512
        ca2696939e98d3d1180b58d591eb4d3d4068c5d0e7dc4d2f6964abd6e0174e697409df23e4b928573927a81f5c026a6fdafae8d2580684eb05827c4200029ed2
)
vcpkg_download_distfile(
    SMF_C
    URLS
        "https://raw.githubusercontent.com/zephyrproject-rtos/zephyr/dccb09599635bdff17633fa7e9dab014b91dce90/lib/smf/smf.c"
    FILENAME "zephyr-smf-4.4.2.c"
    SHA512
        8adb326780c7213807c6cffbba37755048b1768551a5403f7a9eaeaf6d713e0d5044757a30820312bda178e28fceaaab54f044045cb9c095b1be5f55509807d7
)
vcpkg_download_distfile(
    SMF_LICENSE
    URLS "https://raw.githubusercontent.com/zephyrproject-rtos/zephyr/dccb09599635bdff17633fa7e9dab014b91dce90/LICENSE"
    FILENAME "zephyr-smf-4.4.2-LICENSE"
    SHA512
        3069af3e0a19d4c47ebcfe37327b059d1862b60a780a34b9bcd2c42b304efbe6d3ed321cbd1ffbdeabc83537f0cb8b4adeeeaaa262bb745770a5ca671519c52d
)

set(SMF_SRC "${CURRENT_BUILDTREES_DIR}/src/${PORT}.clean")
file(REMOVE_RECURSE "${SMF_SRC}")
file(MAKE_DIRECTORY "${SMF_SRC}/include/smf" "${SMF_SRC}/cmake")
file(COPY_FILE ${SMF_H} "${SMF_SRC}/include/smf/smf.h")
file(COPY_FILE ${SMF_C} "${SMF_SRC}/smf.c")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SMF_SRC}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/smfConfig.cmake.in" DESTINATION "${SMF_SRC}/cmake")

# loose distfile staging has no PATCHES hook of its own — apply the port's
# patch (drop zephyr dependencies) here
vcpkg_apply_patches(
    SOURCE_PATH "${SMF_SRC}"
    PATCHES "${CMAKE_CURRENT_LIST_DIR}/patches/0001-drop-zephyr-dependencies.patch"
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES ancestor SMF_ANCESTOR_SUPPORT init-transition SMF_INITIAL_TRANSITION instrumentation SMF_INSTRUMENTATION
)

vcpkg_cmake_configure(SOURCE_PATH "${SMF_SRC}" OPTIONS ${FEATURE_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME smf CONFIG_PATH lib/cmake/smf)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST ${SMF_LICENSE})
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
