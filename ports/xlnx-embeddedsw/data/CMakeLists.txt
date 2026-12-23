# Port-owned build for xlnx-embeddedsw: upstream's flow generates
# xparameters.h from a device tree; here platform.cmake (copied by the
# portfile for the selected feature) supplies the fixed SoC peripheral map
# and this file generates xparameters.h from the joint template, then
# assembles the standalone BSP, drivers/common and the platform's PS
# drivers into ONE static library with upstream's own archive name (libxil).

cmake_minimum_required(VERSION 3.20)
project(xlnx-embeddedsw VERSION 2026.2 LANGUAGES C ASM)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

set(_xlnx_platform_values zynq zynqmp versal versalnet)
set(XLNX_PLATFORM "zynq" CACHE STRING "SoC generation: zynq, zynqmp, versal or versalnet")
set_property(CACHE XLNX_PLATFORM PROPERTY STRINGS ${_xlnx_platform_values})
set(_xlnx_platform_arch_values
    cortex-a9
    cortex-a53
    cortex-r5
    cortex-a72
    cortex-a78
    cortex-r52
)
set(XLNX_PLATFORM_ARCH "cortex-a9" CACHE STRING "target core (ARM_NONE_EABI_CPU)")
set_property(CACHE XLNX_PLATFORM_ARCH PROPERTY STRINGS ${_xlnx_platform_arch_values})
# the file name of the custom conf staged next to the BSP sources (the
# portfile copies it there); the include line is composed below
set(XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE "" CACHE STRING "staged custom-conf file name (xparameters_custom.h)")
option(
    XLNX_PLATFORM_WITH_CRT
    "compile the upstream startup files (boot.S, xil-crt0.S, vectors, MMU table) into libxil"
    ON
)
option(XLNX_PLATFORM_WITH_SYSCALL "compile the newlib syscall stubs (arm/common/gcc) into libxil" ON)

# the include line is composed here (not passed through -D) so the quotes
# survive the configure command line
set(INCLUDE_XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE "")
if(NOT "${XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE}" STREQUAL "")
    set(INCLUDE_XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE "#include \"${XLNX_EMBEDDEDSW_CUSTOM_CONF_FILE}\"")
endif()

set(_sa "${CMAKE_CURRENT_SOURCE_DIR}/lib/bsp/standalone/src")
set(_drv "${CMAKE_CURRENT_SOURCE_DIR}/XilinxProcessorIPLib/drivers")

# --- the platform's fixed peripheral map ------------------------------------
include("${CMAKE_CURRENT_SOURCE_DIR}/platform.cmake")

# each configure pass generates into its own binary dir: the release and
# debug passes run in parallel and must not race on a shared output
configure_file("${CMAKE_CURRENT_SOURCE_DIR}/xparameters.h.in" "${CMAKE_BINARY_DIR}/include/xparameters.h" @ONLY)
# the in-tree template xparameters.h would shadow the generated one on the
# drivers/common include path; same for the duplicated xstatus.h (the
# standalone copy wins)
file(REMOVE "${_drv}/common/src/xparameters.h" "${_drv}/common/src/xstatus.h")

# --- explicit standalone source lists (no GLOB: a REF drift that adds or
# renames a file must surface as a configure error, not silently compile or
# miss the file; the lists below mirror upstream's collect() calls) ---------

# arch-independent BSP core
set(_standalone_common_sources
    ${_sa}/common/inbyte.c
    ${_sa}/common/outbyte.c
    ${_sa}/common/print.c
    ${_sa}/common/xil_assert.c
    ${_sa}/common/xil_mem.c
    ${_sa}/common/xil_printf.c
    ${_sa}/common/xil_sleepcommon.c
    ${_sa}/common/xil_sutil.c
    ${_sa}/common/xil_testcache.c
    ${_sa}/common/xil_testio.c
    ${_sa}/common/xil_testmem.c
    ${_sa}/common/xil_util.c
    ${_sa}/common/xplatform_info.c
    ${_sa}/common/xpm_init.c
    ${_sa}/common/clocking/xil_clocking.c
    ${_sa}/common/intr/xinterrupt_wrap.c
)

# arm common (every arch): xpm_counter.c is aarch32-incompatible upstream
# (its header lives in the ARMv8 64-bit tree) and is filtered for armv8_32
set(_standalone_arm_common_sources
    ${_sa}/arm/common/putnum.c
    ${_sa}/arm/common/vectors.c
    ${_sa}/arm/common/xil_exception.c
    ${_sa}/arm/common/xil_sleeptimer.c
    ${_sa}/arm/common/xil_spinlock.c
    ${_sa}/arm/common/xpm_counter.c
)

# newlib syscall stubs — newlib-only; applications on another libc (picolibc
# semihost) leave them out and provide their own
set(_standalone_syscall_sources
    ${_sa}/arm/common/gcc/_exit.c
    ${_sa}/arm/common/gcc/_open.c
    ${_sa}/arm/common/gcc/_sbrk.c
    ${_sa}/arm/common/gcc/abort.c
    ${_sa}/arm/common/gcc/close.c
    ${_sa}/arm/common/gcc/cpputest_time.c
    ${_sa}/arm/common/gcc/errno.c
    ${_sa}/arm/common/gcc/fcntl.c
    ${_sa}/arm/common/gcc/fstat.c
    ${_sa}/arm/common/gcc/getentropy.c
    ${_sa}/arm/common/gcc/getpid.c
    ${_sa}/arm/common/gcc/gettimeofday.c
    ${_sa}/arm/common/gcc/isatty.c
    ${_sa}/arm/common/gcc/kill.c
    ${_sa}/arm/common/gcc/lseek.c
    ${_sa}/arm/common/gcc/open.c
    ${_sa}/arm/common/gcc/read.c
    ${_sa}/arm/common/gcc/sbrk.c
    ${_sa}/arm/common/gcc/time.c
    ${_sa}/arm/common/gcc/unlink.c
    ${_sa}/arm/common/gcc/write.c
)

# per-arch C sources
set(_standalone_cortexa9_sources
    ${_sa}/arm/cortexa9/sleep.c
    ${_sa}/arm/cortexa9/usleep.c
    ${_sa}/arm/cortexa9/xil_cache.c
    ${_sa}/arm/cortexa9/xil_misc_psreset_api.c
    ${_sa}/arm/cortexa9/xil_mmu.c
    ${_sa}/arm/cortexa9/xl2cc_counter.c
    ${_sa}/arm/cortexa9/xtime_l.c
)
set(_standalone_cortexr5_sources
    ${_sa}/arm/cortexr5/sleep.c
    ${_sa}/arm/cortexr5/usleep.c
    ${_sa}/arm/cortexr5/xil_cache.c
    ${_sa}/arm/cortexr5/xtime_l.c
    ${_sa}/arm/cortexr5/platform/CortexR5/xil_mpu_r5.c
)
set(_standalone_cortexr52_sources
    ${_sa}/arm/cortexr5/sleep.c
    ${_sa}/arm/cortexr5/usleep.c
    ${_sa}/arm/cortexr5/xil_cache.c
    ${_sa}/arm/cortexr5/xtime_l.c
    ${_sa}/arm/cortexr5/platform/CortexR52/xil_mpu_r52.c
)
set(_standalone_armv8_32_sources
    ${_sa}/arm/ARMv8/32bit/sleep.c
    ${_sa}/arm/ARMv8/32bit/usleep.c
    ${_sa}/arm/ARMv8/32bit/xil_cache.c
    ${_sa}/arm/ARMv8/32bit/xil_mmu.c
    ${_sa}/arm/ARMv8/32bit/xtime_l.c
)

# per-arch startup (the crt feature)
set(_standalone_cortexa9_crt_sources
    ${_sa}/arm/cortexa9/gcc/asm_vectors.S
    ${_sa}/arm/cortexa9/gcc/boot.S
    ${_sa}/arm/cortexa9/gcc/cpu_init.S
    ${_sa}/arm/cortexa9/gcc/translation_table.S
    ${_sa}/arm/cortexa9/gcc/xil-crt0.S
)
set(_standalone_cortexr5_crt_sources
    ${_sa}/arm/cortexr5/gcc/asm_vectors.S
    ${_sa}/arm/cortexr5/gcc/boot.S
    ${_sa}/arm/cortexr5/gcc/cpu_init.S
    ${_sa}/arm/cortexr5/gcc/xil-crt0.S
)
set(_standalone_armv8_32_crt_sources
    ${_sa}/arm/ARMv8/32bit/gcc/asm_vectors.S
    ${_sa}/arm/ARMv8/32bit/gcc/boot.S
    ${_sa}/arm/ARMv8/32bit/gcc/cpu_init.S
    ${_sa}/arm/ARMv8/32bit/gcc/xil-crt0.S
    ${_sa}/arm/ARMv8/32bit/platform/ZynqMP/translation_table.S
)
set(_standalone_armv8_32_versal_crt_sources
    ${_sa}/arm/ARMv8/32bit/gcc/asm_vectors.S
    ${_sa}/arm/ARMv8/32bit/gcc/boot.S
    ${_sa}/arm/ARMv8/32bit/gcc/cpu_init.S
    ${_sa}/arm/ARMv8/32bit/gcc/xil-crt0.S
    ${_sa}/arm/ARMv8/32bit/platform/versal/translation_table.S
)

# --- explicit header lists (same no-GLOB policy as the sources) -------------

# arch-independent BSP core headers; the versal* subdirs are per-platform
# register maps with SAME-NAMED files (xil_error_node.h / xil_hw.h) — only
# the selected platform's copy is installed, a flat install of all three
# would overwrite them pairwise
set(_standalone_common_headers
    ${_sa}/common/pm_api_version.h
    ${_sa}/common/sleep.h
    ${_sa}/common/xbasic_types.h
    ${_sa}/common/xdebug.h
    ${_sa}/common/xenv_standalone.h
    ${_sa}/common/xenv.h
    ${_sa}/common/xil_assert.h
    ${_sa}/common/xil_cache_vxworks.h
    ${_sa}/common/xil_cryptoalginfo.h
    ${_sa}/common/xil_hal.h
    ${_sa}/common/xil_io.h
    ${_sa}/common/xil_macroback.h
    ${_sa}/common/xil_mem.h
    ${_sa}/common/xil_printf.h
    ${_sa}/common/xil_stdarg.h
    ${_sa}/common/xil_sutil.h
    ${_sa}/common/xil_testcache.h
    ${_sa}/common/xil_testio.h
    ${_sa}/common/xil_testmem.h
    ${_sa}/common/xil_types.h
    ${_sa}/common/xil_util.h
    ${_sa}/common/xplatform_info.h
    ${_sa}/common/xpm_init.h
    ${_sa}/common/xstatus.h
    ${_sa}/common/clocking/xil_clocking.h
    ${_sa}/common/intr/xinterrupt_wrap.h
)
set(_standalone_versal_error_headers ${_sa}/common/versal/xil_error_node.h ${_sa}/common/versal/xil_hw.h)
set(_standalone_versalnet_error_headers ${_sa}/common/versal_net/xil_error_node.h ${_sa}/common/versal_net/xil_hw.h)

# arm common headers (xpseudo_asm.h and xpm_counter.h are per-arch files;
# xpseudo_asm_gcc.h lives in the gcc compiler dir)
set(_standalone_arm_common_headers
    ${_sa}/arm/common/vectors.h
    ${_sa}/arm/common/xil_exception.h
    ${_sa}/arm/common/xil_sleeptimer.h
    ${_sa}/arm/common/xil_spinlock.h
    ${_sa}/arm/common/gcc/xpseudo_asm_gcc.h
)

# per-arch headers
set(_standalone_cortexa9_headers
    ${_sa}/arm/cortexa9/smc.h
    ${_sa}/arm/cortexa9/xcortexa9_config.h
    ${_sa}/arm/cortexa9/xcortexa9.h
    ${_sa}/arm/cortexa9/xil_cache_l.h
    ${_sa}/arm/cortexa9/xil_cache.h
    ${_sa}/arm/cortexa9/xil_errata.h
    ${_sa}/arm/cortexa9/xil_misc_psreset_api.h
    ${_sa}/arm/cortexa9/xil_mmu.h
    ${_sa}/arm/cortexa9/xl2cc_counter.h
    ${_sa}/arm/cortexa9/xl2cc.h
    ${_sa}/arm/cortexa9/xparameters_ps.h
    ${_sa}/arm/cortexa9/xpm_counter.h
    ${_sa}/arm/cortexa9/xpseudo_asm.h
    ${_sa}/arm/cortexa9/xreg_cortexa9.h
    ${_sa}/arm/cortexa9/xtime_l.h
)
set(_standalone_cortexr5_headers
    ${_sa}/arm/cortexr5/xil_cache.h
    ${_sa}/arm/cortexr5/xil_mmu.h
    ${_sa}/arm/cortexr5/xpm_counter.h
    ${_sa}/arm/cortexr5/xpseudo_asm.h
    ${_sa}/arm/cortexr5/xreg_cortexr5.h
    ${_sa}/arm/cortexr5/xtime_l.h
)
set(_standalone_cortexr5_core_headers
    ${_sa}/arm/cortexr5/platform/CortexR5/xcortexr5_config.h
    ${_sa}/arm/cortexr5/platform/CortexR5/xcortexr5.h
)
set(_standalone_cortexr52_core_headers
    ${_sa}/arm/cortexr5/platform/CortexR52/xcortexr52_config.h
    ${_sa}/arm/cortexr5/platform/CortexR52/xcortexr52.h
)
set(_standalone_armv8_32_headers
    ${_sa}/arm/ARMv8/32bit/xil_cache_l.h
    ${_sa}/arm/ARMv8/32bit/xil_cache.h
    ${_sa}/arm/ARMv8/32bit/xil_mmu.h
    ${_sa}/arm/ARMv8/32bit/xparameters_ps.h
    ${_sa}/arm/ARMv8/32bit/xpseudo_asm.h
    ${_sa}/arm/ARMv8/32bit/xreg_cortexa53.h
    ${_sa}/arm/ARMv8/32bit/xtime_l.h
)
set(_standalone_armv8_32_zynqmp_headers
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu0_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu1_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu2_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu3_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu4_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xddr_xmpu5_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xfpd_slcr_secure.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xfpd_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xfpd_xmpu_cfg.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xfpd_xmpu_sink.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xiou_secure_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xiou_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xlpd_slcr_secure.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xlpd_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xlpd_xppu_sink.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xlpd_xppu.h
    ${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP/xocm_xmpu_cfg.h
)
set(_standalone_armv8_32_versal_headers
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xfpd_slave_xmpu.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xfpd_slcr_secure.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xfpd_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xlpd_iou_secure_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xlpd_iou_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xlpd_slcr_secure.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xlpd_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xlpd_xppu.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xocm_xmpu.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xpmc_iou_secure_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xpmc_iou_slcr.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xpmc_xmpu.h
    ${_sa}/arm/ARMv8/includes_ps/platform/Versal/xpmc_xppu.h
)

set(XPAR_PS_INCLUDE "#include \"xparameters_ps.h\"")
# --- generated-header stand-ins for the lopper flow -------------------------
configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/lib/bsp/standalone/src/bspconfig.h.in"
    "${CMAKE_BINARY_DIR}/include/bspconfig.h"
)
configure_file("${CMAKE_CURRENT_LIST_DIR}/xmem_config.h.in" "${CMAKE_BINARY_DIR}/include/xmem_config.h" @ONLY)

set(_xlnx_includes
    "${CMAKE_BINARY_DIR}/include" # xparameters.h / bspconfig.h / xmem_config.h
    "${_sa}/common" # xparameters_custom.h lands here too
    "${_sa}/arm/common"
    "${_sa}/arm/common/gcc" # xpseudo_asm_gcc.h and the syscall stubs
)

# the sysmonpsv supply list is lopper-generated upstream (board rails); a
# generic stand-in rides next to the generated headers
file(
    COPY_FILE "${CMAKE_CURRENT_SOURCE_DIR}/xsysmonpsv_supplylist.h.in"
    "${CMAKE_BINARY_DIR}/include/xsysmonpsv_supplylist.h"
)
install(FILES "${CMAKE_BINARY_DIR}/include/xsysmonpsv_supplylist.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")

# --- assemble the standalone source set per target core ----------------------
set(_standalone_srcs ${_standalone_common_sources} ${_standalone_arm_common_sources})
if(XLNX_PLATFORM_WITH_SYSCALL)
    list(APPEND _standalone_srcs ${_standalone_syscall_sources})
endif()
set(_standalone_headers ${_standalone_common_headers} ${_standalone_arm_common_headers})

# the versal error-node register map is platform-scoped (same-named headers
# across the three subdirs)
if(XLNX_PLATFORM STREQUAL "versal")
    list(APPEND _standalone_headers ${_standalone_versal_error_headers})
elseif(XLNX_PLATFORM STREQUAL "versalnet")
    list(APPEND _standalone_headers ${_standalone_versalnet_error_headers})
endif()

if(XLNX_PLATFORM_ARCH STREQUAL "cortex-a9")
    list(APPEND _standalone_srcs ${_standalone_cortexa9_sources})
    if(XLNX_PLATFORM_WITH_CRT)
        list(APPEND _standalone_srcs ${_standalone_cortexa9_crt_sources})
    endif()
    list(APPEND _standalone_headers ${_standalone_cortexa9_headers})
    list(APPEND _xlnx_includes "${_sa}/arm/cortexa9")
elseif(XLNX_PLATFORM_ARCH STREQUAL "cortex-r52")
    list(APPEND _standalone_srcs ${_standalone_cortexr52_sources})
    if(XLNX_PLATFORM_WITH_CRT)
        list(APPEND _standalone_srcs ${_standalone_cortexr5_crt_sources})
    endif()
    list(APPEND _standalone_headers ${_standalone_cortexr5_headers} ${_standalone_cortexr52_core_headers})
    list(APPEND _xlnx_includes "${_sa}/arm/cortexr5" "${_sa}/arm/cortexr5/platform/CortexR52")
    file(COPY_FILE "${_sa}/arm/cortexr5/platform/CortexR52/xil_mpu_r52.h" "${CMAKE_BINARY_DIR}/include/xil_mpu.h")
    if(XLNX_PLATFORM MATCHES "^versal")
        file(
            COPY_FILE "${_sa}/arm/cortexr5/platform/versal/xparameters_ps.h"
            "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        )
    else()
        file(
            COPY_FILE "${_sa}/arm/cortexr5/platform/ZynqMP/xparameters_ps.h"
            "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        )
    endif()
    install(
        FILES "${CMAKE_BINARY_DIR}/include/xil_mpu.h" "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    )
elseif(XLNX_PLATFORM_ARCH STREQUAL "cortex-r5")
    # the per-core MPU implementation lives in platform/CortexR5 or
    # platform/CortexR52 (matching headers, renamed to xil_mpu.h as in
    # upstream standalone.tcl); the SoC platform dirs contribute the
    # register map header only — their mpu_r5.c overlaps the core one.
    # versal-net ships no own register map header — the versal one applies
    list(APPEND _standalone_srcs ${_standalone_cortexr5_sources})
    if(XLNX_PLATFORM_WITH_CRT)
        list(APPEND _standalone_srcs ${_standalone_cortexr5_crt_sources})
    endif()
    list(APPEND _standalone_headers ${_standalone_cortexr5_headers} ${_standalone_cortexr5_core_headers})
    list(APPEND _xlnx_includes "${_sa}/arm/cortexr5" "${_sa}/arm/cortexr5/platform/CortexR5")
    file(COPY_FILE "${_sa}/arm/cortexr5/platform/CortexR5/xil_mpu_r5.h" "${CMAKE_BINARY_DIR}/include/xil_mpu.h")
    if(XLNX_PLATFORM MATCHES "^versal")
        file(
            COPY_FILE "${_sa}/arm/cortexr5/platform/versal/xparameters_ps.h"
            "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        )
    else()
        file(
            COPY_FILE "${_sa}/arm/cortexr5/platform/ZynqMP/xparameters_ps.h"
            "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        )
    endif()
    install(
        FILES "${CMAKE_BINARY_DIR}/include/xil_mpu.h" "${CMAKE_BINARY_DIR}/include/xparameters_ps.h"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    )
elseif(XLNX_PLATFORM_ARCH MATCHES "^cortex-a(35|53|72|78)$")
    # aarch32: the PMU counter helper is aarch64-only upstream (its header
    # lives in the 64-bit tree) — drop it from the arm common set
    list(FILTER _standalone_srcs EXCLUDE REGEX "xpm_counter\\.c$")
    list(APPEND _standalone_srcs ${_standalone_armv8_32_sources})
    if(XLNX_PLATFORM_WITH_CRT)
        if(XLNX_PLATFORM MATCHES "^versal")
            list(APPEND _standalone_srcs ${_standalone_armv8_32_versal_crt_sources})
        else()
            list(APPEND _standalone_srcs ${_standalone_armv8_32_crt_sources})
        endif()
    endif()
    list(APPEND _standalone_headers ${_standalone_armv8_32_headers})
    list(APPEND _xlnx_includes "${_sa}/arm/ARMv8/32bit")
    if(XLNX_PLATFORM MATCHES "^versal")
        list(APPEND _standalone_headers ${_standalone_armv8_32_versal_headers})
        list(
            APPEND _xlnx_includes
            "${_sa}/arm/ARMv8/includes_ps/platform/Versal"
            "${_sa}/arm/ARMv8/32bit/platform/versal"
        )
    else()
        list(APPEND _standalone_headers ${_standalone_armv8_32_zynqmp_headers})
        list(
            APPEND _xlnx_includes
            "${_sa}/arm/ARMv8/includes_ps/platform/ZynqMP"
            "${_sa}/arm/ARMv8/32bit/platform/ZynqMP"
        )
    endif()
else()
    message(
        FATAL_ERROR
        "XLNX_PLATFORM_ARCH '${XLNX_PLATFORM_ARCH}' has no standalone BSP; valid cores: cortex-a9, cortex-r5/r52, cortex-a35/a53/a72/a78 (aarch32)"
    )
endif()

# --- sources that must stay ARM-state, unconditionally -----------------------
# Two families cannot follow ARM_NONE_EABI_INSTRUCTION_SET=thumb:
#  - the crt startup: the processor leaves reset in ARM state (SCTLR.T = 0),
#    so the vector table and boot code must be ARM instructions; the upstream
#    gcc flow relies on the per-profile default (no -mthumb in the toolchain)
#  - xil_spinlock.c: its 32-bit inline asm uses the strexeq conditional
#    suffix, which does not exist in Thumb (strex cannot take a condition and
#    is not allowed inside an IT block either)
# Forcing -marm on exactly these keeps the rest of the library following the
# requested instruction set; AAPCS interworking makes the mixed archive safe
set(_standalone_arm_state_sources ${_sa}/arm/common/xil_spinlock.c)
if(XLNX_PLATFORM_WITH_CRT)
    list(
        APPEND _standalone_arm_state_sources
        ${_standalone_cortexa9_crt_sources}
        ${_standalone_cortexr5_crt_sources}
        ${_standalone_armv8_32_crt_sources}
        ${_standalone_armv8_32_versal_crt_sources}
    )
    list(FILTER _standalone_arm_state_sources INCLUDE REGEX "(xil_spinlock\\.c|\\.S)$")
endif()
set_source_files_properties(${_standalone_arm_state_sources} PROPERTIES COMPILE_OPTIONS "-marm;-mno-thumb-interwork")
# --- the platform's PS drivers ----------------------------------------------
set(_driver_srcs)
set(_driver_inc_dirs)
foreach(_d IN LISTS XLNX_PS_DRIVERS)
    file(GLOB _d_srcs "${_drv}/${_d}/src/*.c" "${_drv}/${_d}/src/*/*.c")
    list(APPEND _driver_srcs ${_d_srcs})
    list(APPEND _driver_inc_dirs "${_drv}/${_d}/src")
    # composite drivers keep headers in subdirectories
    file(GLOB _d_subdirs LIST_DIRECTORIES true "${_drv}/${_d}/src/*")
    foreach(_sub IN LISTS _d_subdirs)
        if(IS_DIRECTORY "${_sub}")
            list(APPEND _driver_inc_dirs "${_sub}")
        endif()
    endforeach()
endforeach()

# --- one library, upstream's archive name -----------------------------------
add_library(xil STATIC ${_standalone_srcs} "${_drv}/common/src/xbasic_types.c" ${_driver_srcs})
foreach(_inc "${_drv}/common/src" ${_driver_inc_dirs} ${_xlnx_includes})
    target_include_directories(xil PUBLIC "$<BUILD_INTERFACE:${_inc}>")
endforeach()
target_include_directories(xil PUBLIC "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
set_target_properties(xil PROPERTIES EXPORT_NAME "xil")

# --- install: headers flat (the Xilinx BSP layout), the archive, the export -
# the explicit standalone header set from the lists above
install(FILES ${_standalone_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
# drivers/common headers minus the five that duplicate the standalone BSP's
# same-named copies (xbasic_types/xdebug/xenv*/xstatus — the standalone
# versions win; xparameters.h is removed at configure time already)
set(_drivers_common_headers
    ${_drv}/common/src/xenv_linux.h
    ${_drv}/common/src/xenv_none.h
    ${_drv}/common/src/xenv_vxworks.h
    ${_drv}/common/src/xutil.h
    ${_drv}/common/src/xversion.h
)
install(FILES ${_drivers_common_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
foreach(_d IN LISTS XLNX_PS_DRIVERS)
    file(GLOB _d_headers "${_drv}/${_d}/src/*.h" "${_drv}/${_d}/src/*/*.h")
    install(FILES ${_d_headers} DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
endforeach()
install(
    FILES
        "${CMAKE_BINARY_DIR}/include/xparameters.h"
        "${CMAKE_BINARY_DIR}/include/bspconfig.h"
        "${CMAKE_BINARY_DIR}/include/xmem_config.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)

install(TARGETS xil EXPORT xlnx-embeddedsw-targets ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")

install(
    EXPORT xlnx-embeddedsw-targets
    FILE xlnx-embeddedsw-targets.cmake
    NAMESPACE unofficial::xlnx::
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}"
)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${PROJECT_NAME}Config.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
    INSTALL_DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
    # the consuming project's CMAKE_SIZEOF_VOID_P need not match the machine
    # that generated the port (bare-metal ARM cross builds)
    ARCH_INDEPENDENT
)

install(
    FILES
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}Config.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}ConfigVersion.cmake"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}"
)
