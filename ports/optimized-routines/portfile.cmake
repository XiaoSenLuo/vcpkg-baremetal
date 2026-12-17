# optimized-routines ships its subprojects as loose assembler/C sources under
# a test-oriented Makefile; this port builds and exports them with its own
# CMakeLists.txt. math/ and networking/ target aarch64 (and x86_64) only and
# are not applicable to arm-none-eabi. What applies is string/ and fp/, with
# per-target file selection driven by the triplet core:
#   a/r-profile : the full string set (memcpy.S is ARM state, strcmp.S needs
#                 the ARM ISA, strlen uses the uadd8/sel SIMD) + the at32
#                 Thumb-2 FP set
#   v6-m        : strcmp-armv6m.S (the only M-profile-safe string file) + the
#                 Thumb-1 armv6-m FP set
#   thumb-2 m   : FP only — every other string/arm file uses a/r-profile-only
#                 instructions (ARM state, or SIMD that assembles via .arch
#                 overrides but faults on v7-M)
# Symbols are namespaced (__memcpy_arm, arm_fp_*, ...) so nothing conflicts
# with libc/libgcc; consumers alias or call them explicitly.

vcpkg_check_linkage(ONLY_STATIC_LIBRARY)

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO ARM-software/optimized-routines
    REF 4be260a5117480382690c6d8c300bc784e927d76 # v26.07
    SHA512
        ecd6303f8729adc851b5a2f54ff2bb6816d90995d4705eabf53a8363e37c62ea02032a75aff8c6b3df0b9c8d7766a2bbbc5487f177c68d14d9b68d47460de3e4
    HEAD_REF main
)

# the source sets are core-specific; ARM_NONE_EABI_* are cache variables
# defined by arm-none-eabi-config.cmake, which the triplet includes
set(OPTIMIZED_ROUTINES_OPTIONS "")
if(NOT DEFINED ARM_NONE_EABI_CPU OR "${ARM_NONE_EABI_CPU}" STREQUAL "")
    message(
        FATAL_ERROR
        "ARM_NONE_EABI_CPU is not set.\n"
        "optimized-routines picks its source sets from the target core (cortex-m0/m0plus/m23, another M-profile core, or an a/r-profile core)."
    )
elseif("${ARM_NONE_EABI_CPU}" MATCHES "^cortex-[ar]")
    list(APPEND OPTIMIZED_ROUTINES_OPTIONS "-DOPTIMIZED_ROUTINES_TARGET_SET=ap")
elseif("${ARM_NONE_EABI_CPU}" MATCHES "^cortex-m(0|0plus|23)$")
    list(APPEND OPTIMIZED_ROUTINES_OPTIONS "-DOPTIMIZED_ROUTINES_TARGET_SET=v6m")
else()
    list(APPEND OPTIMIZED_ROUTINES_OPTIONS "-DOPTIMIZED_ROUTINES_TARGET_SET=t2m")
endif()

file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/optimized-routinesConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${OPTIMIZED_ROUTINES_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME optimized-routines CONFIG_PATH lib/cmake/optimized-routines)

# the port exports symbols only — there is no public header to install
set(VCPKG_POLICY_EMPTY_INCLUDE_FOLDER enabled)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
