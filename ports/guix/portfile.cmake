# GUIX ships a CMakeLists.txt but has no install rules and no exported
# package; the patch rewires the threadx link to the overlay's exported
# target and adds install rules. The port directory follows the triplet core
# (ports/<cortex>/gnu). gx_user_sample.h ships empty (just the include
# guard): GUIX has no boolean build switches, so the port has no features —
# override the whole generated gx_user.h through GUIX_CUSTOM_USER_FILE.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/guix
    REF ba57191c6c041f32378424b4b77873d695fac487 # v6.5.2.202603_rel + regression-stability fix
    SHA512
        10b76d64a8c43425870ff871790577d26422cee023d2bfca3480023826417db5d6a8310613d56ecec20bfc871aba45548c823952a2c998ace686720b507c0bba
    HEAD_REF master
    PATCHES patches/0001-export-and-install.patch
)

# map the toolchain's CPU selection onto the upstream port directory names
# (ports/<arch>/gnu); only architectures with a gnu port are listed
set(_gx_arch_map
    "cortex-m0=>cortex_m0"
    "cortex-m0plus=>cortex_m0"
    "cortex-m1=>cortex_m0"
    "cortex-m3=>cortex_m3"
    "cortex-m4=>cortex_m4"
    "cortex-m7=>cortex_m7"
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
    message(FATAL_ERROR "guix needs the ARM_NONE_EABI_CPU triplet variable to infer THREADX_ARCH")
endif()

foreach(_pair IN LISTS _gx_arch_map)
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
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' has no GUIX gnu port; valid cores: cortex-m0/m0plus/m1/m3/m4/m7, cortex-r4/r5, cortex-a5/a7/a8/a9/a15"
    )
endif()

set(_gx_option "")
if(DEFINED GUIX_CUSTOM_PORT AND EXISTS "${GUIX_CUSTOM_PORT}")
    file(COPY "${GUIX_CUSTOM_PORT}" DESTINATION "${SOURCE_PATH}/custom_port")
    string(APPEND _gx_option "-DGUIX_CUSTOM_PORT=custom_port")
endif()

# generate gx_user.h; upstream copies GX_USER_FILE verbatim into its include
# path, so hand it the configured file
if(DEFINED GUIX_CUSTOM_USER_FILE AND EXISTS "${GUIX_CUSTOM_USER_FILE}")
    file(COPY_FILE "${GUIX_CUSTOM_USER_FILE}" "${CURRENT_BUILDTREES_DIR}/gx_user.h")
else()
    configure_file("${CMAKE_CURRENT_LIST_DIR}/gx_user.h.in" "${CURRENT_BUILDTREES_DIR}/gx_user.h")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DTHREADX_ARCH=${THREADX_ARCH}"
        "-DTHREADX_TOOLCHAIN=gnu"
        "-DGX_USER_FILE=${CURRENT_BUILDTREES_DIR}/gx_user.h"
        ${_gx_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/guixConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/guixConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/gx_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
