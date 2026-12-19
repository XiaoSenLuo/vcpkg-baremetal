/* FreeRTOS compatibility layer demo: two tasks pass a numbered sequence
 * through a queue (xQueueSend/xQueueReceive), the receiver delays with
 * vTaskDelay (tick mapping onto ThreadX), verifies order and count, then
 * prints the report and exits through semihosting. The FreeRTOSConfig.h the
 * layer was built with is installed on the target's include path
 * (conf/freertos-conf.cmake loop), so plain includes resolve there.
 *
 * TX_FREERTOS_AUTO_INIT=0 contract (manual boot): the app owns main(),
 * tx_kernel_enter() and tx_application_define(), and calls the exported
 * tx_freertos_init() to set up the layer's byte pool and idle task before
 * the first allocation; vTaskStartScheduler() is a no-op because the
 * ThreadX scheduler is already running. */

#include <stdio.h>
#include <stdlib.h>
#include "FreeRTOS.h"
#include "task.h"
#include "queue.h"

#define DEMO_MESSAGES 8

static QueueHandle_t demo_queue;

static void sender_task(void *arg)
{
    unsigned long value;
    (void)arg;

    for (value = 0; value < DEMO_MESSAGES; value++)
    {
        if (xQueueSend(demo_queue, &value, portMAX_DELAY) != pdTRUE)
        {
            printf("queue-send      FAIL\n");
            exit(1);
        }
    }
    vTaskDelete(NULL);
}

static void receiver_task(void *arg)
{
    unsigned long value;
    unsigned long expected = 0;
    int failures = 0;
    BaseType_t got;
    (void)arg;

    while (expected < DEMO_MESSAGES)
    {
        got = xQueueReceive(demo_queue, &value, portMAX_DELAY);
        if (got != pdTRUE || value != expected)
        {
            printf("%-16s FAIL\n", "queue-recv");
            failures++;
            break;
        }
        expected++;
        vTaskDelay(1);
    }

    printf("%-16s %s\n", "task-count",
           uxTaskGetNumberOfTasks() >= 3 ? "PASS" : "FAIL");
    printf("%-16s %s\n", "queue",
           failures == 0 && expected == DEMO_MESSAGES ? "PASS" : "FAIL");

    printf("%s\n", failures == 0 ? "ALL-PASS" : "ALL-FAIL");
    exit(failures == 0 ? 0 : 1);
}

int main(void)
{
    /* Enter the ThreadX kernel; the demo continues in tx_application_define. */
    tx_kernel_enter();
}

void tx_application_define(void *first_unused_memory)
{
    (void)first_unused_memory;

    /* layer's byte pool and idle task, before any allocation */
    if (tx_freertos_init() != TX_SUCCESS)
    {
        printf("txfr-init       FAIL\nALL-FAIL\n");
        exit(1);
    }

    demo_queue = xQueueCreate(DEMO_MESSAGES, sizeof(unsigned long));
    if (demo_queue == NULL)
    {
        printf("queue-create    FAIL\nALL-FAIL\n");
        exit(1);
    }

    if (xTaskCreate(receiver_task, "recv", configMINIMAL_STACK_SIZE + 256,
                    NULL, tskIDLE_PRIORITY + 2, NULL) != pdPASS
        || xTaskCreate(sender_task, "send", configMINIMAL_STACK_SIZE + 256,
                       NULL, tskIDLE_PRIORITY + 1, NULL) != pdPASS)
    {
        printf("task-create     FAIL\nALL-FAIL\n");
        exit(1);
    }
}
