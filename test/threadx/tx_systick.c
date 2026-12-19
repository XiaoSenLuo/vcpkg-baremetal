/* SysTick handler binding picolibc's weak arm_systick_isr slot to the
 * ThreadX timer interrupt. Kept in C (not in tx_initialize_low_level.S) so
 * the compiler picks the correct POP encoding per architecture: on
 * ARMv6-M "pop {r0, lr}" has no 16-bit encoding, and the assembler of a
 * unified-syntax .S compiled without -march hints can reject it. */

#include "tx_api.h"

/* internal kernel entry points, not declared in the public headers */
void _tx_timer_interrupt(void);
#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
void _tx_execution_isr_enter(void);
void _tx_execution_isr_exit(void);
#endif

void arm_systick_isr(void)
{
#ifdef TX_ENABLE_EXECUTION_CHANGE_NOTIFY
    _tx_execution_isr_enter();
    _tx_timer_interrupt();
    _tx_execution_isr_exit();
#else
    _tx_timer_interrupt();
#endif
}
