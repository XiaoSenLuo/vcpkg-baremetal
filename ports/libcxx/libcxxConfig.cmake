# libcxx consumer package: provides unofficial::libcxx, an interface target
# that compiles with this port's libc++ headers (installed under include/c++/v1)
# instead of the toolchain's bundled libstdc++, and links the libc++ and
# libc++abi static archives. Link picolibc alongside as usual (picolibc usage).

set(LIBCXX_VERSION "18.1.8")

get_filename_component(LIBCXX_PREFIX "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)

# libunwind.a is only installed when the exceptions feature was selected.
if(EXISTS "${LIBCXX_PREFIX}/lib/libunwind.a")
    set(LIBCXX_EXCEPTIONS TRUE)
else()
    set(LIBCXX_EXCEPTIONS FALSE)
endif()

# Single-config consumers: pick the debug archives when building Debug and the
# port installed them; otherwise the release ones.
set(LIBCXX_IS_DEBUG FALSE)
if(DEFINED CMAKE_BUILD_TYPE AND CMAKE_BUILD_TYPE MATCHES "Debug"
   AND EXISTS "${LIBCXX_PREFIX}/debug/lib/libc++.a")
    set(LIBCXX_IS_DEBUG TRUE)
endif()
if(LIBCXX_IS_DEBUG)
    set(LIBCXX_LIB_DIR "${LIBCXX_PREFIX}/debug/lib")
else()
    set(LIBCXX_LIB_DIR "${LIBCXX_PREFIX}/lib")
endif()

if(NOT TARGET unofficial::libcxx)
    add_library(unofficial::libcxx INTERFACE IMPORTED)
    # -nostdinc++ drops the toolchain's libstdc++ headers; the port's libc++
    # headers come back through the include directory (a SYSTEM dir, so
    # -nostdinc++ suppressing the default include paths does not affect it).
    target_compile_options(unofficial::libcxx INTERFACE "-nostdinc++")
    target_include_directories(unofficial::libcxx SYSTEM INTERFACE "${LIBCXX_PREFIX}/include/c++/v1")
    # Full archive paths keep the link independent of -L search order; libc++
    # before libc++abi, whose EH/ABI symbols libc++ references.
    target_link_libraries(unofficial::libcxx INTERFACE
        "${LIBCXX_LIB_DIR}/libc++.a"
        "${LIBCXX_LIB_DIR}/libc++abi.a"
    )
endif()

set(LIBCXX_FOUND TRUE)
