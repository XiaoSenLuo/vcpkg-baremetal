vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/filex
    REF cdc7a593d0555cdfcfb6181341daad2df1524b23 # v6.5.2.202603_rel
    SHA512
        2b9b9dfec49277a80badf8724fb671d1fea3dbea48430edccad7562088fd7b32894735267f011c0ade2362d92fb4b601ee15360e792fe61157a3fb0847e8029c
    HEAD_REF master
    PATCHES patches/0001-export-and-install.patch
)

set(THREADX_ARCH "arm")

if(VCPKG_TARGET_IS_WINDOWS)
    set(THREADX_ARCH "win64")
elseif(VCPKG_TARGET_IS_LINUX)
    set(THREADX_ARCH "linux")
else()
    set(THREADX_ARCH "arm")
endif()

# # Check if one or more features are a part of a package installation.
# # See /docs/maintainers/vcpkg_check_features.md for more details
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        standalone FX_STANDALONE_ENABLE
        no-timer FX_NO_TIMER
        legacy-open FX_SINGLE_OPEN_LEGACY
        rename-inherits FX_RENAME_PATH_INHERIT
        no-local-path FX_NO_LOCAL_PATH
        lba-64bit FX_DRIVER_USE_64BIT_LBA
        single-thread FX_SINGLE_THREAD
    INVERTED_FEATURES
        update-open-file FX_DONT_UPDATE_OPEN_FILES
        search-cache FX_MEDIA_DISABLE_SEARCH_CACHE
        direct-read FX_DISABLE_DIRECT_DATA_READ_CACHE_FILL
        statistics FX_MEDIA_STATISTICS_DISABLE
        error-checking FX_DISABLE_ERROR_CHECKING
        cache FX_DISABLE_CACHE
        fast-open FX_DISABLE_FAST_OPEN
        consecutive FX_DISABLE_CONSECUTIVE_DETECT
)

set(_fx_option "")

if(DEFINED FILEX_CUSTOM_CONF_FILE AND EXISTS "${FILEX_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${FILEX_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/common/inc/fx_custom.h")
    set(FX_INCLUDE_CUSTOM_CONF_FILE "#include \"fx_custom.h\"")
endif()

if(DEFINED FILEX_CUSTOM_PORT AND EXISTS "${FILEX_CUSTOM_PORT}")
    file(COPY "${FILEX_CUSTOM_PORT}" DESTINATION "${SOURCE_PATH}/custom_port")
    list(APPEND _fx_option "-DFILEX_CUSTOM_PORT=custom_port")
endif()

if(FX_STANDALONE_ENABLE)
    set(STANDALONE_ENABLE_DEF "FX_STANDALONE_ENABLE") # remove
    list(APPEND _fx_option "-DFX_STANDALONE_ENABLE=ON")
endif()

configure_file("${CMAKE_CURRENT_LIST_DIR}/fx_user.h.in" "${SOURCE_PATH}/fx_user.h")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS "-DTHREADX_ARCH=${THREADX_ARCH}" "-DTHREADX_TOOLCHAIN=gnu" "-DFX_USER_FILE=fx_user.h" ${_fx_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/filexConfig.cmake.in"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/filexConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/fx_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
