@ Consumer-side ThreadX low-level initialization, adapted from the upstream
@ example_build/tx_initialize_low_level.S for the picolibc runtime:
@
@  - the vector table comes from picolibc's picocrt; its handler slots are
@    weak arm_*_isr symbols, so defining arm_systick_isr/arm_pendsv_isr here
@    binds the kernel handlers without a custom vector file
@  - every Cortex-M GNU port of ThreadX exports PendSV_Handler from
@    tx_thread_schedule.S (M0/M4/M7 also alias it as __tx_PendSVHandler;
@    M33 exports only PendSV_Handler), so arm_pendsv_isr branches to that
@  - the first free RAM pointer uses picolibc's `end` symbol instead of the
@    example linker script's __RAM_segment_used_end__
@  - valid for ARMv6-M (cortex-m0/1) and ARMv7-M/8-M: the DWT cycle counter
@    and system-handler priorities only exist on v7-M and later
@
@ The port deliberately does not ship this file: low-level init is strongly
@ chip- and project-specific (see ports/threadx/usage).

    .syntax unified
    .thumb

#ifdef TX_INCLUDE_USER_DEFINE_FILE
#include "tx_user.h"
#endif

    .global _tx_initialize_low_level
    .global _tx_initialize_unused_memory
    .global _tx_timer_interrupt
    .extern end
    .extern __interrupt_vector
    .extern _tx_thread_system_stack_ptr

SYSTICK_HZ      = 100
SYSTEM_CLOCK    = 6000000
SYSTICK_CYCLES  = (SYSTEM_CLOCK / SYSTICK_HZ - 1)

    .section .text._tx_initialize_low_level, "ax", %progbits
    .align 2
    .thumb_func
_tx_initialize_low_level:
    @ disable interrupts during kernel initialization
    cpsid   i

    @ first free RAM address for tx_application_define
    ldr     r0, =_tx_initialize_unused_memory
    ldr     r1, =end
    adds    r1, r1, #4
    str     r1, [r0]

    @ system stack pointer = the reset MSP from vector table slot 0
    @ (same pattern as the STM32 CubeIDE tx_initialize_low_level.S)
    ldr     r0, =_tx_thread_system_stack_ptr
    ldr     r1, =__interrupt_vector
    ldr     r1, [r1]
    str     r1, [r0]

#if defined(__ARM_ARCH_7M__) || defined(__ARM_ARCH_7EM__) || defined(__ARM_ARCH_8M_MAIN__)
    @ point VTOR at the picolibc vector table (ARMv6-M has no VTOR; there the
    @ table sits at 0x0 anyway, which is also where ours links)
    ldr     r0, =0xE000E000
    ldr     r1, =__interrupt_vector
    str     r1, [r0, #0xD08]

    @ enable the DWT cycle counter
    ldr     r0, =0xE0001000
    ldr     r1, [r0]
    orrs    r1, r1, #1
    str     r1, [r0]
#endif

    @ SysTick: nominal 6 MHz / 100 Hz; QEMU wall time is approximate and the
    @ demo asserts no wall-clock behavior
    ldr     r0, =0xE000E000
    movs    r1, #0
    str     r1, [r0, #0x10]         @ CTRL reset
    str     r1, [r0, #0x18]         @ VAL reset
    ldr     r1, =SYSTICK_CYCLES
    str     r1, [r0, #0x14]         @ LOAD
    movs    r1, #7                  @ ENABLE | TICKINT | CLKSOURCE
    str     r1, [r0, #0x10]

#if defined(__ARM_ARCH_7M__) || defined(__ARM_ARCH_7EM__) || defined(__ARM_ARCH_8M_MAIN__)
    @ system handler priorities: SVC, SysTick and PendSV lowest (0xFF)
    ldr     r0, =0xE000E000
    ldr     r1, =0x00000000         @ MemManage/BusFault/UsageFault/Reserved
    str     r1, [r0, #0xD18]
    ldr     r1, =0xFF000000         @ SVC lowest
    str     r1, [r0, #0xD1C]
    ldr     r1, =0x40FF0000         @ SysTick/PendSV low, DebugMonitor higher
    str     r1, [r0, #0xD20]
#endif

    bx      lr

    @ arm_systick_isr lives in tx_systick.c (see the comment there); this
    @ branch needs no lr juggling, so it stays in assembly
    .section .text.arm_pendsv_isr, "ax", %progbits
    .align 2
    .global arm_pendsv_isr
    .thumb_func
arm_pendsv_isr:
    b       PendSV_Handler
