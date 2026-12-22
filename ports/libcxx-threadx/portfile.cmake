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
    REF 23.1.8
    SHA512
        d83f4a4c33a50764df14054d349096565593fa7e6ed54839b104818b252e79fb858c32bf865e4f70f4fc3ef0b985c105be427674872f3b4d57d1fa1843b9201d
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
