cmake_minimum_required(VERSION 3.20)
project(picolibc_test C)

find_package(picolibc CONFIG REQUIRED)

set(_test_features "${VCPKG_MANIFEST_FEATURES}")

add_executable(app)
set_target_properties(app PROPERTIES SUFFIX ".elf")

set(_runtime_tier 1)
if("test-posix-console" IN_LIST _test_features OR "test-io-wchar" IN_LIST _test_features)
    set(_runtime_tier 0)
endif()

if(_runtime_tier)
    target_sources(app PRIVATE main.c)
    # Semihosting runtime variants: picolibc's interface target adds
    # -nostdlib -nostartfiles, so the semihosting crt0 variant and OS library
    # are linked explicitly (ports/picolibc/usage). picolibc.ld's default
    # memory map (flash 0x10000000) does not match the QEMU mps2-an386 board
    # (code SRAM at 0, data SRAM at 0x20000000, 4 MB each); override the
    # regions through the linker script's defsym hooks.
    target_link_libraries(app PRIVATE
        -Wl,-u,_start
        -lcrt0-semihost
        unofficial::picolibc
        -lsemihost
    )
    target_link_options(app PRIVATE
        "-Wl,--defsym=__flash=0x00000000"
        "-Wl,--defsym=__flash_size=0x00400000"
        "-Wl,--defsym=__ram=0x20000000"
        "-Wl,--defsym=__ram_size=0x00400000"
    )
else()
    # Build-tier variants without an OS layer: api_smoke.c checks the
    # header/ABI surface and posix_stub.c provides the entry point and POSIX
    # symbols as plain objects (archive scan order cannot break resolution).
    target_sources(app PRIVATE api_smoke.c posix_stub.c)
    target_link_libraries(app PRIVATE unofficial::picolibc)
endif()

if("test-malloc" IN_LIST _test_features)
    target_compile_definitions(app PRIVATE PICOLIBC_TEST_MALLOC_ABORT=1)
endif()

if("test-io-wchar" IN_LIST _test_features)
    target_compile_definitions(app PRIVATE PICOLIBC_TEST_WCHAR=1)
endif()
