# ST's fork rides upstream 3.6's build system unchanged (same options and
# export block); the ST deltas are KWE opaque-driver support, HUK/SE storage
# hooks and a mbedtls_ccm_finish() signature change versus upstream 3.6.6 —
# no peripheral *_alt.c sources ship in-tree, hardware acceleration comes
# from user-supplied alt sources plus MBEDTLS_CUSTOM_CONF_FILE knobs.
# GEN_FILES is forced OFF: every file the build would generate is committed
# in the tag tree, so no perl/python generation runs. The configuration hook mirrors
# THREADX_CUSTOM_CONF_FILE: the triplet's MBEDTLS_CUSTOM_CONF_FILE is copied
# into the include tree as mbedtls/mbedtls_user_conf.h and rides the
# exported targets through upstream's MBEDTLS_USER_CONFIG_FILE pass-through
# (build_info.h includes it after the defaults — override knobs with #undef
# followed by #define), so consumer compiles see the same configuration as
# the archive.

if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_check_linkage(ONLY_STATIC_LIBRARY) # upstream cannot produce a DLL (Mbed-TLS/mbedtls#470)
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO STMicroelectronics/stm32-mw-mbedtls
    REF 7ee7e20ec1460857446d2fa5628c1fd5ce6cd411 # v3.6.6_20260511
    SHA512
        22562b72f0e3d91e5ca8907d0e15ccea79320729737ec6df9ea42dee85cd40c59fb111eacb9ec1b209f2934d40d42c2969c08a9f49c0033788c685955af718bf
    HEAD_REF main
)

# The framework submodule is only used by tests and generated-file steps;
# an empty placeholder satisfies the mandatory add_subdirectory(framework).
file(WRITE "${SOURCE_PATH}/framework/CMakeLists.txt" "# empty placeholder")

set(_mbedtls_options
    -DENABLE_TESTING=OFF
    -DENABLE_PROGRAMS=OFF
    -DGEN_FILES=OFF
    -DLINK_WITH_PTHREAD=OFF
    # -Wshadow -Werror trips on the ST fork's own patches (gcm.c, pk.c)
    -DMBEDTLS_FATAL_WARNINGS=OFF
)
if(DEFINED MBEDTLS_CUSTOM_CONF_FILE AND EXISTS "${MBEDTLS_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${MBEDTLS_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/include/mbedtls/mbedtls_user_conf.h")
elseif(VCPKG_CMAKE_SYSTEM_NAME STREQUAL "Generic")
    # Bare-metal defaults: no OS entropy or clock source (entropy_poll.c
    # and platform_util.c #error otherwise; the application supplies an
    # entropy source and an mbedtls_ms_time ALT) and no hard-timer or
    # filesystem modules (timing.c and x509_crt.c use Unix-only APIs);
    # with a custom conf all of this becomes the user's responsibility.
    file(
        WRITE "${SOURCE_PATH}/include/mbedtls/mbedtls_user_conf.h"
        "#define MBEDTLS_NO_PLATFORM_ENTROPY\n#define MBEDTLS_PLATFORM_MS_TIME_ALT\n#undef MBEDTLS_TIMING_C\n#undef MBEDTLS_FS_IO\n#undef MBEDTLS_NET_C\n#undef MBEDTLS_PSA_CRYPTO_STORAGE_C\n#undef MBEDTLS_PSA_ITS_FILE_C\n"
    )
endif()
if(EXISTS "${SOURCE_PATH}/include/mbedtls/mbedtls_user_conf.h")
    # STRING-typed so upstream's set(... CACHE FILEPATH) adoption does not
    # absolutize the relative name against the build directory; the name
    # resolves via the include path at build time and after install.
    list(APPEND _mbedtls_options "-DMBEDTLS_USER_CONFIG_FILE:STRING=mbedtls/mbedtls_user_conf.h")
endif()

string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" _mbedtls_static)
string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "dynamic" _mbedtls_shared)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${_mbedtls_options}
        "-DUSE_STATIC_MBEDTLS_LIBRARY=${_mbedtls_static}"
        "-DUSE_SHARED_MBEDTLS_LIBRARY=${_mbedtls_shared}"
)

vcpkg_cmake_install()
# Everything lands in one share/st-mw-mbedtls directory: the upstream
# config keeps its MbedTLS* file names (renaming would break the include()
# references inside) and a hyphenated lowercase wrapper — distinct from
# them on case-sensitive and case-insensitive filesystems alike, unlike a
# case-only rename — makes find_package(st-mw-mbedtls) work everywhere.
vcpkg_cmake_config_fixup(PACKAGE_NAME st-mw-mbedtls CONFIG_PATH lib/cmake/MbedTLS)
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/st-mw-mbedtls-config.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
