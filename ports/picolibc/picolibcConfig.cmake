# picolibc consumer package: provides unofficial::picolibc, an interface target
# carrying the compiler and linker flags that replace the C library bundled
# with the arm-none-eabi toolchain (newlib).
include_guard(GLOBAL)

set(PICOLIBC_VERSION "1.8.12")

get_filename_component(PICOLIBC_PREFIX "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)

execute_process(
    COMMAND
    "${CMAKE_C_COMPILER}"
    -print-file-name=include
    OUTPUT_VARIABLE
    _picolibc_gcc_include
    OUTPUT_STRIP_TRAILING_WHITESPACE
    RESULT_VARIABLE
    _picolibc_gcc_include_result
)
if(NOT _picolibc_gcc_include_result EQUAL 0 OR "${_picolibc_gcc_include}" STREQUAL "include")
    message(FATAL_ERROR "picolibc: could not query the arm-none-eabi-gcc include directory")
endif()
set(_gcc_includes "")
foreach(inc IN LISTS _picolibc_gcc_include)
    cmake_path(ABSOLUTE_PATH inc NORMALIZE OUTPUT_VARIABLE abs_inc)
    list(APPEND _gcc_includes "${abs_inc}")
endforeach()
# per-configuration specs: the debug specs routes the linker's -L search into
# debug/lib, so multi-config generators link the debug archives for Debug.
# _SPECS_, not _LIBRARY_: these point at a specs file, and projects consuming
# <pkg>_LIBRARY_RELEASE/_DEBUG variables directly would expect an archive.
# find_file, not find_library: a literal file name with an extension; and no
# select_library_configurations either: its optimized/debug keyword list is
# only consumable by target_link_libraries, while the specs feeds an option
# string -- build the config generator expression by hand
find_file(picolibc_SPECS_RELEASE NAMES picolibc.specs PATHS "${PICOLIBC_PREFIX}/lib" NO_DEFAULT_PATH)
find_file(picolibc_SPECS_DEBUG NAMES picolibc.specs PATHS "${PICOLIBC_PREFIX}/debug/lib" NO_DEFAULT_PATH)
# not found library that debug build type, fallback to release
if(NOT picolibc_SPECS_DEBUG)
    set(picolibc_SPECS_DEBUG "${picolibc_SPECS_RELEASE}")
endif()

if(picolibc_SPECS_DEBUG AND NOT picolibc_SPECS_DEBUG STREQUAL picolibc_SPECS_RELEASE)
    set(PICOLIBC_SPECS "$<$<CONFIG:Debug>:${picolibc_SPECS_DEBUG}>$<$<NOT:$<CONFIG:Debug>>:${picolibc_SPECS_RELEASE}>")
else()
    set(PICOLIBC_SPECS "${picolibc_SPECS_RELEASE}")
endif()

if(NOT PICOLIBC_SPECS)
    set(picolibc_FOUND FALSE)
    set(PICOLIBC_FOUND FALSE)
    unset(PICOLIBC_PREFIX)
    return()
endif()

mark_as_advanced(picolibc_SPECS_RELEASE picolibc_SPECS_DEBUG)

if(NOT TARGET unofficial::picolibc)
    add_library(unofficial::picolibc INTERFACE IMPORTED)
    # -nostdinc drops every default include directory, the toolchain's newlib
    # headers among them. The specs file adds picolibc's own headers back; the
    # GCC headers that -nostdinc removed along with newlib are re-added by hand.
    # PICOLIBC_SPECS carries a config generator expression (debug specs for Debug).
    target_compile_options(
        unofficial::picolibc
        INTERFACE
            "-nostdinc"
            "-isystem"
            "${_gcc_includes}"
            "--specs=${PICOLIBC_SPECS}"
            "--picolibc-prefix=${PICOLIBC_PREFIX}"
            "--sysroot=${PICOLIBC_PREFIX}"
    )
    target_link_options(
        unofficial::picolibc
        INTERFACE
            "--specs=${PICOLIBC_SPECS}"
            "--picolibc-prefix=${PICOLIBC_PREFIX}"
            "--sysroot=${PICOLIBC_PREFIX}"
            "-nostdlib"
            "-nostartfiles"
    )
    target_include_directories(unofficial::picolibc INTERFACE "${PICOLIBC_PREFIX}/include")
    # libc and the libm stub come from picolibc and are found through the
    # specs search paths; libgcc comes from the toolchain. No startup code and
    # no OS interface are linked: real SDKs provide both (their own CRT and a
    # minimal POSIX/OS API on top of it). Applications without an SDK can link
    # picolibc's own crt0 and semihost libraries themselves (see usage).
    target_link_libraries(unofficial::picolibc INTERFACE "-lc" "-lm" "-lgcc")
endif()

unset(_picolibc_gcc_include)
unset(_picolibc_gcc_include_result)

set(picolibc_FOUND TRUE)
set(PICOLIBC_FOUND TRUE)
