# The specs file is generated for the install tree and nothing is written into
# the compiler installation, so picolibc installs like any other port.

set(VCPKG_POLICY_ALLOW_RESTRICTED_HEADERS enabled)

if(NOT VCPKG_CHAINLOAD_TOOLCHAIN_FILE MATCHES "arm-none-eabi")
    message(
        FATAL_ERROR
        "picolibc needs a triplet that chains the arm-none-eabi-gcc toolchain, such as arm-neon-baremetal"
    )
endif()

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO picolibc/picolibc
    REF 2ae376c6cdf4fef90ca2388ecf7a07457fa63cff # 1.8.12
    SHA512
        59018428869229f750b75361fd7c9a75cea20f1932b025c43e1d9b647aad4587fe23d9dd5d3e5a36076cc0c0c3f7c7e0867618331962babfeb54722a51bf99ba
    HEAD_REF main
)

# Meson >=1.11 parses prefix with the target system's path rules and rejects
# Windows drive-letter prefixes when cross-building for the bare-metal
# 'generic' host (upstream #7577 by design; #15716 closed not-planned, #15974
# resolved via DESTDIR). The in-thread workaround (#15716) is the Windows
# extended-path form '//?/E:/...', which is also absolute under POSIX rules.
# The wrapper's own --prefix lands earlier in the command line and meson
# honors the last duplicate, so the override rides the wrapper's
# VCPKG_MESON_CONFIGURE_OPTIONS hooks and the tool port's meson works
# unpinned. picolibc.specs bakes the prefix only into its default path
# branch, which consumers never hit: picolibcConfig.cmake always passes
# --picolibc-prefix computed from the installed tree.
set(VCPKG_MESON_CONFIGURE_OPTIONS "--prefix" "//?/${CURRENT_PACKAGES_DIR}")
set(VCPKG_MESON_CONFIGURE_OPTIONS_DEBUG "--prefix" "//?/${CURRENT_PACKAGES_DIR}/debug")

# Every feature of this port is a boolean meson option of the same name.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        assert-verbose assert-verbose
        atomic-ungetc atomic-ungetc
        crt-runtime-size crt-runtime-size
        enable-malloc enable-malloc
        fast-bufio fast-bufio
        fast-strcmp fast-strcmp
        fstat-bufsiz fstat-bufsiz
        have-fcntl have-fcntl
        initfini initfini
        initfini-array initfini-array
        io-c99-formats io-c99-formats
        io-float-exact io-float-exact
        io-long-double io-long-double
        io-long-long io-long-long
        io-pos-args io-pos-args
        io-percent-b io-percent-b
        io-wchar io-wchar
        libdl libdl
        malloc-clear-freed malloc-clear-freed
        malloc-error-abort malloc-error-abort
        mb-capable mb-capable
        mb-extended-charsets mb-extended-charsets
        minimal-io-long-long minimal-io-long-long
        multilib multilib
        newlib-global-errno newlib-global-errno
        picocrt picocrt
        picocrt-enable-mmu picocrt-enable-mmu
        picocrt-lib picocrt-lib
        posix-console posix-console
        printf-aliases printf-aliases
        printf-percent-n printf-percent-n
        printf-small-ultoa printf-small-ultoa
        semihost semihost
        single-thread single-thread
        stdio-exit-flush stdio-exit-flush
        stdio-locking stdio-locking
        thread-local-storage-api thread-local-storage-api
        want-math-errno want-math-errno
)
# vcpkg_check_features emits ON/OFF, but meson only accepts true/false
string(REPLACE "=ON" "=true" FEATURE_OPTIONS "${FEATURE_OPTIONS}")
string(REPLACE "=OFF" "=false" FEATURE_OPTIONS "${FEATURE_OPTIONS}")

set(OPTIONS -Dtests=false -Dspecsdir=lib)

vcpkg_cmake_get_vars(cmake_vars_file)
include("${cmake_vars_file}")

# ${VCPKG_DETECTED_CMAKE_C_COMPILER} -mcpu=${ARM_NONE_EABI_CPU} -mfloat-abi=${ARM_NONE_EABI_FLOAT_ABI} --print-multi-directory
if(multilib AND NOT DEFINED PICOLIBC_MULTILIB_LIST)
    set(_command_args)
    if(NOT "${ARM_NONE_EABI_CPU}" STREQUAL "")
        set(_command_args ${_command_args} -mcpu=${ARM_NONE_EABI_CPU})
    endif()
    if(NOT "${ARM_NONE_EABI_FPU}" STREQUAL "")
        set(_command_args ${_command_args} -mfpu=${ARM_NONE_EABI_FPU})
    endif()
    if(NOT "${ARM_NONE_EABI_FLOAT_ABI}" STREQUAL "")
        set(_command_args ${_command_args} -mfloat-abi=${ARM_NONE_EABI_FLOAT_ABI})
    endif()
    if(NOT "${_command_args}" STREQUAL "")
        vcpkg_execute_required_process(
            COMMAND ${VCPKG_DETECTED_CMAKE_C_COMPILER} ${_command_args} --print-multi-directory
            ALLOW_IN_DOWNLOAD_MODE
            OUTPUT_STRIP_TRAILING_WHITESPACE
            WORKING_DIRECTORY ${CURRENT_BUILDTREES_DIR}
            OUTPUT_VARIABLE MULTILIB
            ERROR_VARIABLE MULTILIB_ERR
            LOGNAME check-multilib-${TARGET_TRIPLET}
        )
        if(NOT MULTILIB_ERR)
            string(REGEX REPLACE "\r\n|\r|\n" "," PICOLIBC_MULTILIB_LIST "${MULTILIB}")
        endif()
    endif()
endif()

# The multilib set can be narrowed from the triplet file: set
# PICOLIBC_MULTILIB_LIST and/or VCPKG_PICOLIBC_MULTILIB_EXCLUDE as CMake
# lists of multilib directory names as printed by
# "arm-none-eabi-gcc --print-multi-lib" (exclude matches substrings).
if(DEFINED PICOLIBC_MULTILIB_LIST AND NOT PICOLIBC_MULTILIB_LIST STREQUAL "")
    message(STATUS "multilib: ${PICOLIBC_MULTILIB_LIST}")
    list(JOIN PICOLIBC_MULTILIB_LIST "," _multilib_list)
    list(APPEND OPTIONS "-Dmultilib-list=${_multilib_list}")
endif()
if(DEFINED VCPKG_PICOLIBC_MULTILIB_EXCLUDE AND NOT VCPKG_PICOLIBC_MULTILIB_EXCLUDE STREQUAL "")
    list(JOIN VCPKG_PICOLIBC_MULTILIB_EXCLUDE "," _multilib_exclude)
    list(APPEND OPTIONS "-Dmultilib-exclude=${_multilib_exclude}")
endif()

vcpkg_configure_meson(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${FEATURE_OPTIONS} ${OPTIONS})
vcpkg_install_meson()

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/COPYING.picolibc")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/picolibcConfig.cmake" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
