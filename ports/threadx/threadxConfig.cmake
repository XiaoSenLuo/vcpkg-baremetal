# threadx consumer package: provides unofficial::azrtos::threadx (the kernel
# static library with the generated tx_user.h on its include path) and
# unofficial::azrtos::freertos-threadx (the FreeRTOS API compatibility layer).
# The POSIX compatibility layer is deliberately not exported.

include_guard(GLOBAL)
include(SelectLibraryConfigurations)

get_filename_component(THREADX_PREFIX "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)

find_path(threadx_INCLUDE_DIR tx_api.h PATHS "${THREADX_PREFIX}/include" NO_DEFAULT_PATH)
find_library(threadx_LIBRARY_RELEASE NAMES threadx PATHS "${THREADX_PREFIX}/lib" NO_DEFAULT_PATH)
find_library(threadx_LIBRARY_DEBUG NAMES threadxd threadx PATHS "${THREADX_PREFIX}/debug/lib" NO_DEFAULT_PATH)
# not found library that debug build type, fallback to release
if(NOT threadx_LIBRARY_DEBUG)
    set(threadx_LIBRARY_DEBUG threadx_LIBRARY_RELEASE)
endif()
select_library_configurations(threadx)

if(NOT threadx_LIBRARY)
    set(threadx_FOUND FALSE)
    set(THREADX_FOUND FALSE)
    unset(THREADX_PREFIX)
    return()
endif()

mark_as_advanced(threadx_INCLUDE_DIR threadx_LIBRARY_RELEASE threadx_LIBRARY_DEBUG)

if(NOT TARGET unofficial::azrtos::threadx)
    add_library(unofficial::azrtos::threadx STATIC IMPORTED)
    set_target_properties(
        unofficial::azrtos::threadx
        PROPERTIES
            # IMPORTED_CONFIGURATIONS "Release;Debug"
            IMPORTED_LOCATION "${threadx_LIBRARY_RELEASE}"
            IMPORTED_LOCATION_DEBUG "${threadx_LIBRARY_DEBUG}"
            MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release
            MAP_IMPORTED_CONFIG_MINSIZEREL Release
    )
    target_include_directories(unofficial::azrtos::threadx INTERFACE "${threadx_INCLUDE_DIR}")
    # TX_INCLUDE_USER_DEFINE_FILE makes tx_port.h pick up the generated tx_user.h
    target_compile_definitions(unofficial::azrtos::threadx INTERFACE "TX_INCLUDE_USER_DEFINE_FILE")
    if("@THREADX_SMP@")
        target_compile_definitions(unofficial::azrtos::threadx INTERFACE "TX_MPCORE")
    endif()
endif()
set(THREADX_FOUND TRUE)
set(threadx_FOUND TRUE)

set(freertos-threadx_INCLUDE_DIR ${threadx_INCLUDE_DIR})
find_library(freertos-threadx_LIBRARY_RELEASE NAMES freertos-threadx PATHS "${THREADX_PREFIX}/lib" NO_DEFAULT_PATH)
find_library(
    freertos-threadx_LIBRARY_DEBUG
    NAMES freertos-threadxd freertos-threadx
    PATHS "${THREADX_PREFIX}/debug/lib"
    NO_DEFAULT_PATH
)
# not found library that debug build type, fallback to release
if(NOT freertos-threadx_LIBRARY_DEBUG)
    set(freertos-threadx_LIBRARY_DEBUG freertos-threadx_LIBRARY_RELEASE)
endif()
select_library_configurations(freertos-threadx)

if(NOT freertos-threadx_LIBRARY)
    set(freertos-threadx_FOUND FALSE)
    set(FREERTOS-THREADX_FOUND FALSE)
    return()
endif()

mark_as_advanced(freertos-threadx_INCLUDE_DIR freertos-threadx_LIBRARY_RELEASE freertos-threadx_LIBRARY_DEBUG)

if(NOT TARGET unofficial::azrtos::freertos-threadx)
    add_library(unofficial::azrtos::freertos-threadx STATIC IMPORTED)
    set_target_properties(
        unofficial::azrtos::freertos-threadx
        PROPERTIES
            IMPORTED_LOCATION "${freertos-threadx_LIBRARY_RELEASE}"
            IMPORTED_LOCATION_DEBUG "${freertos-threadx_LIBRARY_DEBUG}"
            MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release
            MAP_IMPORTED_CONFIG_MINSIZEREL Release
    )
    target_include_directories(
        unofficial::azrtos::freertos-threadx
        INTERFACE "${THREADX_PREFIX}/include" "${THREADX_PREFIX}/include/freertos-threadx"
    )
    target_compile_definitions(unofficial::azrtos::freertos-threadx INTERFACE "TX_INCLUDE_USER_DEFINE_FILE")
    target_link_libraries(unofficial::azrtos::freertos-threadx INTERFACE unofficial::azrtos::threadx)
endif()

set(posix-threadx_INCLUDE_DIR ${threadx_INCLUDE_DIR})
find_library(posix-threadx_LIBRARY_RELEASE NAMES posix-threadx PATHS "${THREADX_PREFIX}/lib" NO_DEFAULT_PATH)
find_library(
    posix-threadx_LIBRARY_DEBUG
    NAMES posix-threadxd posix-threadx
    PATHS "${THREADX_PREFIX}/debug/lib"
    NO_DEFAULT_PATH
)
# not found library that debug build type, fallback to release
if(NOT posix-threadx_LIBRARY_DEBUG)
    set(posix-threadx_LIBRARY_DEBUG posix-threadx_LIBRARY_RELEASE)
endif()
select_library_configurations(posix-threadx)

if(NOT posix-threadx_LIBRARY)
    set(posix-threadx_FOUND FALSE)
    set(POSIX-THREADX_FOUND FALSE)
    return()
endif()

mark_as_advanced(posix-threadx_INCLUDE_DIR posix-threadx_LIBRARY_RELEASE posix-threadx_LIBRARY_DEBUG)

if(NOT TARGET unofficial::azrtos::posix-threadx)
    add_library(unofficial::azrtos::posix-threadx STATIC IMPORTED)
    set_target_properties(
        unofficial::azrtos::posix-threadx
        PROPERTIES
            IMPORTED_LOCATION "${posix-threadx_LIBRARY_RELEASE}"
            IMPORTED_LOCATION_DEBUG "${posix-threadx_LIBRARY_DEBUG}"
            MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release
            MAP_IMPORTED_CONFIG_MINSIZEREL Release
    )
    target_include_directories(
        unofficial::azrtos::posix-threadx
        INTERFACE "${THREADX_PREFIX}/include" "${THREADX_PREFIX}/include/posix-threadx"
    )
    target_compile_definitions(unofficial::azrtos::posix-threadx INTERFACE "TX_INCLUDE_USER_DEFINE_FILE")
    target_link_libraries(unofficial::azrtos::posix-threadx INTERFACE unofficial::azrtos::threadx)
endif()
