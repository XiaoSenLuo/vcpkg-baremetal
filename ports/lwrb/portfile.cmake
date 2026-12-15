# lwrb ships as a drop-in pair of sources with no install rules (the upstream
# library.cmake only add_library()s the targets); this port builds and exports
# them with its own CMakeLists.txt. lwrb_ex.c ("extended functions") is gated
# on LWRB_DEV upstream — its own library.cmake defines LWRB_EXTENDED and
# compiles it to an EMPTY archive; the ex feature compiles it for real.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MaJerle/lwrb
    REF b8534fd15925a0947e1819dc39ac2e8796e02a7b # v3.4.0 (lightweight tag)
    SHA512
        62d1a3b4b72f6e8693a3695869fbde32f7b8278bd650dbbb95b3e09cfa85bb1d6c8d4c492994f06685b3dc33251152f8d231b5bac93a4279a39b9c39707c09fd
    HEAD_REF master
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES atomic LWRB_ENABLE_ATOMIC ex LWRB_ENABLE_EX)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/lwrbConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${FEATURE_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME lwrb CONFIG_PATH lib/cmake/lwrb)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
