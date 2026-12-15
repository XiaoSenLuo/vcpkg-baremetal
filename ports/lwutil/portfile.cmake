# lwutil ships as a drop-in set of sources with no install rules (the
# upstream library.cmake only add_library()s the target); this port builds
# and exports them with its own CMakeLists.txt. Pinned to the repository
# HEAD (commit dcd5ee1, 2026-11-30) — the latest tag v1.6.1 predates the
# per-source-file feature split.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MaJerle/lwutil
    REF dcd5ee189192ecb7382b46d6e4f43f9e6dc3b3f3 # 2026-11-30
    SHA512
        734e730e9f95ec63dab81bc86fe14f2da8728a1e19bb06d4730d39f82c6c279bb92116d6aa8337a69c39133417e1aca6cdc38db50f3451e09dc178c6cc518cc1
    HEAD_REF develop
)

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/lwutilConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME lwutil CONFIG_PATH lib/cmake/lwutil)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
