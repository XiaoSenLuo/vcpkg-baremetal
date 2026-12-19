/* Consumer-provided ThreadX custom configuration, injected through
 * THREADX_CUSTOM_CONF_FILE (ARM_NONE_TRIPLETS_OPTION_FILE loop). The port
 * copies it to include/tx_custom.h and the generated tx_user.h includes it
 * for both the library build and consumer compilations. */

#ifndef TX_CUSTOM_H
#define TX_CUSTOM_H

/* observable runtime behavior: check thread stacks for overflow/corruption
 * on suspend (the demo suspends constantly via tx_thread_sleep) */
#define TX_ENABLE_STACK_CHECKING

#endif /* TX_CUSTOM_H */
