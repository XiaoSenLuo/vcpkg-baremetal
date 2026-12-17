# USBX ships a CMakeLists.txt but has no install rules and no exported
# package; the patch rewires the links (threadx/filex/netxduo) to the
# overlay's exported targets and adds install rules. The port directory
# follows the triplet core (ports/<cortex>/gnu) like netxduo. The boolean
# switches are UX_ENABLE_ASSERT and UX_ENABLE_ERROR_CHECKING (both on in the
# upstream sample); everything else in ux_user_sample.h is a value knob kept
# at its sample default in the generated header. Override the whole file
# through USBX_CUSTOM_USER_FILE.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/usbx
    REF d947676a22b9e0aa569bab818e592b1b75a685d3 # v6.5.2.202603_rel
    SHA512
        3596f1f8a4c330fdf941db2ea1820d1411364c5574bda55b786fd32ecad6b2b98db641ed86808ab5e220d47e07338e37eefd346845d897a6663b894beebacc81
    HEAD_REF master
    PATCHES patches/0001-export-and-install.patch
)

# map the toolchain's CPU selection onto the upstream port directory names
# (ports/<arch>/gnu); only architectures with a gnu port are listed
set(_ux_arch_map
    "cortex-m0=>cortex_m0"
    "cortex-m0plus=>cortex_m0"
    "cortex-m1=>cortex_m0"
    "cortex-m3=>cortex_m3"
    "cortex-m4=>cortex_m4"
    "cortex-m7=>cortex_m7"
    "cortex-m23=>cortex_m33"
    "cortex-m33=>cortex_m33"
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
    message(FATAL_ERROR "usbx needs the ARM_NONE_EABI_CPU triplet variable to infer THREADX_ARCH")
endif()

foreach(_pair IN LISTS _ux_arch_map)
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
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' has no USBX gnu port; valid cores: cortex-m0/m0plus/m1/m3/m4/m7/m23/m33, cortex-r4/r5, cortex-a5/a7/a8/a9/a15"
    )
endif()

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES assert UX_ENABLE_ASSERT error-checking UX_ENABLE_ERROR_CHECKING
)

set(_ux_option "")
if(DEFINED USBX_CUSTOM_PORT AND EXISTS "${USBX_CUSTOM_PORT}")
    file(COPY "${USBX_CUSTOM_PORT}" DESTINATION "${SOURCE_PATH}/custom_port")
    string(APPEND _ux_option "-DUSBX_CUSTOM_PORT=custom_port")
endif()

# generate ux_user.h from the feature variables; upstream copies UX_USER_FILE
# verbatim into its include path, so hand it the configured file
if(DEFINED USBX_CUSTOM_USER_FILE AND EXISTS "${USBX_CUSTOM_USER_FILE}")
    file(COPY_FILE "${USBX_CUSTOM_USER_FILE}" "${CURRENT_BUILDTREES_DIR}/ux_user.h")
else()
    configure_file("${CMAKE_CURRENT_LIST_DIR}/ux_user.h.in" "${CURRENT_BUILDTREES_DIR}/ux_user.h")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DTHREADX_ARCH=${THREADX_ARCH}"
        "-DTHREADX_TOOLCHAIN=gnu"
        "-DUX_USER_FILE=${CURRENT_BUILDTREES_DIR}/ux_user.h"
        ${FEATURE_OPTIONS}
        ${_ux_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/usbxConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/usbxConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/ux_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
