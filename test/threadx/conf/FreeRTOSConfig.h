/* FreeRTOSConfig.h for the threadx-test freertos variant, injected through
 * FREERTOS_CUSTOM_CONF_FILE (ARM_NONE_TRIPLETS_OPTION_FILE loop). Based on
 * the compat layer's config_template; the layer is built against this file
 * and installs it to include/freertos-threadx/FreeRTOSConfig.h. */

#ifndef FREERTOS_CONFIG_H
#define FREERTOS_CONFIG_H

#define configTICK_RATE_HZ                         (1000u)
#define configMAX_PRIORITIES                       (32u)
#define configMINIMAL_STACK_SIZE                   (512u)
#define configTOTAL_HEAP_SIZE                      (1024u * 128u)
#define configUSE_16_BIT_TICKS                      0
#define configSTACK_DEPTH_TYPE                     uint32_t

#define INCLUDE_vTaskDelete                        1

#define configASSERT(x)
#define TX_FREERTOS_ASSERT_FAIL()
/* 0 = manual boot contract: the app owns main()/tx_kernel_enter()/
 * tx_application_define() and calls the exported tx_freertos_init() before
 * the first allocation; vTaskStartScheduler() is then a no-op (the ThreadX
 * scheduler is already running). 1 would make the layer own the boot and
 * lazily enter the kernel inside the first FreeRTOS API call instead. */
#define TX_FREERTOS_AUTO_INIT                      0

#endif /* FREERTOS_CONFIG_H */
