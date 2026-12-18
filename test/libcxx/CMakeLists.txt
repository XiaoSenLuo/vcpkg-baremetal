cmake_minimum_required(VERSION 3.20)
project(libcxx_test C CXX)

find_package(picolibc CONFIG REQUIRED)
find_package(libcxx CONFIG REQUIRED)

# test-core (newlib backend) is compile-only: libc++ built against the
# toolchain's newlib headers cannot share an image with the picolibc runtime
# the demo links (different reentrancy globals, _impure_ptr). Every other
# preset builds and runs the semihosting demo.
if("test-core" IN_LIST VCPKG_MANIFEST_FEATURES)
    add_library(app OBJECT main.cpp)
else()
    add_executable(app main.cpp)
    set_target_properties(app PROPERTIES SUFFIX ".elf")
endif()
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
# The exceptions build also needs the ARM.exidx/extab sections bounded by
# __exidx_start/__exidx_end: picolibc's C++ linker script variant provides
# them (an explicit -T makes picolibc.specs' %{!T:} skip its default script).
if("test-exceptions" IN_LIST VCPKG_MANIFEST_FEATURES OR "test-exceptions-rtti" IN_LIST VCPKG_MANIFEST_FEATURES)
    target_compile_definitions(app PRIVATE LIBCXX_TEST_EXCEPTIONS)
    target_compile_options(app PRIVATE -fexceptions -funwind-tables)
    target_link_options(app PRIVATE "-T${PICOLIBC_PREFIX}/lib/picolibcpp.ld")
endif()
if("test-rtti" IN_LIST VCPKG_MANIFEST_FEATURES OR "test-exceptions-rtti" IN_LIST VCPKG_MANIFEST_FEATURES)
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
