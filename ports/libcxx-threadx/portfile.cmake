vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

# cross builds produce target-architecture objects on the build host
if(VCPKG_CROSSCOMPILING)
    set(VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK enabled)
endif()

vcpkg_cmake_get_vars(cmake_vars_file)
include("${cmake_vars_file}")

if("${VCPKG_DETECTED_CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    if(
        "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_LESS "15.0.0"
        OR "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_GREATER_EQUAL "16.0.0"
    )
        message(
            FATAL_ERROR
            "Detected gcc ${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}, llvm ${VERSION} only support gcc 14, (see llvm ci workflow)"
        )
    endif()
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO XiaoSenLuo/libcxx-threadx
    REF 21.1.8
    SHA512
        b812f20078878caa95426dd914f2db4fc2c4cb7d4677a1453cc7d024cb5e2025258bbd71693ce5f7dd6953cf437be7dd1067db6fd182a14c0064ad7ba094b5fe
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES header-only LIBCXX_THREADX_INSTALL_HEADER_ONLY)

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS ${FEATURE_OPTIONS} -DLIBCXX_THREADX_ARM_TP_FLAGS=ON -DLIBCXX_THREADX_EXTRA_DOWNLOAD_DIR=${DOWNLOADS}
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME libcxx-threadx CONFIG_PATH lib/cmake/libcxx-threadx)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

if(LIBCXX_THREADX_INSTALL_HEADER_ONLY)
    file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug" "${CURRENT_PACKAGES_DIR}/lib")
endif()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
