# libc++ for bare-metal ARM, built through LLVM's "runtimes" bootstrap against
# this overlay's picolibc. 18.1.x is the newest LLVM whose headers still accept
# GCC 13 (the Arm GNU Toolchain this overlay chains): LLVM 19 uses
# __has_feature unguarded, which only GCC 15 provides.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

# ARM objects on an x86 host trip the post-build architecture check.
set(VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK enabled)

if(NOT VCPKG_CHAINLOAD_TOOLCHAIN_FILE MATCHES "arm-none-eabi")
    message(
        FATAL_ERROR
        "libcxx needs a triplet that chains the arm-none-eabi-gcc toolchain, such as arm-none-baremetal"
    )
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO llvm/llvm-project
    REF llvmorg-18.1.8
    SHA512
        00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
    HEAD_REF main
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        exceptions LIBCXX_PORT_EXCEPTIONS
        rtti LIBCXX_PORT_RTTI
)

set(_runtimes libcxx;libcxxabi)
set(_options
    -DLIBCXX_ENABLE_SHARED=OFF
    -DLIBCXXABI_ENABLE_SHARED=OFF
    -DLIBCXX_ENABLE_THREADS=OFF
    -DLIBCXXABI_ENABLE_THREADS=OFF
    -DLIBCXX_ENABLE_MONOTONIC_CLOCK=OFF
    -DLIBCXX_ENABLE_FILESYSTEM=OFF
    -DLIBCXX_ENABLE_LOCALIZATION=OFF
    -DLIBCXX_ENABLE_RANDOM_DEVICE=OFF
    -DLIBCXX_INCLUDE_BENCHMARKS=OFF
    -DLIBCXXABI_BAREMETAL=ON
)
if(LIBCXX_PORT_EXCEPTIONS)
    list(PREPEND _runtimes libunwind)
    list(APPEND _options
        -DLIBCXX_ENABLE_EXCEPTIONS=ON
        -DLIBCXXABI_ENABLE_EXCEPTIONS=ON
        -DLIBCXXABI_USE_LLVM_UNWINDER=ON
        -DLIBCXXABI_ENABLE_STATIC_UNWINDER=ON
        -DLIBUNWIND_ENABLE_THREADS=OFF
        -DLIBUNWIND_IS_BAREMETAL=ON
        -DLIBUNWIND_REMEMBER_HEAP_ALLOC=ON
    )
else()
    list(APPEND _options
        -DLIBCXX_ENABLE_EXCEPTIONS=OFF
        -DLIBCXXABI_ENABLE_EXCEPTIONS=OFF
        -DLIBCXXABI_USE_LLVM_UNWINDER=OFF
    )
endif()
if(LIBCXX_PORT_RTTI)
    list(APPEND _options -DLIBCXX_ENABLE_RTTI=ON)
else()
    list(APPEND _options -DLIBCXX_ENABLE_RTTI=OFF)
endif()
list(APPEND _options "-DLLVM_ENABLE_RUNTIMES=${_runtimes}")

# Flags appended to the chainloaded toolchain's CMAKE_*_FLAGS_INIT seed via
# VCPKG_C/CXX_FLAGS (vcpkg_cmake_configure folds them into CMAKE_*_FLAGS):
# - picolibc's installed specs + prefix route the build at the picolibc port's
#   headers instead of the toolchain's bundled newlib (same contract as
#   unofficial::picolibc).
# - -D_DEFAULT_SOURCE: strict -std dialects hide FILE in newlib-family
#   wchar.h behind POSIX visibility, and libc++'s <cwchar> needs it.
# - -frtti always: the toolchain seeds -fno-rtti, but libc++abi's
#   private_typeinfo.cpp implements dynamic_cast/typeid and must keep RTTI;
#   LIBCXX_ENABLE_RTTI=OFF re-adds -fno-rtti for the libc++ sources itself.
# - the exceptions feature re-enables exception tables, which the toolchain
#   seed disables along with exceptions (-fno-exceptions -fno-unwind-tables).
set(_picolibc_flags
    "--specs=${CURRENT_INSTALLED_DIR}/lib/picolibc.specs"
    "--picolibc-prefix=${CURRENT_INSTALLED_DIR}"
    "-D_DEFAULT_SOURCE"
)
set(VCPKG_C_FLAGS "${VCPKG_C_FLAGS} ${_picolibc_flags}")
set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} ${_picolibc_flags} -frtti")
if(LIBCXX_PORT_EXCEPTIONS)
    string(APPEND VCPKG_CXX_FLAGS " -fexceptions -funwind-tables -fuse-cxa-atexit")
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}/runtimes"
    OPTIONS ${FEATURE_OPTIONS} ${_options}
)

vcpkg_cmake_install()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(
    FILE_LIST
        "${SOURCE_PATH}/libcxx/LICENSE.TXT"
        "${SOURCE_PATH}/libcxxabi/LICENSE.TXT"
)
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/libcxxConfig.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
