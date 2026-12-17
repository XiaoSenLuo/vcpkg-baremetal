cmake_minimum_required(VERSION 3.20)
project(libcxx_test C CXX)

find_package(picolibc CONFIG REQUIRED)
find_package(libcxx CONFIG REQUIRED)

add_executable(app main.cpp)
set_target_properties(app PROPERTIES SUFFIX ".elf")
set_target_properties(app PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)

# picolibc.ld's default memory map (flash 0x10000000) does not match the QEMU
# mps2-an386 board (code SRAM at 0, data SRAM at 0x20000000, 4 MB each);
# override the regions through the linker script's defsym hooks.
target_link_options(app PRIVATE
    "-Wl,--defsym=__flash=0x00000000"
    "-Wl,--defsym=__flash_size=0x00400000"
    "-Wl,--defsym=__ram=0x20000000"
    "-Wl,--defsym=__ram_size=0x00400000"
)

# The triplet toolchain compiles C++ with -fno-exceptions -fno-rtti, matching
# the default libcxx build; the presets that installed the exceptions/rtti
# features re-enable the matching compiler switches and demo sections here.
if("test-exceptions" IN_LIST VCPKG_MANIFEST_FEATURES)
    target_compile_definitions(app PRIVATE LIBCXX_TEST_EXCEPTIONS)
    target_compile_options(app PRIVATE -fexceptions -funwind-tables)
endif()
if("test-rtti" IN_LIST VCPKG_MANIFEST_FEATURES)
    target_compile_definitions(app PRIVATE LIBCXX_TEST_RTTI)
    target_compile_options(app PRIVATE -frtti)
endif()

# unofficial::picolibc adds -nostdlib -nostartfiles, so picolibc's semihosting
# crt0 variant and OS library are linked explicitly (ports/picolibc/usage);
# unofficial::libcxx carries -nostdinc++, the libc++ headers and both archives.
target_link_libraries(app PRIVATE
    -Wl,-u,_start
    -lcrt0-semihost
    unofficial::libcxx
    unofficial::picolibc
    -lsemihost
)
