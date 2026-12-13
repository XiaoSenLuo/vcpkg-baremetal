# lwip's own CMake files are an example-app driver plus source-list includes
# that write into the source tree; the portfile copies this self-contained
# replacement over the root CMakeLists.txt instead. The source sets below are
# extracted from src/Filelists.cmake (STABLE-2_2_1_RELEASE) and every block
# beyond the core (core + ipv4 + generic netif) is feature-gated. The
# committed src/include/lwip/init.h already carries the correct 2.2.1 release
# version, so no generation step is needed. lwipopts.h and the port-provided
# arch/ headers live in src/include (LWIP_CONF_DIR, assembled by the
# portfile); with LWIP_WITH_FREERTOS the contrib/ports/freertos sys_arch
# glue joins the library and the kernel target rides PUBLIC for its symbols.

cmake_minimum_required(VERSION 3.20)
project(lwip VERSION 2.2.1 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(LWIP_WITH_API "Compile the sequential/netconn and socket APIs (src/api); needs an OS layer (freertos)" OFF)
option(LWIP_WITH_FREERTOS "Add the contrib/ports/freertos sys_arch OS layer and link unofficial::freertos::kernel" OFF)
option(LWIP_WITH_IPV6 "Compile the IPv6 core sources (src/core/ipv6)" OFF)
option(LWIP_WITH_LOWPAN "Compile the 6LoWPAN interface sources (lowpan6/zepif)" OFF)
option(LWIP_WITH_PPP "Compile the PPP sources (src/netif/ppp)" OFF)
option(LWIP_WITH_SNMPV3 "Compile the SNMPv3 agent (src/apps/snmp)" OFF)
option(LWIP_WITH_HTTP "Compile the HTTP server and client (src/apps/http)" OFF)
option(LWIP_WITH_IPERF "Compile the iperf server (src/apps/lwiperf)" OFF)
option(LWIP_WITH_SMTP "Compile the SMTP client (src/apps/smtp)" OFF)
option(LWIP_WITH_SNTP "Compile the SNTP client (src/apps/sntp)" OFF)
option(LWIP_WITH_MDNS "Compile the mDNS responder (src/apps/mdns)" OFF)
option(LWIP_WITH_NETBIOS "Compile the NetBIOS name server (src/apps/netbiosns)" OFF)
option(LWIP_WITH_TFTP "Compile the TFTP server (src/apps/tftp)" OFF)
option(LWIP_WITH_MQTT "Compile the MQTT client (src/apps/mqtt)" OFF)
option(
    LWIP_WITH_ALTCP_TLS
    "Compile the mbedTLS-backed altcp TLS layer (src/apps/altcp_tls); links MbedTLS::mbedtls"
    OFF
)

set(LWIP_DIR "${CMAKE_CURRENT_SOURCE_DIR}")

# The minimum set of files needed for lwIP.
set(lwipcore_SRCS
    ${LWIP_DIR}/src/core/init.c
    ${LWIP_DIR}/src/core/def.c
    ${LWIP_DIR}/src/core/dns.c
    ${LWIP_DIR}/src/core/inet_chksum.c
    ${LWIP_DIR}/src/core/ip.c
    ${LWIP_DIR}/src/core/mem.c
    ${LWIP_DIR}/src/core/memp.c
    ${LWIP_DIR}/src/core/netif.c
    ${LWIP_DIR}/src/core/pbuf.c
    ${LWIP_DIR}/src/core/raw.c
    ${LWIP_DIR}/src/core/stats.c
    ${LWIP_DIR}/src/core/sys.c
    ${LWIP_DIR}/src/core/altcp.c
    ${LWIP_DIR}/src/core/altcp_alloc.c
    ${LWIP_DIR}/src/core/altcp_tcp.c
    ${LWIP_DIR}/src/core/tcp.c
    ${LWIP_DIR}/src/core/tcp_in.c
    ${LWIP_DIR}/src/core/tcp_out.c
    ${LWIP_DIR}/src/core/timeouts.c
    ${LWIP_DIR}/src/core/udp.c
)
set(lwipcore4_SRCS
    ${LWIP_DIR}/src/core/ipv4/acd.c
    ${LWIP_DIR}/src/core/ipv4/autoip.c
    ${LWIP_DIR}/src/core/ipv4/dhcp.c
    ${LWIP_DIR}/src/core/ipv4/etharp.c
    ${LWIP_DIR}/src/core/ipv4/icmp.c
    ${LWIP_DIR}/src/core/ipv4/igmp.c
    ${LWIP_DIR}/src/core/ipv4/ip4_frag.c
    ${LWIP_DIR}/src/core/ipv4/ip4.c
    ${LWIP_DIR}/src/core/ipv4/ip4_addr.c
)
set(lwipcore6_SRCS
    ${LWIP_DIR}/src/core/ipv6/dhcp6.c
    ${LWIP_DIR}/src/core/ipv6/ethip6.c
    ${LWIP_DIR}/src/core/ipv6/icmp6.c
    ${LWIP_DIR}/src/core/ipv6/inet6.c
    ${LWIP_DIR}/src/core/ipv6/ip6.c
    ${LWIP_DIR}/src/core/ipv6/ip6_addr.c
    ${LWIP_DIR}/src/core/ipv6/ip6_frag.c
    ${LWIP_DIR}/src/core/ipv6/mld6.c
    ${LWIP_DIR}/src/core/ipv6/nd6.c
)

# APIFILES: The files which implement the sequential and socket APIs.
set(lwipapi_SRCS
    ${LWIP_DIR}/src/api/api_lib.c
    ${LWIP_DIR}/src/api/api_msg.c
    ${LWIP_DIR}/src/api/err.c
    ${LWIP_DIR}/src/api/if_api.c
    ${LWIP_DIR}/src/api/netbuf.c
    ${LWIP_DIR}/src/api/netdb.c
    ${LWIP_DIR}/src/api/netifapi.c
    ${LWIP_DIR}/src/api/sockets.c
    ${LWIP_DIR}/src/api/tcpip.c
)

# Files implementing various generic network interface functions
set(lwipnetif_SRCS
    ${LWIP_DIR}/src/netif/ethernet.c
    ${LWIP_DIR}/src/netif/bridgeif.c
    ${LWIP_DIR}/src/netif/bridgeif_fdb.c
)

if(NOT ${LWIP_EXCLUDE_SLIPIF})
    list(APPEND lwipnetif_SRCS ${LWIP_DIR}/src/netif/slipif.c)
endif()

# 6LoWPAN
set(lwipsixlowpan_SRCS
    ${LWIP_DIR}/src/netif/lowpan6_common.c
    ${LWIP_DIR}/src/netif/lowpan6.c
    ${LWIP_DIR}/src/netif/lowpan6_ble.c
    ${LWIP_DIR}/src/netif/zepif.c
)

# PPP
set(lwipppp_SRCS
    ${LWIP_DIR}/src/netif/ppp/auth.c
    ${LWIP_DIR}/src/netif/ppp/ccp.c
    ${LWIP_DIR}/src/netif/ppp/chap-md5.c
    ${LWIP_DIR}/src/netif/ppp/chap_ms.c
    ${LWIP_DIR}/src/netif/ppp/chap-new.c
    ${LWIP_DIR}/src/netif/ppp/demand.c
    ${LWIP_DIR}/src/netif/ppp/eap.c
    ${LWIP_DIR}/src/netif/ppp/ecp.c
    ${LWIP_DIR}/src/netif/ppp/eui64.c
    ${LWIP_DIR}/src/netif/ppp/fsm.c
    ${LWIP_DIR}/src/netif/ppp/ipcp.c
    ${LWIP_DIR}/src/netif/ppp/ipv6cp.c
    ${LWIP_DIR}/src/netif/ppp/lcp.c
    ${LWIP_DIR}/src/netif/ppp/magic.c
    ${LWIP_DIR}/src/netif/ppp/mppe.c
    ${LWIP_DIR}/src/netif/ppp/multilink.c
    ${LWIP_DIR}/src/netif/ppp/ppp.c
    ${LWIP_DIR}/src/netif/ppp/pppapi.c
    ${LWIP_DIR}/src/netif/ppp/pppcrypt.c
    ${LWIP_DIR}/src/netif/ppp/pppoe.c
    ${LWIP_DIR}/src/netif/ppp/pppol2tp.c
    ${LWIP_DIR}/src/netif/ppp/pppos.c
    ${LWIP_DIR}/src/netif/ppp/upap.c
    ${LWIP_DIR}/src/netif/ppp/utils.c
    ${LWIP_DIR}/src/netif/ppp/vj.c
    ${LWIP_DIR}/src/netif/ppp/polarssl/arc4.c
    ${LWIP_DIR}/src/netif/ppp/polarssl/des.c
    ${LWIP_DIR}/src/netif/ppp/polarssl/md4.c
    ${LWIP_DIR}/src/netif/ppp/polarssl/md5.c
    ${LWIP_DIR}/src/netif/ppp/polarssl/sha1.c
)

# SNMPv3 agent
set(lwipsnmp_SRCS
    ${LWIP_DIR}/src/apps/snmp/snmp_asn1.c
    ${LWIP_DIR}/src/apps/snmp/snmp_core.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_icmp.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_interfaces.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_ip.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_snmp.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_system.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_tcp.c
    ${LWIP_DIR}/src/apps/snmp/snmp_mib2_udp.c
    ${LWIP_DIR}/src/apps/snmp/snmp_snmpv2_framework.c
    ${LWIP_DIR}/src/apps/snmp/snmp_snmpv2_usm.c
    ${LWIP_DIR}/src/apps/snmp/snmp_msg.c
    ${LWIP_DIR}/src/apps/snmp/snmpv3.c
    ${LWIP_DIR}/src/apps/snmp/snmp_netconn.c
    ${LWIP_DIR}/src/apps/snmp/snmp_pbuf_stream.c
    ${LWIP_DIR}/src/apps/snmp/snmp_raw.c
    ${LWIP_DIR}/src/apps/snmp/snmp_scalar.c
    ${LWIP_DIR}/src/apps/snmp/snmp_table.c
    ${LWIP_DIR}/src/apps/snmp/snmp_threadsync.c
    ${LWIP_DIR}/src/apps/snmp/snmp_traps.c
)

# HTTP server + client
set(lwiphttp_SRCS
    ${LWIP_DIR}/src/apps/http/altcp_proxyconnect.c
    ${LWIP_DIR}/src/apps/http/fs.c
    ${LWIP_DIR}/src/apps/http/http_client.c
    ${LWIP_DIR}/src/apps/http/httpd.c
)

# MAKEFSDATA HTTP server host utility
set(lwipmakefsdata_SRCS ${LWIP_DIR}/src/apps/http/makefsdata/makefsdata.c)

# IPERF server
set(lwipiperf_SRCS ${LWIP_DIR}/src/apps/lwiperf/lwiperf.c)

# SMTP client
set(lwipsmtp_SRCS ${LWIP_DIR}/src/apps/smtp/smtp.c)

# SNTP client
set(lwipsntp_SRCS ${LWIP_DIR}/src/apps/sntp/sntp.c)

# MDNS responder
set(lwipmdns_SRCS
    ${LWIP_DIR}/src/apps/mdns/mdns.c
    ${LWIP_DIR}/src/apps/mdns/mdns_out.c
    ${LWIP_DIR}/src/apps/mdns/mdns_domain.c
)

# NetBIOS name server
set(lwipnetbios_SRCS ${LWIP_DIR}/src/apps/netbiosns/netbiosns.c)

# TFTP server files
set(lwiptftp_SRCS ${LWIP_DIR}/src/apps/tftp/tftp.c)

# MQTT client files
set(lwipmqtt_SRCS ${LWIP_DIR}/src/apps/mqtt/mqtt.c)

# ARM MBEDTLS related files of lwIP rep
set(lwipmbedtls_SRCS
    ${LWIP_DIR}/src/apps/altcp_tls/altcp_tls_mbedtls.c
    ${LWIP_DIR}/src/apps/altcp_tls/altcp_tls_mbedtls_mem.c
    ${LWIP_DIR}/src/apps/snmp/snmpv3_mbedtls.c
)

add_library(lwip STATIC ${lwipcore_SRCS} ${lwipcore4_SRCS} ${lwipnetif_SRCS})

# feature-gated source sets; the macros gating protocol sources (opt.h
# defaults vary per macro) get an explicit 1/0 riding the target so the
# archive, the installed headers and consumer code always agree
if(LWIP_WITH_IPV6)
    # the ipv6 headers live at the lwip/ root and install with the base set
    target_sources(lwip PRIVATE ${lwipcore6_SRCS})
    set(_lwip_mld 1)
else()
    set(_lwip_mld 0)
endif()
if(LWIP_WITH_API)
    if(NOT LWIP_WITH_FREERTOS)
        message(FATAL_ERROR "the api feature needs an OS layer: combine it with the freertos feature")
    endif()
    target_sources(lwip PRIVATE ${lwipapi_SRCS})
    install(DIRECTORY "${LWIP_DIR}/src/include/compat/posix" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/compat")
endif()
if(LWIP_WITH_LOWPAN)
    target_sources(lwip PRIVATE ${lwipsixlowpan_SRCS})
    install(
        FILES
            "${LWIP_DIR}/src/include/netif/lowpan6.h"
            "${LWIP_DIR}/src/include/netif/lowpan6_ble.h"
            "${LWIP_DIR}/src/include/netif/lowpan6_common.h"
            "${LWIP_DIR}/src/include/netif/lowpan6_opts.h"
            "${LWIP_DIR}/src/include/netif/zepif.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/netif"
    )
endif()
if(LWIP_WITH_PPP)
    target_sources(lwip PRIVATE ${lwipppp_SRCS})
    install(DIRECTORY "${LWIP_DIR}/src/include/netif/ppp" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/netif")
endif()
if(LWIP_WITH_SNMPV3)
    target_sources(lwip PRIVATE ${lwipsnmp_SRCS})
    file(GLOB _lwip_snmp_headers "${LWIP_DIR}/src/include/lwip/apps/snmp*.h")
    install(FILES ${_lwip_snmp_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps")
endif()
if(LWIP_WITH_HTTP)
    target_sources(lwip PRIVATE ${lwiphttp_SRCS})
    install(
        FILES
            "${LWIP_DIR}/src/include/lwip/apps/fs.h"
            "${LWIP_DIR}/src/include/lwip/apps/http_client.h"
            "${LWIP_DIR}/src/include/lwip/apps/httpd.h"
            "${LWIP_DIR}/src/include/lwip/apps/httpd_opts.h"
            "${LWIP_DIR}/src/include/lwip/apps/altcp_proxyconnect.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps"
    )
endif()
if(LWIP_WITH_IPERF)
    target_sources(lwip PRIVATE ${lwipiperf_SRCS})
    install(FILES "${LWIP_DIR}/src/include/lwip/apps/lwiperf.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps")
endif()
if(LWIP_WITH_SMTP)
    target_sources(lwip PRIVATE ${lwipsmtp_SRCS})
    install(
        FILES "${LWIP_DIR}/src/include/lwip/apps/smtp.h" "${LWIP_DIR}/src/include/lwip/apps/smtp_opts.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps"
    )
endif()
if(LWIP_WITH_SNTP)
    target_sources(lwip PRIVATE ${lwipsntp_SRCS})
    install(
        FILES "${LWIP_DIR}/src/include/lwip/apps/sntp.h" "${LWIP_DIR}/src/include/lwip/apps/sntp_opts.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps"
    )
endif()
if(LWIP_WITH_MDNS)
    target_sources(lwip PRIVATE ${lwipmdns_SRCS})
    file(GLOB _lwip_mdns_headers "${LWIP_DIR}/src/include/lwip/apps/mdns*.h")
    install(FILES ${_lwip_mdns_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps")
endif()
if(LWIP_WITH_NETBIOS)
    target_sources(lwip PRIVATE ${lwipnetbios_SRCS})
    install(
        FILES "${LWIP_DIR}/src/include/lwip/apps/netbiosns.h" "${LWIP_DIR}/src/include/lwip/apps/netbiosns_opts.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps"
    )
endif()
if(LWIP_WITH_TFTP)
    target_sources(lwip PRIVATE ${lwiptftp_SRCS})
    file(GLOB _lwip_tftp_headers "${LWIP_DIR}/src/include/lwip/apps/tftp*.h")
    install(FILES ${_lwip_tftp_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps")
endif()
if(LWIP_WITH_MQTT)
    target_sources(lwip PRIVATE ${lwipmqtt_SRCS})
    file(GLOB _lwip_mqtt_headers "${LWIP_DIR}/src/include/lwip/apps/mqtt*.h")
    install(FILES ${_lwip_mqtt_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps")
endif()

# explicit 1/0 constants (configure-time resolved) keep the archive, the
# installed headers and consumer code in agreement; the app sources gated by
# their own opts macros (LWIP_SNMP, LWIP_MDNS_RESPONDER, ...) compile to
# nothing without them — the other apps only need the always-on LWIP_TCP/
# LWIP_UDP
if(LWIP_WITH_IPV6)
    set(_lwip_ipv6 1)
else()
    set(_lwip_ipv6 0)
endif()
if(LWIP_WITH_API)
    set(_lwip_netconn 1)
else()
    set(_lwip_netconn 0)
endif()
if(LWIP_WITH_PPP)
    set(_lwip_ppp 1)
else()
    set(_lwip_ppp 0)
endif()
if(LWIP_WITH_SNMPV3)
    set(_lwip_snmp 1)
else()
    set(_lwip_snmp 0)
endif()
if(LWIP_WITH_MDNS)
    set(_lwip_mdns 1)
else()
    set(_lwip_mdns 0)
endif()
target_compile_definitions(
    lwip
    PUBLIC
        LWIP_IPV6=${_lwip_ipv6}
        LWIP_NETCONN=${_lwip_netconn}
        LWIP_SOCKET=${_lwip_netconn}
        PPP_SUPPORT=${_lwip_ppp}
        LWIP_SNMP=${_lwip_snmp}
        LWIP_SNMP_V3=${_lwip_snmp}
        MIB2_STATS=${_lwip_snmp}
        LWIP_MDNS_RESPONDER=${_lwip_mdns}
        # mdns requires multicast on every enabled IP version: LWIP_IGMP for
        # the always-on IPv4, LWIP_IPV6_MLD when ipv6 joins
        LWIP_IGMP=${_lwip_mdns}
        LWIP_IPV6_MLD=${_lwip_mld}
        LWIP_IPV6_MLD_ENABLE=${_lwip_mld}
)

target_include_directories(
    lwip
    PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src/include> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

# headers install per feature: the base set covers the lwip/ root (the ipv4
# AND ipv6 protocol headers live there — the ipv6 feature adds sources only),
# priv/, prot/ and the generic netif headers; feature blocks below add their
# own headers
install(
    DIRECTORY "${LWIP_DIR}/src/include/lwip"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    FILES_MATCHING
    PATTERN "*.h"
    PATTERN "apps" EXCLUDE
)
install(
    FILES
        "${LWIP_DIR}/src/include/netif/ethernet.h"
        "${LWIP_DIR}/src/include/netif/etharp.h"
        "${LWIP_DIR}/src/include/netif/bridgeif.h"
        "${LWIP_DIR}/src/include/netif/bridgeif_opts.h"
        "${LWIP_DIR}/src/include/netif/slipif.h"
        "${LWIP_DIR}/src/include/netif/ieee802154.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/netif"
)

# LWIP_CONF_DIR carries lwipopts.h and arch/cc.h; both install with the
# package so consumer code compiles the headers against the same settings the
# archive was built with (closed loop via the triplet)
if(LWIP_CONF_DIR)
    target_include_directories(
        lwip
        PUBLIC $<BUILD_INTERFACE:${LWIP_CONF_DIR}> $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
    install(FILES "${LWIP_CONF_DIR}/lwipopts.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endif()

install(DIRECTORY "${LWIP_DIR}/src/include/arch" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

if(LWIP_WITH_ALTCP_TLS)
    find_package(mbedtls CONFIG REQUIRED)
    target_sources(lwip PRIVATE ${lwipmbedtls_SRCS})
    target_link_libraries(lwip PUBLIC MbedTLS::mbedtls)
    install(
        FILES "${LWIP_DIR}/src/include/lwip/apps/altcp_tls_mbedtls_opts.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/lwip/apps"
    )
endif()

if(LWIP_WITH_FREERTOS)
    find_package(freertos CONFIG REQUIRED)
    # the sys_arch glue implements lwip's OS layer on FreeRTOS primitives and
    # joins the archive: linking the kernel target carries both the freertos
    # headers and the FreeRTOSConfig.h the kernel was built with, so sys_arch.c
    # compiles against matching settings without any port-side config.
    # arch/sys_arch.h installs for consumers (lwip/sys.h pulls it in NO_SYS=0
    # builds) and rides the port build's include path
    target_sources(lwip PRIVATE contrib/ports/freertos/sys_arch.c)
    target_include_directories(
        lwip
        PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/contrib/ports/freertos/include>
    )
    target_link_libraries(lwip PUBLIC unofficial::freertos::kernel)
    install(
        FILES "${CMAKE_CURRENT_SOURCE_DIR}/contrib/ports/freertos/include/arch/sys_arch.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/arch"
    )
endif()

set_target_properties(lwip PROPERTIES EXPORT_NAME "lwip")

set(_lwip_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    TARGETS lwip
    EXPORT lwip-targets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)

install(EXPORT lwip-targets FILE lwip-targets.cmake NAMESPACE unofficial::lwip:: DESTINATION "${_lwip_cmakedir}")

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${_lwip_cmakedir}"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)

install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    DESTINATION "${_lwip_cmakedir}"
)
