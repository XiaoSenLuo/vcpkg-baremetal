vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO SEGGERMicro/RTT
    REF 4d8feab3150f86f37a9d323ddc88d6cdf5673072 # v8.58.0
    SHA512
        cd196fbe0b814c387b46eb2871c57ac166aeca6101bcbd28ad579743ab6c6d13fee8e50b67cb168fab9e38c540a4480403fb5b09ba1d99b71ba38f0c590c5a1c
    HEAD_REF main
)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS FEATURES syscall RTT_SYSCALL)

if(DEFINED SEGGER_RTT_CUSTOM_CONF_FILE AND EXISTS "${SEGGER_RTT_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${SEGGER_RTT_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/Config/SEGGER_RTT_Conf.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/segger-rttConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${FEATURE_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME segger-rtt CONFIG_PATH lib/cmake/segger-rtt)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
