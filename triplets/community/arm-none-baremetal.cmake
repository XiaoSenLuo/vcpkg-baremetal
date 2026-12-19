set(VCPKG_TARGET_ARCHITECTURE arm)
set(VCPKG_CRT_LINKAGE static)
set(VCPKG_LIBRARY_LINKAGE static)

set(VCPKG_CMAKE_SYSTEM_NAME Generic)

# vcpkg clears the environment for the build processes. Tracked variables
# enter the ABI hash (changing them rebuilds); ARM_NONE_EABI_* selects the
# core a port such as cmsis-6 compiles its A-profile sources for.
set(VCPKG_ENV_PASSTHROUGH
    ARM_NONE_EABI_CPU
    ARM_NONE_EABI_FPU
    ARM_NONE_EABI_FLOAT_ABI
    ARM_NONE_EABI_INSTRUCTION_SET
    ARM_NONE_TRIPLETS_OPTION_FILE
)
set(VCPKG_ENV_PASSTHROUGH_UNTRACKED VCPKG_ROOT PATH)

if(NOT DEFINED ENV{VCPKG_ROOT})
    message(FATAL_ERROR "not defined environment variable: VCPKG_ROOT")
endif()

get_filename_component(_OVERLAY_DIR "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)

include(${_OVERLAY_DIR}/toolchains/arm-none-eabi-config.cmake)

set(VCPKG_HASH_ADDITIONAL_FILES "${_OVERLAY_DIR}/toolchains/arm-none-eabi-config.cmake")

if(NOT DEFINED VCPKG_CHAINLOAD_TOOLCHAIN_FILE)
    set(VCPKG_CHAINLOAD_TOOLCHAIN_FILE "${_OVERLAY_DIR}/toolchains/arm-none-eabi-gcc.cmake")
endif()
list(APPEND VCPKG_HASH_ADDITIONAL_FILES "${VCPKG_CHAINLOAD_TOOLCHAIN_FILE}")

# Nothing can be linked against a C library before picolibc is built, so meson
# must not sanity-check the compiler by linking a test program.
if(NOT DEFINED VCPKG_MESON_CROSS_FILE)
    set(VCPKG_MESON_CROSS_FILE "${_OVERLAY_DIR}/toolchains/arm-none-eabi-gcc.meson-cross.txt")
endif()
list(APPEND VCPKG_HASH_ADDITIONAL_FILES "${VCPKG_MESON_CROSS_FILE}")

# Optional: narrow the picolibc multilib build. Both are CMake lists of
# multilib directory names as printed by "arm-none-eabi-gcc --print-multi-lib";
# exclude matches substrings. Examples:
# set(PICOLIBC_MULTILIB_LIST "thumb/v7e-m/nofp;thumb/v7e-m+fp/hard")
# set(PICOLIBC_MULTILIB_EXCLUDE "v7-a")
if(DEFINED ENV{ARM_NONE_TRIPLETS_OPTION_FILE} AND EXISTS "$ENV{ARM_NONE_TRIPLETS_OPTION_FILE}")
    include(${_OVERLAY_DIR}/scripts/cmake/add-triplet-port-options.cmake)
    include("$ENV{ARM_NONE_TRIPLETS_OPTION_FILE}")
    list(APPEND VCPKG_HASH_ADDITIONAL_FILES "$ENV{ARM_NONE_TRIPLETS_OPTION_FILE}")
endif()

unset(_OVERLAY_DIR)
