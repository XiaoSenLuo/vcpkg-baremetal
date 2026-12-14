# Port-owned build for tinyusb: upstream ships no install rules or library
# target (the portfile copies this file into the source root). Every source
# file is whole-file self-guarded, so one glob (minus the net classes, which
# need lwIP) plus a minimal STM32 driver set compiles exactly the enabled
# stacks/classes; wrong-IP drivers compile to empty translation units because
# their #includes sit inside their guards.

cmake_minimum_required(VERSION 3.20)
project(tinyusb VERSION 0.21.0 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

# every portfile feature option is declared here: option() references the
# cache variable, which keeps CMake from warning about "manually-specified
# variables were not used" for the branches that no if/elseif evaluates
option(TINYUSB_ENABLE_DEVICE "Compile the device stack (CFG_TUD_ENABLED)" OFF)
option(TINYUSB_ENABLE_HOST "Compile the host stack (CFG_TUH_ENABLED)" OFF)
option(TINYUSB_ENABLE_TYPEC "Compile the Type-C stack (CFG_TUC_ENABLED)" OFF)
option(TINYUSB_ENABLE_CDC "CDC class, device and host side" OFF)
option(TINYUSB_ENABLE_MSC "Mass storage class, device and host side" OFF)
option(TINYUSB_ENABLE_HID "HID class, device and host side" OFF)
option(TINYUSB_ENABLE_AUDIO "Audio class, device side only in this release" OFF)
option(TINYUSB_ENABLE_MIDI "MIDI class, device and host side" OFF)
option(TINYUSB_ENABLE_VENDOR "Vendor class, device and host side" OFF)
option(TINYUSB_ENABLE_DFU "DFU runtime-download class, device side" OFF)
option(TINYUSB_ENABLE_DFU_RUNTIME "DFU runtime class, device side" OFF)
option(TINYUSB_ENABLE_PRINTER "Printer class, device side" OFF)
option(TINYUSB_ENABLE_USBTMC "USB test & measurement class, device side" OFF)
option(TINYUSB_ENABLE_MTP "Media transfer protocol class, device side" OFF)
option(TINYUSB_ENABLE_BTH "Bluetooth class, device side" OFF)
option(TINYUSB_ENABLE_VIDEO "Video class, device side" OFF)
option(TINYUSB_ENABLE_HUB "USB hub support, host side" OFF)
option(TINYUSB_WITH_STM32F1 "Build for STM32F1 (F102/F103 FSDEV, F105/F107 DWC2)" OFF)
option(TINYUSB_WITH_STM32F4 "Build for STM32F4 (DWC2 USB IP)" OFF)
option(TINYUSB_WITH_STM32G0 "Build for STM32G0 (FSDEV USB IP)" OFF)
option(TINYUSB_WITH_STM32G4 "Build for STM32G4 (FSDEV USB IP + UCPD Type-C)" OFF)
option(TINYUSB_WITH_STM32H7 "Build for STM32H7 (DWC2 USB IP)" OFF)
option(TINYUSB_WITH_FREERTOS "Build against the FreeRTOS kernel (CFG_TUSB_OS=OPT_OS_FREERTOS)" OFF)
option(TINYUSB_WITH_THREADX "Build against ThreadX (CFG_TUSB_OS=OPT_OS_THREADX)" OFF)

# stm32g4's FSDEV driver has no host side (no TUP_USBIP_FSDEV_DRD) and the
# UCPD typec driver is g4-only; with no stack enabled at all every source
# file self-guards to an empty translation unit
if(TINYUSB_WITH_STM32G4 AND TINYUSB_ENABLE_HOST)
    message(FATAL_ERROR "the host feature is not supported on stm32g4 (upstream FSDEV driver has no DRD host side)")
endif()
if(TINYUSB_ENABLE_TYPEC AND NOT TINYUSB_WITH_STM32G4)
    message(FATAL_ERROR "the typec feature requires stm32g4 (UCPD driver)")
endif()
if(NOT TINYUSB_ENABLE_DEVICE AND NOT TINYUSB_ENABLE_HOST AND NOT TINYUSB_ENABLE_TYPEC)
    message(
        FATAL_ERROR
        "tinyusb needs at least one of the device/host/typec features (all-off compiles an empty archive)"
    )
endif()

set(TINYUSB_DEVICE_FIND_DEP "")
# exactly one mcu option is enforced by the portfile; each branch fixes the
# find_package (explicit package name, no ${} lookup), the exported CFG_TUSB_MCU
# define, the CMSIS link and the config-package dependency
if(TINYUSB_WITH_STM32F1)
    find_package(cmsis-st-f1 CONFIG REQUIRED)
    set(TINYUSB_MCU_DEFINE "OPT_MCU_STM32F1")
    set(TINYUSB_CMSIS_TARGET "unofficial::st::cmsis::f1")
    set(TINYUSB_DEVICE_PACKAGE "cmsis-st-f1")
elseif(TINYUSB_WITH_STM32F4)
    find_package(cmsis-st-f4 CONFIG REQUIRED)
    set(TINYUSB_MCU_DEFINE "OPT_MCU_STM32F4")
    set(TINYUSB_CMSIS_TARGET "unofficial::st::cmsis::f4")
    set(TINYUSB_DEVICE_PACKAGE "cmsis-st-f4")
elseif(TINYUSB_WITH_STM32G0)
    find_package(cmsis-st-g0 CONFIG REQUIRED)
    set(TINYUSB_MCU_DEFINE "OPT_MCU_STM32G0")
    set(TINYUSB_CMSIS_TARGET "unofficial::st::cmsis::g0")
    set(TINYUSB_DEVICE_PACKAGE "cmsis-st-g0")
elseif(TINYUSB_WITH_STM32G4)
    find_package(cmsis-st-g4 CONFIG REQUIRED)
    set(TINYUSB_MCU_DEFINE "OPT_MCU_STM32G4")
    set(TINYUSB_CMSIS_TARGET "unofficial::st::cmsis::g4")
    set(TINYUSB_DEVICE_PACKAGE "cmsis-st-g4")
elseif(TINYUSB_WITH_STM32H7)
    find_package(cmsis-st-h7 CONFIG REQUIRED)
    set(TINYUSB_MCU_DEFINE "OPT_MCU_STM32H7")
    set(TINYUSB_CMSIS_TARGET "unofficial::st::cmsis::h7")
    set(TINYUSB_DEVICE_PACKAGE "cmsis-st-h7")
else()
    message(FATAL_ERROR "tinyusb requires exactly one TINYUSB_WITH_STM32F1/F4/G0/G4/H7 option")
endif()

if(TINYUSB_DEVICE_PACKAGE)
    set(TINYUSB_DEVICE_FIND_DEP "find_dependency(${TINYUSB_DEVICE_PACKAGE} CONFIG)")
endif()

# at most one rtos option is enforced by the portfile; without one the
# bare-metal osal is used (CFG_TUSB_OS stays at its OPT_OS_NONE default)
set(TINYUSB_RTOS_TARGET "")
set(TINYUSB_RTOS_FIND_DEP "")
if(TINYUSB_WITH_FREERTOS)
    find_package(freertos CONFIG REQUIRED)
    set(TINYUSB_OS_DEFINE "OPT_OS_FREERTOS")
    set(TINYUSB_RTOS_TARGET "unofficial::freertos::kernel")
    set(TINYUSB_RTOS_PACKAGE "freertos")
elseif(TINYUSB_WITH_THREADX)
    find_package(threadx CONFIG REQUIRED)
    set(TINYUSB_OS_DEFINE "OPT_OS_THREADX")
    set(TINYUSB_RTOS_TARGET "unofficial::azrtos::threadx")
    set(TINYUSB_RTOS_PACKAGE "threadx")
endif()
if(TINYUSB_RTOS_PACKAGE)
    set(TINYUSB_RTOS_FIND_DEP "find_dependency(${TINYUSB_RTOS_PACKAGE} CONFIG)")
endif()
# the user's TINYUSB_CUSTOM_CONF_FILE (copied by the portfile to
# src/tusb_user_config.h) is appended at the end of the generated config as
# an #include — it overrides knobs with #undef + #define (see the hook in
# tusb_config.h.in); empty when unused, so the template's placeholder
# substitutes to nothing
set(TINYUSB_INCLUDE_CUSTOM_CONF_FILE "")
if(TINYUSB_CUSTOM_CONF_FILE AND NOT "${TINYUSB_CUSTOM_CONF_FILE}" STREQUAL "")
    set(TINYUSB_INCLUDE_CUSTOM_CONF_FILE "#include \"${TINYUSB_CUSTOM_CONF_FILE}\"")
endif()

# the effective tusb_config.h is always generated (the custom conf rides in
# through the appended #include); both vcpkg configure passes generate
# identical content into the shared source tree, which is why the portfile
# passes DISABLE_PARALLEL_CONFIGURE (concurrent writes to the same file
# collide on Windows)
set(_tiny_usb_components
    DEVICE
    HOST
    TYPEC
    CDC
    MSC
    HID
    AUDIO
    MIDI
    VENDOR
    DFU
    DFU_RUNTIME
    PRINTER
    USBTMC
    MTP
    BTH
    VIDEO
    HUB
)
foreach(_knob IN LISTS _tiny_usb_components)
    if(TINYUSB_ENABLE_${_knob})
        set(TINYUSB_ENABLE_${_knob} 1)
    else()
        set(TINYUSB_ENABLE_${_knob} 0)
    endif()
endforeach()
configure_file("${CMAKE_CURRENT_SOURCE_DIR}/tusb_config.h.in" "${CMAKE_CURRENT_SOURCE_DIR}/src/tusb_config.h" @ONLY)

# core + class + host + typec sources; net classes excluded (lwIP), bth is
# missing from every upstream source list and added by hand
file(
    GLOB TINYUSB_SOURCES
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/common/*.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/device/*.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/host/*.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/typec/*.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/class/*/*.c"
)
list(FILTER TINYUSB_SOURCES EXCLUDE REGEX "class/net/")
list(
    APPEND TINYUSB_SOURCES
    "${CMAKE_CURRENT_SOURCE_DIR}/src/class/bth/bth_device.c"
    # minimal STM32 driver set (self-guarding: wrong-IP files compile empty)
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/synopsys/dwc2/dcd_dwc2.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/synopsys/dwc2/hcd_dwc2.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/synopsys/dwc2/dwc2_common.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/st/stm32_fsdev/dcd_stm32_fsdev.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/st/stm32_fsdev/hcd_stm32_fsdev.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/st/stm32_fsdev/fsdev_common.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/portable/st/typec/typec_stm32.c"
)

add_library(tinyusb STATIC ${TINYUSB_SOURCES})

# both include layouts work for consumers: the recommended "tinyusb/tusb.h"
# (via <prefix>/include) and the upstream bare "tusb.h" (via
# <prefix>/include/tinyusb, freertos-port precedent); the installed
# tusb_config.h keeps consumer translation units on the macros the archive
# was built with
target_include_directories(
    tinyusb
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/src>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}> # recommended
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}/tinyusb> # # legacy compatibility
)
target_compile_definitions(tinyusb PUBLIC CFG_TUSB_MCU=${TINYUSB_MCU_DEFINE})
target_link_libraries(tinyusb PUBLIC ${TINYUSB_CMSIS_TARGET})
if(TINYUSB_OS_DEFINE)
    target_compile_definitions(tinyusb PUBLIC CFG_TUSB_OS=${TINYUSB_OS_DEFINE})
    target_link_libraries(tinyusb PUBLIC ${TINYUSB_RTOS_TARGET})
endif()

# typec_stm32.c includes the G4 LL DMA header (UCPD request-line lookup) —
# header-only consumption: borrow the LL target's include path PRIVATEly so
# the HAL/LL archives are not dragged into consumer links
if(TINYUSB_ENABLE_TYPEC AND TINYUSB_WITH_STM32G4)
    find_package(st-hal-g4 CONFIG REQUIRED)
    get_target_property(_tinyusb_ll_include unofficial::st::ll::g4 INTERFACE_INCLUDE_DIRECTORIES)
    target_include_directories(tinyusb PRIVATE ${_tinyusb_ll_include})
endif()

set_target_properties(tinyusb PROPERTIES EXPORT_NAME tinyusb)

set(_tinyusb_cmakedir "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

install(
    DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/src/"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/tinyusb"
    FILES_MATCHING
    PATTERN "*.h"
    PATTERN "portable" EXCLUDE
    PATTERN "class/net" EXCLUDE
)
install(FILES "${CMAKE_CURRENT_SOURCE_DIR}/src/tusb_config.h" DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/tinyusb")

install(TARGETS tinyusb EXPORT tinyusb-targets ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")

install(EXPORT tinyusb-targets FILE tinyusb-targets.cmake NAMESPACE unofficial:: DESTINATION "${_tinyusb_cmakedir}")

configure_package_config_file(
    cmake/tinyusbConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/tinyusbConfig.cmake"
    INSTALL_DESTINATION "${_tinyusb_cmakedir}"
)
write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/tinyusbConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
    # the consuming project's CMAKE_SIZEOF_VOID_P need not match the machine
    # that generated the port (bare-metal ARM cross builds)
    ARCH_INDEPENDENT
)
install(
    FILES "${CMAKE_CURRENT_BINARY_DIR}/tinyusbConfig.cmake" "${CMAKE_CURRENT_BINARY_DIR}/tinyusbConfigVersion.cmake"
    DESTINATION "${_tinyusb_cmakedir}"
)
