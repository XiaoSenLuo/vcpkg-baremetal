# lwip's own CMake files are an example-app driver plus source-list includes
# that write into the shared source tree; this port ignores them entirely —
# its CMakeLists.txt (source sets extracted from src/Filelists.cmake, the
# committed init.h already carries the right version) is copied over the root
# one and every functional block is feature-gated. lwipopts.h and the arch/
# headers land directly in src/include/ (LWIP_CONF_DIR): a custom file via
# the LWIP_CUSTOM_CONF_FILE triplet variable wins, otherwise the port's
# NO_SYS=1 default — or the NO_SYS=0 freertos variant when the freertos
# feature is on; lwipopts.h installs with the package so consumer code
# matches the archive. The freertos feature compiles
# contrib/ports/freertos/sys_arch.c into the library: the kernel target's
# include path carries the FreeRTOSConfig.h the kernel was built with, so no
# port-side config is needed.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO lwip-tcpip/lwip
    REF 77dcd25a72509eb83f72b033d219b1d40cd8eb95 # STABLE-2_2_1_RELEASE
    SHA512
        f02034538135fb0f6058b4efa943e8b1112a5b2cf9d6661fc586143f98d98e28c26969db1ac8d888a926d39f84af25047365993ce60ddc4e59275527238ec2dd
    HEAD_REF master
    PATCHES patches/0001-rename-portTICK_RATE_MS-to-portTICK_PERIOD_MS.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        api LWIP_WITH_API
        freertos LWIP_WITH_FREERTOS
        ipv6 LWIP_WITH_IPV6
        lowpan LWIP_WITH_LOWPAN
        ppp LWIP_WITH_PPP
        snmpv3 LWIP_WITH_SNMPV3
        http LWIP_WITH_HTTP
        iperf LWIP_WITH_IPERF
        smtp LWIP_WITH_SMTP
        sntp LWIP_WITH_SNTP
        mdns LWIP_WITH_MDNS
        netbios LWIP_WITH_NETBIOS
        tftp LWIP_WITH_TFTP
        mqtt LWIP_WITH_MQTT
        altcp-tls LWIP_WITH_ALTCP_TLS
)

if(DEFINED LWIP_CUSTOM_CONF_FILE AND EXISTS "${LWIP_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${LWIP_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/src/include/lwipopts.h")
else()
    configure_file("${CMAKE_CURRENT_LIST_DIR}/lwipopts.h.in" "${SOURCE_PATH}/src/include/lwipopts.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/arch" DESTINATION "${SOURCE_PATH}/src/include")

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/lwipConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS ${FEATURE_OPTIONS} "-DLWIP_CONF_DIR=${SOURCE_PATH}/src/include"
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME lwip CONFIG_PATH lib/cmake/lwip)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
