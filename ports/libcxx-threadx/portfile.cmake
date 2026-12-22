vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

# cross builds produce target-architecture objects on the build host
if(VCPKG_CROSSCOMPILING)
    set(VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK enabled)
endif()

vcpkg_cmake_get_vars(cmake_vars_file)
include("${cmake_vars_file}")

if("${VCPKG_DETECTED_CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    if(
        "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_LESS "14.0.0"
        OR "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_GREATER_EQUAL "15.0.0"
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
    REF 19.1.7
    SHA512
        a4f236289344370bddcfaae0c43b4c680b72c8b6e3e48748b60d30e826bb6dcee183eebb1d99f55ebf4f88060b5fb905669fa9067c84f07c8434f09f976b5ca2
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
