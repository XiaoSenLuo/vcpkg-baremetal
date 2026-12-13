# FreeRTOS-Kernel ships a CMakeLists.txt that builds the kernel library from
# FREERTOS_PORT but has no install rules (added by the patch) and requires a
# consumer-supplied freertos_config target (the patch falls back to the
# build-only config this portfile generates in port_config/). The port is
# selected by a pure lookup table over the ARM_NONE_EABI_CPU/FPU/FLOAT_ABI
# triplet variables plus the mpu/secure feature flavors — no keyword matching;
# an unmatched combination aborts the install. The build-time config is one
# of the port's pre-generated FreeRTOSConfig_<flavor>_<fpu>.h files (derived
# from upstream's template). The hand-written freertosConfig.cmake (threadx
# pattern) assembles the multi-config unofficial::freertos::kernel import
# target.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO FreeRTOS/FreeRTOS-Kernel
    REF 89592801dd8b73329a7583719b7e3567b50910e5 # V11.3.3
    SHA512
        c9dcdacba983c0fca34457c0159872fbad498e50c456ee7e09842346656455f1a81ae428297a92e95ead3f90f7331ddde9229520e0fa3cad92b874232df3ad6c
    HEAD_REF main
    PATCHES patches/0001-install-and-config-fallback.patch
)

# WITH_* are portfile-side only (they drive the table and the generated
# config), so FEATURE_OPTIONS is computed but not forwarded to the project.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        mpu WITH_MPU
        ntz WITH_NTZ
        secure WITH_SECURE
        heap-1 WITH_HEAP_1
        heap-2 WITH_HEAP_2
        heap-3 WITH_HEAP_3
        heap-4 WITH_HEAP_4
        heap-5 WITH_HEAP_5
)

# the heap_N.c implementations are mutually exclusive (all define
# pvPortMalloc); the selected one is compiled into freertos_kernel through
# upstream's own FREERTOS_HEAP option — no patch needed for it.
set(_freertos_heap "")
set(_heap_number "")
foreach(_n RANGE 1 5)
    if(WITH_HEAP_${_n})
        if(NOT _heap_number STREQUAL "")
            message(FATAL_ERROR "the heap-N features are mutually exclusive: every heap_N.c defines pvPortMalloc")
        endif()
        set(_heap_number "${_n}")
    endif()
endforeach()
unset(_n)
if(NOT _heap_number STREQUAL "")
    set(_freertos_heap "-DFREERTOS_HEAP=${_heap_number}")
endif()

# Lookup table: "cpu|fpu-values|abi-values|variant|FREERTOS_PORT|port-header-dir"
# where fpu-values/abi-values are comma-separated exact values ("auto" FPU
# means the triplet passes no -mfpu) and port-header-dir is relative to
# portable/. The variant column is the feature-selected flavor:
#   ""       the plain port — on TrustZone-capable cores the non-TrustZone
#            (NTZ) port, which runs on any chip
#   mpu      the dedicated ARMv7-M MPU port directories; on Armv8-M the mpu
#            feature keeps the same port and turns the MPU on via
#            configENABLE_MPU (portmacrocommon.h sets portUSING_MPU_WRAPPERS
#            from it), so those rows repeat the plain/secure port
#   secure   the Armv8-M non_secure port directory; the kernel then runs on
#            the secure side (configRUN_FREERTOS_SECURE_ONLY=1,
#            configENABLE_TRUSTZONE=0). The GCC_ARM_CM*_SECURE directories
#            ship no portmacro.h and cannot build the kernel at all.
# GCC Cortex-M ports only — the A/R-profile ports need GIC-specific
# FreeRTOSConfig.h settings a generic config cannot supply.
set(_freertos_port_map
    "cortex-m0|auto|soft||GCC_ARM_CM0|GCC/ARM_CM0"
    "cortex-m0plus|auto|soft||GCC_ARM_CM0|GCC/ARM_CM0"
    "cortex-m1|auto|soft||GCC_ARM_CM0|GCC/ARM_CM0"
    "cortex-m3|auto|soft||GCC_ARM_CM3|GCC/ARM_CM3"
    "cortex-m3|auto|soft|mpu|GCC_ARM_CM3_MPU|GCC/ARM_CM3_MPU"
    # the ARMv7E-M ports (ARM_CM4F, ARM_CM7/r0p1, ARM_CM4_MPU) all #error
    # unless __ARM_FP is defined, so soft-ABI builds — no FPU codegen — fall
    # back to the ARMv7-M ports, which run on the M4/M7 as well
    "cortex-m4|auto,fpv4-sp-d16|soft||GCC_ARM_CM3|GCC/ARM_CM3"
    "cortex-m4|auto,fpv4-sp-d16|softfp,hard||GCC_ARM_CM4F|GCC/ARM_CM4F"
    "cortex-m4|auto,fpv4-sp-d16|soft|mpu|GCC_ARM_CM3_MPU|GCC/ARM_CM3_MPU"
    "cortex-m4|auto,fpv4-sp-d16|softfp,hard|mpu|GCC_ARM_CM4_MPU|GCC/ARM_CM4_MPU"
    "cortex-m7|auto,fpv5-sp-d16,fpv5-d16|soft||GCC_ARM_CM3|GCC/ARM_CM3"
    "cortex-m7|auto,fpv5-sp-d16,fpv5-d16|softfp,hard||GCC_ARM_CM7|GCC/ARM_CM7/r0p1"
    "cortex-m23|auto|soft||GCC_ARM_CM23_NTZ_NONSECURE|GCC/ARM_CM23_NTZ/non_secure"
    "cortex-m23|auto|soft|mpu|GCC_ARM_CM23_NTZ_NONSECURE|GCC/ARM_CM23_NTZ/non_secure"
    "cortex-m23|auto|soft|secure|GCC_ARM_CM23_NONSECURE|GCC/ARM_CM23/non_secure"
    "cortex-m33|auto,fpv5-sp-d16|soft,softfp,hard||GCC_ARM_CM33_NTZ_NONSECURE|GCC/ARM_CM33_NTZ/non_secure"
    "cortex-m33|auto,fpv5-sp-d16|soft,softfp,hard|mpu|GCC_ARM_CM33_NTZ_NONSECURE|GCC/ARM_CM33_NTZ/non_secure"
    "cortex-m33|auto,fpv5-sp-d16|soft,softfp,hard|secure|GCC_ARM_CM33_NONSECURE|GCC/ARM_CM33/non_secure"
    "cortex-m35p|auto,fpv5-sp-d16|soft,softfp,hard||GCC_ARM_CM35P_NTZ_NONSECURE|GCC/ARM_CM35P_NTZ/non_secure"
    "cortex-m35p|auto,fpv5-sp-d16|soft,softfp,hard|mpu|GCC_ARM_CM35P_NTZ_NONSECURE|GCC/ARM_CM35P_NTZ/non_secure"
    "cortex-m35p|auto,fpv5-sp-d16|soft,softfp,hard|secure|GCC_ARM_CM35P_NONSECURE|GCC/ARM_CM35P/non_secure"
    "cortex-m52|auto,fpv5-d16|soft,softfp,hard||GCC_ARM_CM52_NTZ_NONSECURE|GCC/ARM_CM52_NTZ/non_secure"
    "cortex-m52|auto,fpv5-d16|soft,softfp,hard|mpu|GCC_ARM_CM52_NTZ_NONSECURE|GCC/ARM_CM52_NTZ/non_secure"
    "cortex-m52|auto,fpv5-d16|soft,softfp,hard|secure|GCC_ARM_CM52_NONSECURE|GCC/ARM_CM52/non_secure"
    "cortex-m55|auto,fpv5-d16|soft,softfp,hard||GCC_ARM_CM55_NTZ_NONSECURE|GCC/ARM_CM55_NTZ/non_secure"
    "cortex-m55|auto,fpv5-d16|soft,softfp,hard|mpu|GCC_ARM_CM55_NTZ_NONSECURE|GCC/ARM_CM55_NTZ/non_secure"
    "cortex-m55|auto,fpv5-d16|soft,softfp,hard|secure|GCC_ARM_CM55_NONSECURE|GCC/ARM_CM55/non_secure"
    "cortex-m85|auto,fpv5-d16|soft,softfp,hard||GCC_ARM_CM85_NTZ_NONSECURE|GCC/ARM_CM85_NTZ/non_secure"
    "cortex-m85|auto,fpv5-d16|soft,softfp,hard|mpu|GCC_ARM_CM85_NTZ_NONSECURE|GCC/ARM_CM85_NTZ/non_secure"
    "cortex-m85|auto,fpv5-d16|soft,softfp,hard|secure|GCC_ARM_CM85_NONSECURE|GCC/ARM_CM85/non_secure"
)

foreach(_var IN ITEMS ARM_NONE_EABI_CPU ARM_NONE_EABI_FPU ARM_NONE_EABI_FLOAT_ABI)
    if(NOT DEFINED ${_var} OR "${${_var}}" STREQUAL "")
        message(
            FATAL_ERROR
            "freertos needs the ${_var} triplet variable (cache variables defined by arm-none-eabi-config*.cmake)"
        )
    endif()
endforeach()

# secure wins the row selection (it switches the port directory); mpu switches
# rows only on ARMv7-M. ntz never switches rows — it is the explicit spelling
# of the default flavor and is validated after the match.
if(WITH_SECURE)
    set(_variant "secure")
elseif(WITH_MPU)
    set(_variant "mpu")
else()
    set(_variant "")
endif()

set(FREERTOS_PORT "")
set(FREERTOS_PORT_HEADER_DIR "")
foreach(_row IN LISTS _freertos_port_map)
    string(REPLACE "|" ";" _row "${_row}")
    list(GET _row 0 _cpu)
    list(GET _row 1 _fpus)
    list(GET _row 2 _abis)
    list(GET _row 3 _row_variant)
    list(GET _row 4 _port)
    list(GET _row 5 _header_dir)
    string(REPLACE "," ";" _fpus "${_fpus}")
    string(REPLACE "," ";" _abis "${_abis}")
    if(
        "${ARM_NONE_EABI_CPU}" STREQUAL "${_cpu}"
        AND "${ARM_NONE_EABI_FPU}" IN_LIST _fpus
        AND "${ARM_NONE_EABI_FLOAT_ABI}" IN_LIST _abis
        AND "${_variant}" STREQUAL "${_row_variant}"
    )
        set(FREERTOS_PORT "${_port}")
        set(FREERTOS_PORT_HEADER_DIR "${_header_dir}")
        break()
    endif()
endforeach()
unset(_row)
unset(_cpu)
unset(_fpus)
unset(_abis)
unset(_row_variant)
unset(_port)
unset(_header_dir)

if(FREERTOS_PORT STREQUAL "")
    list(JOIN _freertos_port_map "\n  " _freertos_port_map_pretty)
    message(
        FATAL_ERROR
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' + FPU '${ARM_NONE_EABI_FPU}' + FLOAT_ABI '${ARM_NONE_EABI_FLOAT_ABI}'"
        " + variant '${_variant}' maps to no FreeRTOS GCC Cortex-M port. cpu;fpu;abi;variant;port;header rows:\n  ${_freertos_port_map_pretty}"
    )
endif()
unset(_freertos_port_map_pretty)

if(WITH_NTZ AND NOT FREERTOS_PORT MATCHES "_NTZ_")
    message(
        FATAL_ERROR
        "the ntz feature needs a TrustZone-capable core (cortex-m23/m33/m35p/m52/m55/m85) and cannot be combined with secure"
    )
endif()

# the kernel compiles against the triplet's config when provided (mirrors
# ST_HAL_CUSTOM_CONF_FILE); otherwise against one of the port's build-only
# FreeRTOSConfig_<flavor>_<fpu>.h files, generated from upstream's
# examples/template_configuration/FreeRTOSConfig.h:
#   flavor  default | mpu | secure | secure_mpu, from the mpu/secure
#           features (secure sets configRUN_FREERTOS_SECURE_ONLY=1, mpu sets
#           configENABLE_MPU=1)
#   fpu     soft (FLOAT_ABI=soft, configENABLE_FPU=0) | fpu (softfp/hard, 1)
# every file also forces configKERNEL_PROVIDED_STATIC_MEMORY=0 (tasks.c
# rejects 1 on MPU-capable ports), configENABLE_TRUSTZONE=0 and
# configENABLE_MVE=0 (Helium is chip-dependent); portmacrocommon.h (Armv8-M)
# and ARM_CM0/portmacro.h error out when configENABLE_* is undefined, so the
# macros are always present with an explicit value.
# The chosen file lands next to FreeRTOS.h in the source include dir: the
# quoted include resolves it for the kernel build, and the patched install
# rule (include/ -> include/freertos) captures it automatically — the
# consumer-side target's include path then carries the config the kernel
# archive was built with (an application's own config still wins by sitting
# earlier on its include path).
if(DEFINED FREERTOS_CUSTOM_CONF_FILE AND EXISTS "${FREERTOS_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${FREERTOS_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/include/FreeRTOSConfig.h")
else()
    set(_config_flavor "default")
    if(WITH_MPU)
        set(_config_flavor "mpu")
    endif()
    if(WITH_SECURE)
        if(_config_flavor STREQUAL "mpu")
            set(_config_flavor "secure_mpu")
        else()
            set(_config_flavor "secure")
        endif()
    endif()
    if(ARM_NONE_EABI_FLOAT_ABI STREQUAL "soft")
        string(APPEND _config_flavor "_soft")
    else()
        string(APPEND _config_flavor "_fpu")
    endif()
    file(
        COPY_FILE "${CMAKE_CURRENT_LIST_DIR}/FreeRTOSConfig_${_config_flavor}.h"
        "${SOURCE_PATH}/include/FreeRTOSConfig.h"
    )
    unset(_config_flavor)
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DFREERTOS_PORT=${FREERTOS_PORT}"
        "-DFREERTOS_PORT_HEADER_DIR=${FREERTOS_PORT_HEADER_DIR}"
        ${_freertos_heap}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/freertosConfig.cmake"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/freertosConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.md")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
