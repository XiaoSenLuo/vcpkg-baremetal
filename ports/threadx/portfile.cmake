# ThreadX ships a complete CMakeLists.txt but has no install rules and no
# exported package; the wrapper CMakeLists.txt in vcpkg_port/ builds the
# upstream targets and installs them. THREADX_ARCH is inferred from
# ARM_NONE_EABI_CPU (a cache variable defined by arm-none-eabi-config.cmake,
# which the triplet includes); ARM_NONE_EABI_FPU does not select a different
# port directory — it only rides along in the toolchain flags.

vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO eclipse-threadx/threadx
    REF b2868c3d2849aab95d04cedcf8885d3f81798c86 # v6.5.2.202603b_rel
    SHA512
        35671785fc023abb71b8dc1d3733ab67757409107179032ba029d68af63b2250a75bcdfa40ffcba5273bd447dc949fc000b5b500b737d09d0a4a007af30e3277
    HEAD_REF master
    PATCHES
        patches/0001-export-and-install.patch
        patches/0002-fix-cortex-m0-ulong64.patch
        patches/0003-register-port-asm-sources.patch
)

# map the toolchain's CPU selection onto the upstream port directory names
# (ports/<arch>/gnu); only architectures with a gnu port are listed
set(_tx_arch_map
    "cortex-m0=>cortex_m0"
    "cortex-m0plus=>cortex_m0"
    "cortex-m1=>cortex_m0"
    "cortex-m23=>cortex_m23"
    "cortex-m3=>cortex_m3"
    "cortex-m33=>cortex_m33"
    "cortex-m4=>cortex_m4"
    "cortex-m52=>cortex_m52"
    "cortex-m55=>cortex_m55"
    "cortex-m7=>cortex_m7"
    "cortex-m85=>cortex_m85"
    "cortex-r4=>cortex_r4"
    "cortex-r5=>cortex_r5"
    "cortex-r52=>cortex_r52"
    "cortex-a5=>cortex_a5"
    "cortex-a7=>cortex_a7"
    "cortex-a8=>cortex_a8"
    "cortex-a9=>cortex_a9"
    "cortex-a12=>cortex_a12"
    "cortex-a15=>cortex_a15"
    "cortex-a17=>cortex_a17"
    "cortex-a32=>cortex_a32"
    "cortex-a34=>cortex_a34"
    "cortex-a35=>cortex_a35"
    "cortex-a53=>cortex_a53"
    "cortex-a55=>cortex_a55"
    "cortex-a57=>cortex_a57"
    "cortex-a65=>cortex_a65"
    "cortex-a65ae=>cortex_a65ae"
    "cortex-a72=>cortex_a72"
    "cortex-a73=>cortex_a73"
    "cortex-a75=>cortex_a75"
    "cortex-a76=>cortex_a76"
    "cortex-a76ae=>cortex_a76ae"
    "cortex-a77=>cortex_a77"
    "cortex-a78=>cortex_a78"
    "arm926ej-s=>arm9"
    "arm1136j-s=>arm11"
    "arm1136jf-s=>arm11"
    "arm1176jz-s=>arm11"
    "arm1176jzf-s=>arm11"
)
set(THREADX_ARCH "")

if(NOT DEFINED ARM_NONE_EABI_CPU OR "${ARM_NONE_EABI_CPU}" STREQUAL "")
    message(FATAL_ERROR "threadx needs the ARM_NONE_EABI_CPU triplet variable to infer THREADX_ARCH")
endif()

foreach(_pair IN LISTS _tx_arch_map)
    string(REPLACE "=>" ";" _kv "${_pair}")
    list(GET _kv 0 _cpu)
    list(GET _kv 1 _arch)
    if("${ARM_NONE_EABI_CPU}" STREQUAL "${_cpu}")
        set(THREADX_ARCH "${_arch}")
        break()
    endif()
endforeach()
unset(_pair)
unset(_kv)
unset(_cpu)
unset(_arch)

if(THREADX_ARCH STREQUAL "")
    message(
        FATAL_ERROR
        "ARM_NONE_EABI_CPU '${ARM_NONE_EABI_CPU}' has no ThreadX gnu port; valid cores: cortex-m0/m0plus/m1/m23/m3/m33/m4/m52/m55/m7/m85, cortex-r4/r5/r52, cortex-a5..a78 (gnu ports), arm926ej-s, arm1136*/arm1176*"
    )
endif()

# 42 mechanical switches (one per TX_* build-option macro found in the
# sources), plus tick-100-per-second and smp; the optimize-* features are
# pure feature-dependency sets and need no option of their own.
# Capability-named features map positively to TX_ENABLE_* (and the other
# enabling macros); the six TX_DISABLE_* reductions plus TX_NO_FILEX_POINTER
# are INVERTED_FEATURES: the feature names the capability, leaving it off
# applies the reduction.
vcpkg_check_features(
    OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        bsd TX_BSD_THREAD_EXTENSION
        block-pool-performance-info TX_BLOCK_POOL_ENABLE_PERFORMANCE_INFO
        byte-pool-performance-info TX_BYTE_POOL_ENABLE_PERFORMANCE_INFO
        const-names TX_ENABLE_CONST_NAMES
        event-flags-performance-info TX_EVENT_FLAGS_ENABLE_PERFORMANCE_INFO
        event-logging TX_ENABLE_EVENT_LOGGING
        event-trace TX_ENABLE_EVENT_TRACE
        execution-change-notify TX_ENABLE_EXECUTION_CHANGE_NOTIFY
        execution-profile TX_EXECUTION_PROFILE_ENABLE
        fiq-nesting TX_ENABLE_FIQ_NESTING
        fiq-support TX_ENABLE_FIQ_SUPPORT
        freertos-compatibility THREADX_ENABLE_FREERTOS_COMPATIBILITY
        fpu-support TX_ENABLE_FPU_SUPPORT
        inline-thread-resume-suspend TX_INLINE_THREAD_RESUME_SUSPEND
        irq-nesting TX_ENABLE_IRQ_NESTING
        low-power TX_LOW_POWER
        misra TX_MISRA_ENABLE
        multi-error-checking TX_ENABLE_MULTI_ERROR_CHECKING
        mutex-performance-info TX_MUTEX_ENABLE_PERFORMANCE_INFO
        no-timer TX_NO_TIMER
        not-interruptable TX_NOT_INTERRUPTABLE
        port-use-basepri TX_PORT_USE_BASEPRI
        posix-compatibility THREADX_ENABLE_POSIX_COMPATIBILITY
        queue-performance-info TX_QUEUE_ENABLE_PERFORMANCE_INFO
        random-number-stack-filling TX_ENABLE_RANDOM_NUMBER_STACK_FILLING
        reactivate-inline TX_REACTIVATE_INLINE
        safety-critical TX_SAFETY_CRITICAL
        safety-critical-exception TX_SAFETY_CRITICAL_EXCEPTION
        semaphore-performance-info TX_SEMAPHORE_ENABLE_PERFORMANCE_INFO
        single-mode-non-secure TX_SINGLE_MODE_NON_SECURE
        single-mode-secure TX_SINGLE_MODE_SECURE
        smp THREADX_SMP
        stack-checking TX_ENABLE_STACK_CHECKING
        thread-performance-info TX_THREAD_ENABLE_PERFORMANCE_INFO
        tick-100-per-second TX_TICK_100_PER_SECOND
        timer-performance-info TX_TIMER_ENABLE_PERFORMANCE_INFO
        timer-process-in-isr TX_TIMER_PROCESS_IN_ISR
        vfp-support TX_ENABLE_VFP_SUPPORT
        wfe TX_ENABLE_WFE
        wfi TX_ENABLE_WFI
    INVERTED_FEATURES
        error-checking TX_DISABLE_ERROR_CHECKING
        filex-pointer TX_NO_FILEX_POINTER
        inline TX_DISABLE_INLINE
        notify-callbacks TX_DISABLE_NOTIFY_CALLBACKS
        preemption-threshold TX_DISABLE_PREEMPTION_THRESHOLD
        redundant-clearing TX_DISABLE_REDUNDANT_CLEARING
        stack-filling TX_DISABLE_STACK_FILLING
)

# the tick rate is always defined explicitly (upstream would default to 100)
set(TX_TIMER_TICKS_PER_SECOND 1000)
if("tick-100-per-second" IN_LIST FEATURES)
    set(TX_TIMER_TICKS_PER_SECOND 100)
endif()

# generate tx_user.h from the feature variables; upstream copies TX_USER_FILE
# verbatim into its include path, so hand it the configured file
if(DEFINED THREADX_CUSTOM_CONF_FILE AND EXISTS "${THREADX_CUSTOM_CONF_FILE}")
    file(COPY_FILE "${THREADX_CUSTOM_CONF_FILE}" "${SOURCE_PATH}/common/inc/tx_custom.h")
    set(TX_INCLUDE_CUSTOM_CONF_FILE "#include \"tx_custom.h\"")
endif()

set(_tx_option "")
if(DEFINED THREADX_CUSTOM_PORT AND EXISTS "${THREADX_CUSTOM_PORT}")
    file(MAKE_DIRECTORY "${SOURCE_PATH}/custom_port")
    file(COPY "${THREADX_CUSTOM_PORT}" DESTINATION "${SOURCE_PATH}/custom_port")
    list(APPEND _tx_option "-DTHREADX_CUSTOM_PORT=custom_port")
endif()
if(THREADX_ENABLE_FREERTOS_COMPATIBILITY)
    list(APPEND _tx_option "-DTHREADX_ENABLE_FREERTOS_COMPATIBILITY=ON")
    set(TX_ENABLE_FREERTOS_COMPATIBILITY ON)
    if(DEFINED FREERTOS_CUSTOM_CONF_FILE AND EXISTS "${FREERTOS_CUSTOM_CONF_FILE}")
        file(
            COPY_FILE "${FREERTOS_CUSTOM_CONF_FILE}"
            "${SOURCE_PATH}/utility/rtos_compatibility_layers/FreeRTOS/FreeRTOSConfig.h"
        )
    else()
        file(
            COPY_FILE "${SOURCE_PATH}/utility/rtos_compatibility_layers/FreeRTOS/config_template/FreeRTOSConfig.h"
            "${SOURCE_PATH}/utility/rtos_compatibility_layers/FreeRTOS/FreeRTOSConfig.h"
        )
    endif()
else()
    list(APPEND _tx_option "-DTHREADX_ENABLE_FREERTOS_COMPATIBILITY=OFF")
endif()
if(THREADX_ENABLE_POSIX_COMPATIBILITY)
    list(APPEND _tx_option "-DTHREADX_ENABLE_POSIX_COMPATIBILITY=ON")
    set(TX_ENABLE_POSIX_COMPATIBILITY ON)
else()
    list(APPEND _tx_option "-DTHREADX_ENABLE_POSIX_COMPATIBILITY=OFF")
endif()
if(THREADX_SMP)
    set(THREADX_PORT_DIR "ports_smp/${THREADX_ARCH}_smp")
else()
    set(THREADX_PORT_DIR "ports/${THREADX_ARCH}")
endif()
if(NOT IS_DIRECTORY "${SOURCE_PATH}/${THREADX_PORT_DIR}")
    file(GLOB THREADX_AVAILABLE LIST_DIRECTORIES true "${SOURCE_PATH}/ports/*" "${SOURCE_PATH}/ports_smp/*")
    list(TRANSFORM THREADX_AVAILABLE REPLACE "^.*/" "")
    list(SORT THREADX_AVAILABLE)
    list(JOIN THREADX_AVAILABLE " " THREADX_AVAILABLE)
    message(FATAL_ERROR "threadx port directory '${THREADX_PORT_DIR}' does not exist; available: ${THREADX_AVAILABLE}")
endif()

configure_file("${CMAKE_CURRENT_LIST_DIR}/tx_user.h.in" "${SOURCE_PATH}/tx_user.h")

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        "-DTHREADX_ARCH=${THREADX_ARCH}"
        "-DTHREADX_TOOLCHAIN=gnu"
        "-DTX_USER_FILE=${SOURCE_PATH}/tx_user.h"
        ${_tx_option}
)

vcpkg_cmake_install()

configure_file(
    "${CMAKE_CURRENT_LIST_DIR}/threadxConfig.cmake"
    "${CURRENT_PACKAGES_DIR}/share/${PORT}/threadxConfig.cmake"
    @ONLY
)

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE "${CURRENT_PACKAGES_DIR}/include/tx_user_sample.h")

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")
file(INSTALL "${CMAKE_CURRENT_LIST_DIR}/usage" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}")
