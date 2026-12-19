cmake_minimum_required(VERSION 3.20)
project(threadx_test C ASM)

find_package(picolibc CONFIG REQUIRED)
find_package(threadx CONFIG REQUIRED)

# The kernel demo is upstream samples/demo_threadx.c adapted for a bounded,
# self-verifying run; every ThreadX-based variant needs the consumer-side
# _tx_initialize_low_level (chip-specific by design, see the port's usage)
# and the SysTick binding in tx_systick.c (per-arch correct encodings).
set(APP_SOURCES main.c tx_initialize_low_level.S tx_systick.c)
if("test-freertos" IN_LIST VCPKG_MANIFEST_FEATURES)
    set(APP_SOURCES freertos_demo.c tx_initialize_low_level.S tx_systick.c)
elseif("test-posix" IN_LIST VCPKG_MANIFEST_FEATURES)
    set(APP_SOURCES posix_demo.c tx_initialize_low_level.S tx_systick.c)
endif()

add_executable(app ${APP_SOURCES})
set_target_properties(app PROPERTIES SUFFIX ".elf")

# picolibc.ld's default memory map (flash 0x10000000) does not match the QEMU
# mps2 boards. The mps2-an386 CPU (M4) resets fetching the vector table from
# 0x00000000 with SRAM at 0x20000000. The mps2-an505 CPU (M33, ARMv8-M with
# security) resets in the secure state: its 4 MB SSRAM is at 0x10000000 (the
# secure MPC alias — code and data both live there) and a separate 2 MB SRAM
# bank sits at 0x28000000, so the image links flash=0x10000000, ram=0x28000000
# (QEMU info mtree verified; 0x30000000 is merely an alias window of the NS
# region and is not backed there). Presets select via the three variables.
set(THREADX_TEST_FLASH_BASE "0x00000000" CACHE STRING "flash base address for the QEMU machine")
set(THREADX_TEST_RAM_BASE "0x20000000" CACHE STRING "ram base address for the QEMU machine")
set(THREADX_TEST_RAM_SIZE "0x00400000" CACHE STRING "ram size for the QEMU machine")
target_link_options(app PRIVATE
    "-Wl,--defsym=__flash=${THREADX_TEST_FLASH_BASE}"
    "-Wl,--defsym=__flash_size=0x00400000"
    "-Wl,--defsym=__ram=${THREADX_TEST_RAM_BASE}"
    "-Wl,--defsym=__ram_size=${THREADX_TEST_RAM_SIZE}")

# unofficial::picolibc adds -nostdlib -nostartfiles, so picolibc's semihosting
# crt0 variant and OS library are linked explicitly (ports/picolibc/usage);
# the threadx archive comes before the C library so its libc references
# resolve against the later archive. -u,__interrupt_vector pulls in the weak
# vector table (interrupt.c.o, placed at flash start by picolibc.ld's
# KEEP(*(.text.init.enter))); its handler slots are weak arm_*_isr symbols
# that tx_initialize_low_level.S overrides — without the -u the member stays
# in the archive and QEMU silently synthesizes boot vectors whose exception
# slots hardfault on the first PendSV.
target_link_libraries(app PRIVATE
    -Wl,-u,_start
    -Wl,-u,__interrupt_vector
    -lcrt0-semihost
    unofficial::azrtos::threadx
    unofficial::picolibc
    -lsemihost)

if("test-freertos" IN_LIST VCPKG_MANIFEST_FEATURES)
    target_link_libraries(app PRIVATE unofficial::azrtos::freertos-threadx)
endif()
if("test-posix" IN_LIST VCPKG_MANIFEST_FEATURES)
    target_link_libraries(app PRIVATE unofficial::azrtos::posix-threadx)
endif()
