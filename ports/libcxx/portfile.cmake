# libc++ built through LLVM's "runtimes" bootstrap. On bare-metal ARM it binds
# to this overlay's picolibc (the picolibc feature, default there) or to the
# toolchain's bundled newlib (libcxx[core]); on hosted targets it binds to the
# platform C library. LLVM 19 headers query __has_feature unguarded (GCC only
# provides it from 14.1), and LLVM's own CI builds the runtimes with gcc-14.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

# cross builds produce target-architecture objects on the build host
if(VCPKG_CROSSCOMPILING)
    set(VCPKG_POLICY_SKIP_ARCHITECTURE_CHECK enabled)
endif()

vcpkg_cmake_get_vars(cmake_vars_file)
include("${cmake_vars_file}")

if("${VCPKG_DETECTED_CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    if(
        "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_LESS "14.0.0"
        OR "${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}" VERSION_GREATER_EQUAL "15.0.0"
    )
        message(
            FATAL_ERROR
            "Detected gcc ${VCPKG_DETECTED_CMAKE_CXX_COMPILER_VERSION}, llvm ${VERSION} only support gcc 14, (see llvm ci workflow)"
        )
    endif()
endif()
# LLVM's CMake find_package(Python3 COMPONENTS Interpreter); provide a
# vcpkg-managed interpreter instead of relying on whatever the host PATH has
vcpkg_find_acquire_program(PYTHON3)
get_filename_component(PYTHON3_DIR "${PYTHON3}" DIRECTORY)
vcpkg_add_to_path(PREPEND "${PYTHON3_DIR}")

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO llvm/llvm-project
    REF llvmorg-19.1.7
    SHA512
        775a3f7cdcc71c7a104f25d33094d82534f4d9fe0a227adeab12c51d3d579f7fdae2b8ba78c9c30b59ee55934d542241c8d2a090215adf14678354bd83aec9c7
    HEAD_REF main
    PATCHES patches/0001-ctime-timespec-get-guard.patch patches/0002-libcxxabi-empty-thread-api-defines.patch
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES exceptions WITH_EXCEPTIONS rtti WITH_RTTI thread WITH_THREAD picolibc WITH_PICOLIBC
)

set(_libcxx_runtimes libcxx;libcxxabi)
set(_libcxx_options
    -DLIBCXX_ENABLE_SHARED=OFF
    -DLIBCXXABI_ENABLE_SHARED=OFF
    -DLIBCXX_ENABLE_THREADS=${WITH_THREAD}
    -DLIBCXX_HAS_EXTERNAL_THREAD_API=${WITH_THREAD}
    -DLIBCXXABI_ENABLE_THREADS=${WITH_THREAD}
    -DLIBCXXABI_HAS_EXTERNAL_THREAD_API=${WITH_THREAD}
    -DLIBCXX_ENABLE_MONOTONIC_CLOCK=${WITH_THREAD}
    -DLIBCXX_ENABLE_FILESYSTEM=OFF
    -DLIBCXX_ENABLE_LOCALIZATION=OFF
    -DLIBCXX_ENABLE_RANDOM_DEVICE=OFF
    -DLIBCXX_ENABLE_UNICODE=OFF
    -DLIBCXX_ENABLE_TIME_ZONE_DATABASE=OFF
    -DLIBCXX_INCLUDE_BENCHMARKS=OFF
)
if(VCPKG_DETECTED_CMAKE_SYSTEM_NAME STREQUAL "Generic")
    # bare-metal: no OS below the C library, and nothing can link executables
    # during configure (the picolibc dependency stays lean, no semihost
    # syscalls) — archive-only compiler checks
    list(APPEND _libcxx_options -DLIBCXXABI_BAREMETAL=ON -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY)
endif()

if(WITH_EXCEPTIONS)
    list(PREPEND _libcxx_runtimes libunwind)
    list(
        APPEND _libcxx_options
        -DLIBCXX_ENABLE_EXCEPTIONS=ON
        -DLIBCXXABI_ENABLE_EXCEPTIONS=ON
        -DLIBCXXABI_USE_LLVM_UNWINDER=ON
        -DLIBCXXABI_ENABLE_STATIC_UNWINDER=ON
        # BUILD_SHARED_LIBS=OFF (from the static linkage) would also flip
        # libunwind's untyped unwind_shared target to STATIC, colliding with
        # unwind_static on lib/libunwind.a ("multiple rules generate")
        -DLIBUNWIND_ENABLE_SHARED=OFF
        -DLIBUNWIND_ENABLE_THREADS=OFF
    )
    if(VCPKG_DETECTED_CMAKE_SYSTEM_NAME STREQUAL "Generic")
        list(APPEND _libcxx_options -DLIBUNWIND_IS_BAREMETAL=ON -DLIBUNWIND_REMEMBER_HEAP_ALLOC=ON)
    endif()
else()
    list(
        APPEND _libcxx_options
        -DLIBCXX_ENABLE_EXCEPTIONS=OFF
        -DLIBCXXABI_ENABLE_EXCEPTIONS=OFF
        -DLIBCXXABI_USE_LLVM_UNWINDER=OFF
    )
endif()
if(WITH_RTTI)
    list(APPEND _libcxx_options -DLIBCXX_ENABLE_RTTI=ON)
else()
    list(APPEND _libcxx_options -DLIBCXX_ENABLE_RTTI=OFF)
endif()
# a list-valued cache variable must cross vcpkg_cmake_configure's argument
# assembly with its semicolons escaped (same trick the helper itself uses for
# VCPKG_TARGET_ARCHITECTURE); a plain "${_libcxx_runtimes}" would split into two
# command-line arguments
list(JOIN _libcxx_runtimes "\\;" _runtimes_arg)
list(APPEND _libcxx_options "-DLLVM_ENABLE_RUNTIMES=${_runtimes_arg}" "-DPython3_EXECUTABLE=${PYTHON3}")

# GNU toolchains need flag surgery; MSVC and clang need none of this
if("${VCPKG_DETECTED_CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    # picolibc's installed specs + prefix route the build at the picolibc
    # port's headers instead of the toolchain's bundled newlib (same contract
    # as unofficial::picolibc). Space-separated, not a CMake list: these are
    # plain flag strings and a semicolon would survive as a literal ';' inside
    # one gcc argument ("cannot read spec file 'a;b'")
    if(WITH_PICOLIBC)
        set(_picolibc_flags
            "--specs=${CURRENT_INSTALLED_DIR}/lib/picolibc.specs --picolibc-prefix=${CURRENT_INSTALLED_DIR}"
        )
        set(VCPKG_C_FLAGS "${VCPKG_C_FLAGS} ${_picolibc_flags}")
        set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} ${_picolibc_flags}")
        set(LIBCXX_PICOLIBC_FIND_DEP "find_dependency(picolibc CONFIG)")
    endif()
    # newlib-family wchar.h hides FILE behind POSIX visibility, and libc++'s
    # <cwchar> needs it — applies to picolibc and the bundled newlib alike
    if(WITH_PICOLIBC OR VCPKG_DETECTED_CMAKE_SYSTEM_NAME STREQUAL "Generic")
        set(VCPKG_C_FLAGS "${VCPKG_C_FLAGS} -D_DEFAULT_SOURCE")
        set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} -D_DEFAULT_SOURCE")
    endif()
    # <ctime>'s "using ::timespec_get" is a hard using on GCC (the
    # using_if_exists attribute is clang-only), and the toolchain's bundled
    # newlib predates timespec_get; picolibc (and glibc) have it
    if(NOT WITH_PICOLIBC AND VCPKG_DETECTED_CMAKE_SYSTEM_NAME STREQUAL "Generic")
        set(VCPKG_C_FLAGS "${VCPKG_C_FLAGS} -D_LIBCPP_HAS_NO_TIMESPEC_GET")
        set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} -D_LIBCPP_HAS_NO_TIMESPEC_GET")
    endif()
    # -frtti always: the arm-none-eabi chainload toolchain seeds -fno-rtti,
    # but libc++abi's private_typeinfo.cpp implements dynamic_cast/typeid and
    # must keep RTTI (harmless where no seed exists); LIBCXX_ENABLE_RTTI=OFF
    # re-adds -fno-rtti for the libc++ sources itself
    set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} -frtti")
    if(WITH_EXCEPTIONS)
        # re-enable the exception tables the chainload seed disables along
        # with exceptions (-fno-exceptions -fno-unwind-tables)
        set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} -fexceptions -funwind-tables -fuse-cxa-atexit")
    endif()
    if(WITH_THREAD)
        # threads force LIBCXX_ENABLE_MONOTONIC_CLOCK=ON (__config hard-errors
        # on _LIBCPP_HAS_NO_MONOTONIC_CLOCK with threads), and chrono.cpp takes
        # its clock_gettime branch only when _POSIX_TIMERS>0 — picolibc defines
        # that macro solely in its __rtems__ block, and time.h:151 additionally
        # hides CLOCK_MONOTONIC unless _POSIX_MONOTONIC_CLOCK is defined. Both
        # clocks are provided at link time by libcxx-threadx's clock_gettime.
        # Never -D_LIBCPP_HAS_CLOCK_GETTIME itself: chrono.cpp #defines it,
        # recreating the redefinition the 0002 patch removes.
        set(VCPKG_C_FLAGS "${VCPKG_C_FLAGS} -D_POSIX_TIMERS=200112L -D_POSIX_MONOTONIC_CLOCK=200112L")
        set(VCPKG_CXX_FLAGS "${VCPKG_CXX_FLAGS} -D_POSIX_TIMERS=200112L -D_POSIX_MONOTONIC_CLOCK=200112L")
        set(LIBCXX_THREAD_FIND_DEF "find_dependency(libcxx-threadx CONFIG)")
        set(LIBCXX_THREAD_EXTERNAL_PACKAGE_NAME "libcxx-threadx::libcxx-threadx")
    endif()
endif()

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}/runtimes" OPTIONS ${_libcxx_options})

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/libcxxConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/libcxxConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/libcxx/LICENSE.TXT" "${SOURCE_PATH}/libcxxabi/LICENSE.TXT")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
