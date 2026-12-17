cmake_minimum_required(VERSION 3.20)
project(template_test C)

find_package(picolibc CONFIG REQUIRED)

add_executable(app main.c)
set_target_properties(app PROPERTIES SUFFIX ".elf")

# picolibc.ld's default memory map (flash 0x10000000) does not match the QEMU
# mps2-an386 board (code SRAM at 0, data SRAM at 0x20000000, 4 MB each);
# override the regions through the linker script's defsym hooks.
target_link_options(app PRIVATE
    "-Wl,--defsym=__flash=0x00000000"
    "-Wl,--defsym=__flash_size=0x00400000"
    "-Wl,--defsym=__ram=0x20000000"
    "-Wl,--defsym=__ram_size=0x00400000"
)

# unofficial::picolibc adds -nostdlib -nostartfiles, so picolibc's semihosting
# crt0 variant and OS library are linked explicitly (ports/picolibc/usage).
target_link_libraries(app PRIVATE
    -Wl,-u,_start
    -lcrt0-semihost
    unofficial::picolibc
    -lsemihost
)

# Variant gating: VCPKG_MANIFEST_FEATURES carries the preset-selected
# test-features; gate variant-specific sources and definitions on membership,
# e.g. for a build-tier variant without a runtime OS layer:
#
# if("test-posix-console" IN_LIST VCPKG_MANIFEST_FEATURES)
#     target_sources(app PRIVATE posix_stub.c)
# endif()
