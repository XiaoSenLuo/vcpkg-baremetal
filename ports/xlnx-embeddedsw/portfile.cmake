# Xilinx embeddedsw, one platform per feature: the platform file
# (platform_<name>.cmake) carries the fixed SoC peripheral map, the C
# side assembles standalone + the platform's PS drivers into a single
# libxil.a (upstream's own archive shape). PL drivers are out of scope;
# so are FreeRTOS and lwIP (this overlay ships generic freertos/lwip).

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO Xilinx/embeddedsw
    REF 2cb143858a0140d616252fe3ca6b53c70871a843 # xilinx_v2026.2
    SHA512
        211d71ae022b372ec9be2425dbf9fbc933c01df287cbee50656b27fc802fcb306f762622b38d1dcac82f9e74c86a298c9203eae6cf0021b1f70318ce23b20220
    HEAD_REF master
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        zynq XLNX_PLATFORM_ZYNQ
        zynqmp XLNX_PLATFORM_ZYNQMP
        versal XLNX_PLATFORM_VERSAL
        versalnet XLNX_PLATFORM_VERSALNET
        crt WITH_CRT
        syscall WITH_SYSCALL
)

set(_xlnx_platform)
set(_xlnx_platform_cores)
if(XLNX_PLATFORM_ZYNQ)
    set(_xlnx_platform "zynq")
    set(_xlnx_valid_cores cortex-a9)
elseif(XLNX_PLATFORM_ZYNQMP)
    set(_xlnx_platform "zynqmp")
    set(_xlnx_valid_cores cortex-a53 cortex-r5)
elseif(XLNX_PLATFORM_VERSAL)
    set(_xlnx_platform "versal")
    set(_xlnx_valid_cores cortex-a72 cortex-a78 cortex-r5 cortex-r52)
elseif(XLNX_PLATFORM_VERSALNET)
    set(_xlnx_platform "versalnet")
    set(_xlnx_valid_cores cortex-a78 cortex-r52)
else()
    message(FATAL_ERROR "xlnx-embeddedsw takes exactly one platform feature (zynq/zynqmp/versal/versalnet)")
endif()

if(NOT DEFINED ARM_NONE_EABI_CPU OR "${ARM_NONE_EABI_CPU}" STREQUAL "")
    message(FATAL_ERROR "xlnx-embeddedsw needs the ARM_NONE_EABI_CPU triplet variable")
elseif(NOT "${ARM_NONE_EABI_CPU}" IN_LIST _xlnx_valid_cores)
    message(
        FATAL_ERROR
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' is not a ${_xlnx_platform} core; valid: ${_xlnx_valid_cores}"
    )
endif()

set(_xlnx_options "")

# crt gates the upstream startup files (boot.S / xil-crt0.S / the vector
# table and MMU translation table) inside libxil.a; without it the
# application supplies its own startup (e.g. a picolibc crt0) and links
# libxil.a purely as a peripheral library
if(WITH_CRT)
    list(APPEND _xlnx_options "-DXLNX_PLATFORM_WITH_CRT=ON")
else()
    list(APPEND _xlnx_options "-DXLNX_PLATFORM_WITH_CRT=OFF")
endif()
# syscall gates the newlib syscall stubs (_sbrk/_read/_write/... from
# arm/common/gcc); without them the application provides its own (or runs
# without libc — e.g. with picolibc's semihost backend)
if(WITH_SYSCALL)
    list(APPEND _xlnx_options "-DXLNX_PLATFORM_WITH_SYSCALL=ON")
else()
    list(APPEND _xlnx_options "-DXLNX_PLATFORM_WITH_SYSCALL=OFF")
endif()

# user override of the generated xparameters.h: single values pre-defined in
# the custom file win through the ifndef guards in xparameters.h.in
if(DEFINED XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE AND EXISTS "${XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE}")
    file(
        COPY_FILE "${XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE}"
        "${SOURCE_PATH}/lib/bsp/standalone/src/common/xparameters_custom.h"
    )
    list(APPEND VCPKG_HASH_ADDITIONAL_FILES "${XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE}")
    list(APPEND _xlnx_options "-DXLNX_EMBEDDEDSW_CUSTOM_CONF_FILE=xparameters_custom.h")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/data/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/data/xparameters.h.in" DESTINATION "${SOURCE_PATH}")
file(
    COPY
        "${CMAKE_CURRENT_LIST_DIR}/data/bspconfig.h.in"
        "${CMAKE_CURRENT_LIST_DIR}/data/xmem_config.h.in"
        "${CMAKE_CURRENT_LIST_DIR}/data/xsysmonpsv_supplylist.h.in"
    DESTINATION "${SOURCE_PATH}"
)
file(COPY_FILE "${CMAKE_CURRENT_LIST_DIR}/data/platform_${_xlnx_platform}.cmake" "${SOURCE_PATH}/platform.cmake")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/data/xlnx-embeddedswConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS "-DXLNX_PLATFORM=${_xlnx_platform}" "-DXLNX_PLATFORM_ARCH=${ARM_NONE_EABI_CPU}" ${_xlnx_options}
)
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME xlnx-embeddedsw CONFIG_PATH lib/cmake/xlnx-embeddedsw)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/license.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
