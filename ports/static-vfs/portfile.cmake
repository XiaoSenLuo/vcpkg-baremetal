vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO XiaoSenLuo/static-vfs
    REF ca82aae929c4f88ed4538888e09fea1ef8864c54
    SHA512
        588b3e214a41daa1446140ba10ff9772cfb20da3e75f3283c053c3f8c4e5ab90c6453d64953c5dc3426e3a19b5c6dfab07fff48b3fdf271413747b6cd5269021
    HEAD_REF master
    PATCHES patches/0001-fix-dependencies.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        directory VFS_SUPPORT_DIR
        freertos VFS_OS_FREERTOS
        io VFS_SUPPORT_IO
        select VFS_SUPPORT_SELECT
        syscall-alias VFS_SYSCALL_ALIAS
        syscall-retarget VFS_SYSCALL_RETARGET
        termios VFS_SUPPORT_TERMIOS
        threadx VFS_OS_THREADX
        picolibc WITH_PICOLIBC
        posix VFS_OS_UNIX
)

set(_static_vfs_options "")

if(WITH_PICOLIBC)
    list(APPEND _static_vfs_options "-DVFS_HAVE_SYS_REENT_H=OFF")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS ${FEATURE_OPTIONS} ${_static_vfs_options}
    MAYBE_UNUSED_VARIABLES WITH_PICOLIBC
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME static-vfs CONFIG_PATH lib/cmake/static-vfs)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
