vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO XiaoSenLuo/zep
    REF fa26e3ca39229026183c5d32e2b1814413a0f90b
    SHA512
        28264f7f6f2984b8ba014b80472bda1f5c8b0557999460ac0e5f38bfd6eb880869998b12efa5e378f46202a7d1f0e808d0a3f12df0213e71981783b5b8ae5e38
    HEAD_REF master
)

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME zep CONFIG_PATH lib/cmake/zep)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
