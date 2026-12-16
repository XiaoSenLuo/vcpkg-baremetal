# NetX Duo ships a complete CMakeLists.txt but has no install rules and
# expects the azrtos:: target aliases of an in-tree ThreadX/FileX build; the
# patch rewires the links to the overlay's exported targets and adds install
# rules. THREADX_ARCH is inferred from ARM_NONE_EABI_CPU (a cache variable
# defined by arm-none-eabi-config.cmake, which the triplet includes) and
# selects the ports/<cortex>/gnu nx_port.h. Every feature is one boolean
# NX_* switch exercised by upstream's test/cmake/netxduo/CMakeLists.txt
# build matrix (value-parameterized knobs and the TX_* ThreadX-side switches
# are not features); feature names are the switch names without the
# ENABLE/DISABLE prefix, and the NX_DISABLE_* reductions are INVERTED
# features naming the capability. Disabling packet-chain also drops the
# nx_secure/MQTT/WebSocket/RTP sources, which hard-depend on packet chaining
# (upstream test/cmake/netxduo/additionals.cmake).

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/netxduo
    REF c690f59f9a5195c465153e90ef56b865337a8a62 # v6.5.2.202603b_rel
    SHA512
        1d2cbffffe0ecc0b4e5d59fc261d05a3564b49b9c79fe62d8805fbe1fe9ac674e4f46c55ea824b80f51988fdb03c6afd053a6b1a18697a7a5531465f271e07a3
    HEAD_REF master
    PATCHES patches/0001-export-and-install.patch
)

# map the toolchain's CPU selection onto the upstream port directory names
# (ports/<arch>/gnu); only architectures with a gnu port are listed
set(_nxd_arch_map
    "cortex-m0=>cortex_m0"
    "cortex-m0plus=>cortex_m0"
    "cortex-m1=>cortex_m0"
    "cortex-m23=>cortex_m23"
    "cortex-m3=>cortex_m3"
    "cortex-m33=>cortex_m33"
    "cortex-m4=>cortex_m4"
    "cortex-m55=>cortex_m55"
    "cortex-m7=>cortex_m7"
    "cortex-m85=>cortex_m85"
    "cortex-r4=>cortex_r4"
    "cortex-r5=>cortex_r5"
    "cortex-a5=>cortex_a5"
    "cortex-a7=>cortex_a7"
    "cortex-a8=>cortex_a8"
    "cortex-a9=>cortex_a9"
    "cortex-a15=>cortex_a15"
)
set(THREADX_ARCH "")

if(NOT DEFINED ARM_NONE_EABI_CPU OR "${ARM_NONE_EABI_CPU}" STREQUAL "")
    message(FATAL_ERROR "netxduo needs the ARM_NONE_EABI_CPU triplet variable to infer THREADX_ARCH")
endif()

foreach(_pair IN LISTS _nxd_arch_map)
    string(REPLACE "=>" ";" _kv "${_pair}")
    list(GET _kv 0 _cpu)
    list(GET _kv 1 _arch)
    if("${ARM_NONE_EABI_CPU}" STREQUAL "${_cpu}")
        set(THREADX_ARCH "${_arch}")
        break()
    endif()
endforeach()
unset(_pair)
unset(_kv)
unset(_cpu)
unset(_arch)

if(THREADX_ARCH STREQUAL "")
    message(
        FATAL_ERROR
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' has no NetX Duo gnu port; valid cores: cortex-m0/m0plus/m1/m23/m3/m33/m4/m55/m7/m85, cortex-r4/r5, cortex-a5/a7/a8/a9/a15"
    )
endif()

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        arp-defend-by-reply NX_ARP_DEFEND_BY_REPLY
        bsd NX_BSD_ENABLE
        bsd-dns NX_BSD_ENABLE_DNS
        bsd-raw NX_BSD_RAW_SUPPORT
        bsd-raw-pppoe NX_BSD_RAW_PPPOE_SUPPORT
        dhcp-client-send-arp-probe NX_DHCP_CLIENT_SEND_ARP_PROBE
        dhcp-client-user-create-packet-pool NX_DHCP_CLIENT_USER_CREATE_PACKET_POOL
        dhcp-restore NX_DHCP_CLIENT_RESTORE_STATE
        dns-cache NX_DNS_CACHE_ENABLE
        dns-client-clear-queue NX_DNS_CLIENT_CLEAR_QUEUE
        dns-client-user-create-packet-pool NX_DNS_CLIENT_USER_CREATE_PACKET_POOL
        dns-extended-rr-types NX_DNS_ENABLE_EXTENDED_RR_TYPES
        dual-packet-pool NX_ENABLE_DUAL_PACKET_POOL
        extended-notify-support NX_ENABLE_EXTENDED_NOTIFY_SUPPORT
        fragment-immediate-assembly NX_FRAGMENT_IMMEDIATE_ASSEMBLY
        file-servers NX_ENABLE_FILE_SERVERS
        http-digest NX_HTTP_DIGEST_ENABLE
        http-multipart NX_HTTP_MULTIPART_ENABLE
        http-proxy NX_ENABLE_HTTP_PROXY
        icmp-address-check NX_ENABLE_ICMP_ADDRESS_CHECK
        interface-capability NX_ENABLE_INTERFACE_CAPABILITY
        ip-id-randomization NX_ENABLE_IP_ID_RANDOMIZATION
        ip-packet-filter NX_ENABLE_IP_PACKET_FILTER
        ip-raw-packet-all-stack NX_ENABLE_IP_RAW_PACKET_ALL_STACK
        ip-raw-packet-filter NX_ENABLE_IP_RAW_PACKET_FILTER
        ip-static-routing NX_ENABLE_IP_STATIC_ROUTING
        ipv6-address-change-notify NX_ENABLE_IPV6_ADDRESS_CHANGE_NOTIFY
        ipv6-multicast NX_ENABLE_IPV6_MULTICAST
        ipv6-path-mtu-discovery NX_ENABLE_IPV6_PATH_MTU_DISCOVERY
        ipv6-stateless-autoconfig-control NX_IPV6_STATELESS_AUTOCONFIG_CONTROL
        low-watermark NX_ENABLE_LOW_WATERMARK
        mdns-ipv6 NX_MDNS_ENABLE_IPV6
        nat NX_NAT_ENABLE
        packet-debug-info NX_ENABLE_PACKET_DEBUG_INFO
        ppp-compression NX_PPP_COMPRESSION_ENABLE
        ppp-pppoe NX_PPP_PPPOE_ENABLE
        pppoe-client-initialize-driver NX_PPPOE_CLIENT_INITIALIZE_DRIVER_ENABLE
        pppoe-server-initialize-driver NX_PPPOE_SERVER_INITIALIZE_DRIVER_ENABLE
        pppoe-server-session-control NX_PPPOE_SERVER_SESSION_CONTROL_ENABLE
        secure NX_SECURE_ENABLE
        source-address-check NX_ENABLE_SOURCE_ADDRESS_CHECK
        tcp-keepalive NX_ENABLE_TCP_KEEPALIVE
        tcp-mss-check NX_ENABLE_TCP_MSS_CHECK
        tcp-queue-depth-update-notify NX_ENABLE_TCP_QUEUE_DEPTH_UPDATE_NOTIFY
        tcp-window-scaling NX_ENABLE_TCP_WINDOW_SCALING
        tcpip-offload NX_ENABLE_TCPIP_OFFLOAD
        telnet-server-user-create-packet-pool NX_TELNET_SERVER_USER_CREATE_PACKET_POOL
        vlan NX_ENABLE_VLAN
    INVERTED_FEATURES
        arp-auto-entry NX_DISABLE_ARP_AUTO_ENTRY
        arp-info NX_DISABLE_ARP_INFO
        assert NX_DISABLE_ASSERT
        error-checking NX_DISABLE_ERROR_CHECKING
        fragmentation NX_DISABLE_FRAGMENTATION
        icmp-info NX_DISABLE_ICMP_INFO
        icmpv4-rx-checksum NX_DISABLE_ICMPV4_RX_CHECKSUM
        icmpv4-tx-checksum NX_DISABLE_ICMPV4_TX_CHECKSUM
        icmpv6-error-message NX_DISABLE_ICMPV6_ERROR_MESSAGE
        icmpv6-redirect-process NX_DISABLE_ICMPV6_REDIRECT_PROCESS
        icmpv6-router-advertisement-process NX_DISABLE_ICMPV6_ROUTER_ADVERTISEMENT_PROCESS
        icmpv6-router-solicitation NX_DISABLE_ICMPV6_ROUTER_SOLICITATION
        icmpv6-rx-checksum NX_DISABLE_ICMPV6_RX_CHECKSUM
        icmpv6-tx-checksum NX_DISABLE_ICMPV6_TX_CHECKSUM
        igmpv2 NX_DISABLE_IGMPV2
        ip-info NX_DISABLE_IP_INFO
        ip-rx-checksum NX_DISABLE_IP_RX_CHECKSUM
        ip-tx-checksum NX_DISABLE_IP_TX_CHECKSUM
        ipv4 NX_DISABLE_IPV4
        ipv6 NX_DISABLE_IPV6
        ipv6-dad NX_DISABLE_IPV6_DAD
        ipv6-purge-unused-cache-entries NX_DISABLE_IPV6_PURGE_UNUSED_CACHE_ENTRIES
        loopback-interface NX_DISABLE_LOOPBACK_INTERFACE
        mdns-client NX_MDNS_DISABLE_CLIENT
        mdns-server NX_MDNS_DISABLE_SERVER
        packet-chain NX_DISABLE_PACKET_CHAIN
        packet-info NX_DISABLE_PACKET_INFO
        rarp-info NX_DISABLE_RARP_INFO
        reset-disconnect NX_DISABLE_RESET_DISCONNECT
        rx-size-checking NX_DISABLE_RX_SIZE_CHECKING
        tcp-info NX_DISABLE_TCP_INFO
        tcp-rx-checksum NX_DISABLE_TCP_RX_CHECKSUM
        tcp-tx-checksum NX_DISABLE_TCP_TX_CHECKSUM
        udp-info NX_DISABLE_UDP_INFO
        udp-rx-checksum NX_DISABLE_UDP_RX_CHECKSUM
        udp-tx-checksum NX_DISABLE_UDP_TX_CHECKSUM
)

# generate nx_user.h from the feature variables; upstream copies NX_USER_FILE
# verbatim into its include path, so hand it the configured file
if(DEFINED NETXDUO_CUSTOM_CONF_FILE AND EXISTS "${NETXDUO_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${NETXDUO_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/common/inc/nx_custom.h")
    set(NX_INCLUDE_CUSTOM_CONF_FILE "#include \"nx_custom.h\"")
endif()
configure_file("${CMAKE_CURRENT_LIST_DIR}/nx_user.h.in" "${SOURCE_PATH}/nx_user.h")

set(_nxd_option "")
if(DEFINED NETXDUO_CUSTOM_PORT AND EXISTS "${NETXDUO_CUSTOM_PORT}")
    file(COPY "${NETXDUO_CUSTOM_PORT}" DESTINATION "${SOURCE_PATH}/custom_port")
    string(APPEND _nxd_option "-DNETXDUO_CUSTOM_PORT=custom_port")
endif()

# the BSD source inclusion is gated on a CMake variable (everything else is
# an nx_user.h macro), so forward just that one choice explicitly; same for
# the packet-chain reduction, which must also drop the nx_secure/MQTT/
# WebSocket/RTP sources (the patch mirrors upstream's additionals.cmake)
if(NX_BSD_ENABLE)
    list(APPEND _nxd_option "-DNXD_ENABLE_BSD=ON")
else()
    list(APPEND _nxd_option "-DNXD_ENABLE_BSD=OFF")
endif()
if(NX_DISABLE_PACKET_CHAIN)
    list(APPEND _nxd_option "-DNXD_DISABLE_PACKET_CHAIN=ON")
else()
    list(APPEND _nxd_option "-DNXD_DISABLE_PACKET_CHAIN=OFF")
endif()
# the FileX link (and the file-server protocol handlers) ride on the
# file-servers feature; the Config mirrors the same choice for consumers
if(NX_ENABLE_FILE_SERVERS)
    list(APPEND _nxd_option "-DNXD_ENABLE_FILE_SERVERS=ON")
    set(NETXDUO_FILE_SERVERS_FIND_DEP "find_dependency(filex CONFIG REQUIRED)")
    set(NETXDUO_FILEX_PACKAGE_NAME "unofficial::azrtos::filex")
else()
    list(APPEND _nxd_option "-DNXD_ENABLE_FILE_SERVERS=OFF")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DTHREADX_ARCH=${THREADX_ARCH}"
        "-DTHREADX_TOOLCHAIN=gnu"
        "-DNX_USER_FILE=${SOURCE_PATH}/nx_user.h"
        ${_nxd_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/netxduoConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/netxduoConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/nx_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
