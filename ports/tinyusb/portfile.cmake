# tinyusb is a sources-into-your-project library upstream: every .c is
# whole-file self-guarded (#if CFG_TUD_ENABLED && CFG_TUD_CDC, portable
# drivers guard on the MCU macros with their #includes inside the guard), so
# the port's CMakeLists (copied to the source root) compiles the enabled
# subset from one glob plus a minimal driver set. The effective tusb_config.h
# is generated from tusb_config.h.in at SOURCE/src/tusb_config.h —
# tusb_option.h includes it with a quoted include, which searches src/ before
# any -I — and is installed next to the headers so consumers compile against
# the same macros the archive was built with. A user configuration
# (TINYUSB_CUSTOM_CONF_FILE in the triplet) is appended to the generated
# config as a trailing #include and overrides knobs via #undef/#define.
# CFG_TUSB_MCU / CFG_TUSB_OS ride the exported target instead: the OPT_MCU_*
# / OPT_OS_* constants are defined before tusb_option.h includes the config,
# but command-line defines expand even later, so both mechanisms coexist
# (upstream examples pass -DCFG_TUSB_MCU on the command line too).

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO hathach/tinyusb
    REF 0.21.0
    SHA512
        ac9bff8cb9b48a1e9a4aae90cf01e9df5e8adb5e005eb9be366e3cbf5b8db9df84faf4fc19dda07782d83e0e9b0d2818ab99ed58374a7d8e4b6b381dc905f765
    HEAD_REF master
)

vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        device TINYUSB_ENABLE_DEVICE
        host TINYUSB_ENABLE_HOST
        typec TINYUSB_ENABLE_TYPEC
        cdc TINYUSB_ENABLE_CDC
        msc TINYUSB_ENABLE_MSC
        hid TINYUSB_ENABLE_HID
        audio TINYUSB_ENABLE_AUDIO
        midi TINYUSB_ENABLE_MIDI
        vendor TINYUSB_ENABLE_VENDOR
        dfu TINYUSB_ENABLE_DFU
        dfu-runtime TINYUSB_ENABLE_DFU_RUNTIME
        printer TINYUSB_ENABLE_PRINTER
        usbtmc TINYUSB_ENABLE_USBTMC
        mtp TINYUSB_ENABLE_MTP
        bth TINYUSB_ENABLE_BTH
        video TINYUSB_ENABLE_VIDEO
        hub TINYUSB_ENABLE_HUB
        freertos TINYUSB_WITH_FREERTOS
        threadx TINYUSB_WITH_THREADX
        stm32f1 TINYUSB_WITH_STM32F1
        stm32f4 TINYUSB_WITH_STM32F4
        stm32g0 TINYUSB_WITH_STM32G0
        stm32g4 TINYUSB_WITH_STM32G4
        stm32h7 TINYUSB_WITH_STM32H7
)

# exactly one mcu feature (cortex-m4 maps to f4/g4/h7, so the family cannot
# be derived from the triplet variables)
set(_tinyusb_mcu_selected "")
set(_tinyusb_mcu_values
    STM32F1
    STM32F4
    STM32G0
    STM32G4
    STM32H7
)
foreach(_mcu IN LISTS _tinyusb_mcu_values)
    if(TINYUSB_WITH_${_mcu})
        list(APPEND _tinyusb_mcu_selected "${_mcu}")
    endif()
endforeach()
list(LENGTH _tinyusb_mcu_selected _tinyusb_mcu_count)
if(NOT _tinyusb_mcu_count EQUAL 1)
    message(
        FATAL_ERROR
        "tinyusb needs exactly one of the ${_tinyusb_mcu_values}"
        "features (got: ${_tinyusb_mcu_selected})."
    )
endif()

# the rtos features are mutually exclusive
if(TINYUSB_WITH_FREERTOS AND TINYUSB_WITH_THREADX)
    message(FATAL_ERROR "the freertos and threadx features are mutually exclusive")
endif()

set(_tinyusb_options "")

# core selection for the library build (ARM_NONE_EABI_* are cache variables
# defined by arm-none-eabi-config.cmake, which the triplet includes)
if(TINYUSB_WITH_STM32F1)
    set(_tinyusb_core_pattern "cortex-m3")
    set(_tinyusb_core_help "cortex-m3")
elseif(TINYUSB_WITH_STM32F4)
    set(_tinyusb_core_pattern "cortex-m4")
    set(_tinyusb_core_help "cortex-m4")
elseif(TINYUSB_WITH_STM32G0)
    set(_tinyusb_core_pattern "cortex-m0plus")
    set(_tinyusb_core_help "cortex-m0plus")
elseif(TINYUSB_WITH_STM32G4)
    set(_tinyusb_core_pattern "cortex-m4")
    set(_tinyusb_core_help "cortex-m4")
elseif(TINYUSB_WITH_STM32H7)
    set(_tinyusb_core_pattern "^cortex-m(4|7)$")
    set(_tinyusb_core_help "cortex-m7, or cortex-m4 for the CM4 side of the dual-core devices")
endif()
if(DEFINED ARM_NONE_EABI_CPU AND NOT "${ARM_NONE_EABI_CPU}" STREQUAL "")
    if(NOT "${ARM_NONE_EABI_CPU}" MATCHES "${_tinyusb_core_pattern}")
        message(
            FATAL_ERROR
            "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\n"
            "Please configure the target to ${_tinyusb_core_help}."
        )
    endif()
endif()

# user can use a custom tusb_config.h to build, TINYUSB_CUSTOM_CONF_FILE
# defined in triplet (typically via an ARM_NONE_TRIPLETS_OPTION_FILE)
if(DEFINED TINYUSB_CUSTOM_CONF_FILE)
    if(NOT EXISTS "${TINYUSB_CUSTOM_CONF_FILE}")
        message(FATAL_ERROR "TINYUSB_CUSTOM_CONF_FILE '${TINYUSB_CUSTOM_CONF_FILE}' does not exist")
    endif()
    file(COPY_FILE "${TINYUSB_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/src/tusb_user_config.h")
    list(APPEND _tinyusb_options "-DTINYUSB_CUSTOM_CONF_FILE=tusb_user_config.h")
endif()

# the port owns the build: its CMakeLists / config template / config package
# template are copied into the source tree (nothing upstream is patched).
# Core flags (-mcpu/-mfpu/-mfloat-abi) are NOT forwarded here — the triplet's
# chainload toolchain applies them to every compilation.
file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/tusb_config.h.in" DESTINATION "${SOURCE_PATH}")
file(COPY "${CMAKE_CURRENT_LIST_DIR}/tinyusbConfig.cmake.in" DESTINATION "${SOURCE_PATH}/cmake")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    # both configure passes generate src/tusb_config.h inside the shared
    # source tree; concurrent writes to the same file collide on Windows
    DISABLE_PARALLEL_CONFIGURE
    OPTIONS ${FEATURE_OPTIONS} ${_tinyusb_options}
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME tinyusb CONFIG_PATH lib/cmake/tinyusb)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
