/* ThreadX kernel matrix demo, adapted from upstream samples/demo_threadx.c
 * (eight threads of different priorities exercising the message queue,
 * semaphore, mutex, event flags group, byte pool and block pool). Adapted
 * for the test framework: the demo runs for a bounded number of cycles,
 * then thread 0 terminates the workers, verifies every counter and prints
 * one PASS/FAIL line per component; the last line is ALL-PASS or ALL-FAIL
 * and exit() terminates QEMU through semihosting. */

#include <stdio.h>
#include <stdlib.h>
#include "tx_api.h"

#define DEMO_STACK_SIZE 1024
#define DEMO_MAIN_STACK_SIZE 2048 /* thread 0 prints the report */
/* 7x1024 + 2048 + 400 (queue) + 100 (block pool) = 9704 bytes of payloads;
 * byte-pool internal alignment overhead per allocation needs headroom on
 * top (with a tight pool the last tx_byte_allocate fails with TX_NO_MEMORY
 * and its untouched NULL result pointer then points the block pool at the
 * vector table) */
#define DEMO_BYTE_POOL_SIZE 12000
#define DEMO_BLOCK_POOL_SIZE 100
#define DEMO_QUEUE_SIZE 100
#define DEMO_CYCLE_COUNT 5

/* Define the ThreadX object control blocks...  */

TX_THREAD thread_0;
TX_THREAD thread_1;
TX_THREAD thread_2;
TX_THREAD thread_3;
TX_THREAD thread_4;
TX_THREAD thread_5;
TX_THREAD thread_6;
TX_THREAD thread_7;
TX_QUEUE queue_0;
TX_SEMAPHORE semaphore_0;
TX_MUTEX mutex_0;
TX_EVENT_FLAGS_GROUP event_flags_0;
TX_BYTE_POOL byte_pool_0;
TX_BLOCK_POOL block_pool_0;
UCHAR memory_area[DEMO_BYTE_POOL_SIZE];

/* Define the counters used in the demo application...  */

ULONG thread_0_counter;
ULONG thread_1_counter;
ULONG thread_1_messages_sent;
ULONG thread_2_counter;
ULONG thread_2_messages_received;
ULONG thread_3_counter;
ULONG thread_4_counter;
ULONG thread_5_counter;
ULONG thread_6_counter;
ULONG thread_7_counter;

/* creation status of every object, checked by the report (all must be
 * TX_SUCCESS; kept as booleans because error-checking reductions change the
 * wrapper behavior but never the success return of a valid call) */

static UINT create_ok[25]; /* 15 create calls + 10 byte-pool allocations */
static volatile UINT thread_2_sequence_ok = 1;
static volatile UINT thread_3_ok = 1;
static volatile UINT thread_4_ok = 1;
static volatile UINT thread_5_ok = 1;
static volatile UINT thread_6_ok = 1;
static volatile UINT thread_7_ok = 1;
static volatile ULONG ticks_at_verify;

/* Define thread prototypes.  */

void thread_0_entry(ULONG thread_input);
void thread_1_entry(ULONG thread_input);
void thread_2_entry(ULONG thread_input);
void thread_3_and_4_entry(ULONG thread_input);
void thread_5_entry(ULONG thread_input);
void thread_6_and_7_entry(ULONG thread_input);

/* Define main entry point.  */

int main(void)
{
    /* Enter the ThreadX kernel.  */
    tx_kernel_enter();
}

/* Define what the initial system looks like.  */

void tx_application_define(void *first_unused_memory)
{
    CHAR *pointer = TX_NULL;
    UINT i = 0;

    (void)first_unused_memory;

    /* Create a byte memory pool from which to allocate the thread stacks.  */
    create_ok[i++] = tx_byte_pool_create(&byte_pool_0, "byte pool 0", memory_area, DEMO_BYTE_POOL_SIZE);

    /* Allocate the (larger) stack for thread 0, the reporting thread.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_MAIN_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_0, "thread 0", thread_0_entry, 0,
                                      pointer, DEMO_MAIN_STACK_SIZE,
                                      1, 1, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Create threads 1 and 2. These threads pass information through a ThreadX
       message queue.  It is also interesting to note that these threads have a time
       slice.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_1, "thread 1", thread_1_entry, 1,
                                      pointer, DEMO_STACK_SIZE,
                                      16, 16, 4, TX_AUTO_START);

    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_2, "thread 2", thread_2_entry, 2,
                                      pointer, DEMO_STACK_SIZE,
                                      16, 16, 4, TX_AUTO_START);

    /* Create threads 3 and 4.  These threads compete for a ThreadX counting semaphore.
       An interesting thing here is that both threads share the same instruction area.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_3, "thread 3", thread_3_and_4_entry, 3,
                                      pointer, DEMO_STACK_SIZE,
                                      8, 8, TX_NO_TIME_SLICE, TX_AUTO_START);

    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_4, "thread 4", thread_3_and_4_entry, 4,
                                      pointer, DEMO_STACK_SIZE,
                                      8, 8, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Create thread 5.  This thread simply pends on an event flag which will be set
       by thread_0.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_5, "thread 5", thread_5_entry, 5,
                                      pointer, DEMO_STACK_SIZE,
                                      4, 4, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Create threads 6 and 7.  These threads compete for a ThreadX mutex.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_6, "thread 6", thread_6_and_7_entry, 6,
                                      pointer, DEMO_STACK_SIZE,
                                      8, 8, TX_NO_TIME_SLICE, TX_AUTO_START);

    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_STACK_SIZE, TX_NO_WAIT);
    create_ok[i++] = tx_thread_create(&thread_7, "thread 7", thread_6_and_7_entry, 7,
                                      pointer, DEMO_STACK_SIZE,
                                      8, 8, TX_NO_TIME_SLICE, TX_AUTO_START);

    /* Allocate the message queue.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_QUEUE_SIZE * sizeof(ULONG), TX_NO_WAIT);

    /* Create the message queue shared by threads 1 and 2.  */
    create_ok[i++] = tx_queue_create(&queue_0, "queue 0", TX_1_ULONG, pointer, DEMO_QUEUE_SIZE * sizeof(ULONG));

    /* Create the semaphore used by threads 3 and 4.  */
    create_ok[i++] = tx_semaphore_create(&semaphore_0, "semaphore 0", 1);

    /* Create the event flags group used by threads 0 and 5.  */
    create_ok[i++] = tx_event_flags_create(&event_flags_0, "event flags 0");

    /* Create the mutex used by thread 6 and 7 without priority inheritance.  */
    create_ok[i++] = tx_mutex_create(&mutex_0, "mutex 0", TX_NO_INHERIT);

    /* Allocate the memory for a small block pool.  */
    create_ok[i++] = tx_byte_allocate(&byte_pool_0, (VOID **)&pointer, DEMO_BLOCK_POOL_SIZE, TX_NO_WAIT);

    /* Create a block memory pool to allocate a message buffer from.  */
    create_ok[i++] = tx_block_pool_create(&block_pool_0, "block pool 0", sizeof(ULONG), pointer, DEMO_BLOCK_POOL_SIZE);

    /* Allocate a block and release the block memory.  */
    {
        VOID *block = TX_NULL;
        create_ok[i++] = tx_block_allocate(&block_pool_0, &block, TX_NO_WAIT);
        create_ok[i++] = tx_block_release(block);
    }
}

/* Define the test threads.  */

void thread_0_entry(ULONG thread_input)
{
    UINT status;
    UINT cycle;
    UINT failures = 0;
    UINT i;

    (void)thread_input;

    /* Run the demo for a bounded number of cycles, then stop the workers and
       verify. This thread has the highest priority, so the sleeps below let
       every worker make progress first. */
    for (cycle = 0; cycle < DEMO_CYCLE_COUNT; cycle++)
    {
        thread_0_counter++;

        /* Sleep for 10 ticks.  */
        tx_thread_sleep(10);

        /* Set event flag 0 to wakeup thread 5.  */
        status = tx_event_flags_set(&event_flags_0, 0x1, TX_OR);
        if (status != TX_SUCCESS)
            return; /* kernel broken: leave the loop, report all-zero state */
    }

    tx_thread_terminate(&thread_1);
    tx_thread_terminate(&thread_2);
    tx_thread_terminate(&thread_3);
    tx_thread_terminate(&thread_4);
    tx_thread_terminate(&thread_5);
    tx_thread_terminate(&thread_6);
    tx_thread_terminate(&thread_7);
    ticks_at_verify = tx_time_get();

    /* Verify and report: one PASS/FAIL line per component, ALL-PASS last. */

    for (i = 0; i < sizeof(create_ok) / sizeof(create_ok[0]); i++)
    {
        if (create_ok[i] != TX_SUCCESS)
        {
            printf("create[%u]        FAIL (%u)\n", (unsigned)i, (unsigned)create_ok[i]);
            failures++;
        }
    }

#define CHECK(name, cond)                                     \
    do                                                        \
    {                                                         \
        printf("%-16s %s\n", name, (cond) ? "PASS" : "FAIL"); \
        if (!(cond))                                          \
            failures++;                                       \
    } while (0)

    CHECK("thread-0", thread_0_counter == DEMO_CYCLE_COUNT);
    CHECK("queue", thread_1_counter > 0 && thread_2_messages_received > 0 && thread_2_sequence_ok);
    CHECK("semaphore", thread_3_counter > 0 && thread_4_counter > 0 && thread_3_ok && thread_4_ok);
    CHECK("event-flags", thread_5_counter >= DEMO_CYCLE_COUNT && thread_5_ok);
    CHECK("mutex", thread_6_counter > 0 && thread_7_counter > 0 && thread_6_ok && thread_7_ok);
    CHECK("tick", ticks_at_verify >= (DEMO_CYCLE_COUNT * 10));
    CHECK("time-get", tx_time_get() >= ticks_at_verify);

#undef CHECK

    printf("%s\n", failures == 0 ? "ALL-PASS" : "ALL-FAIL");
    exit(failures == 0 ? 0 : 1);
}

void thread_1_entry(ULONG thread_input)
{
    UINT status;

    (void)thread_input;

    /* This thread simply sends messages to a queue shared by thread 2.  */
    while (1)
    {
        thread_1_counter++;

        /* Send message to queue 0.  */
        status = tx_queue_send(&queue_0, &thread_1_messages_sent, TX_WAIT_FOREVER);

        /* Check completion status.  */
        if (status != TX_SUCCESS)
            break;

        /* Increment the message sent.  */
        thread_1_messages_sent++;
    }
}

void thread_2_entry(ULONG thread_input)
{
    ULONG received_message;
    UINT status;

    (void)thread_input;

    /* This thread retrieves messages placed on the queue by thread 1.  */
    while (1)
    {
        thread_2_counter++;

        /* Retrieve a message from the queue.  */
        status = tx_queue_receive(&queue_0, &received_message, TX_WAIT_FOREVER);

        /* Check completion status and make sure the message is what we
           expected.  */
        if ((status != TX_SUCCESS) || (received_message != thread_2_messages_received))
        {
            thread_2_sequence_ok = 0;
            break;
        }

        /* Otherwise, all is okay.  Increment the received message count.  */
        thread_2_messages_received++;
    }
}

void thread_3_and_4_entry(ULONG thread_input)
{
    UINT status;

    /* This function is executed from thread 3 and thread 4.  As the loop
       below shows, these function compete for ownership of semaphore_0.  */
    while (1)
    {
        if (thread_input == 3)
            thread_3_counter++;
        else
            thread_4_counter++;

        /* Get the semaphore with suspension.  */
        status = tx_semaphore_get(&semaphore_0, TX_WAIT_FOREVER);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 3)
                thread_3_ok = 0;
            else
                thread_4_ok = 0;
            break;
        }

        /* Sleep for 2 ticks to hold the semaphore.  */
        tx_thread_sleep(2);

        /* Release the semaphore.  */
        status = tx_semaphore_put(&semaphore_0);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 3)
                thread_3_ok = 0;
            else
                thread_4_ok = 0;
            break;
        }
    }
}

void thread_5_entry(ULONG thread_input)
{
    UINT status;
    ULONG actual_flags;

    (void)thread_input;

    /* This thread simply waits for an event in a forever loop.  */
    while (1)
    {
        thread_5_counter++;

        /* Wait for event flag 0.  */
        status = tx_event_flags_get(&event_flags_0, 0x1, TX_OR_CLEAR,
                                    &actual_flags, TX_WAIT_FOREVER);

        /* Check status.  */
        if ((status != TX_SUCCESS) || (actual_flags != 0x1))
        {
            thread_5_ok = 0;
            break;
        }
    }
}

void thread_6_and_7_entry(ULONG thread_input)
{
    UINT status;

    /* This function is executed from thread 6 and thread 7.  As the loop
       below shows, these function compete for ownership of mutex_0.  */
    while (1)
    {
        if (thread_input == 6)
            thread_6_counter++;
        else
            thread_7_counter++;

        /* Get the mutex with suspension.  */
        status = tx_mutex_get(&mutex_0, TX_WAIT_FOREVER);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 6)
                thread_6_ok = 0;
            else
                thread_7_ok = 0;
            break;
        }

        /* Get the mutex again with suspension.  This shows
           that an owning thread may retrieve the mutex it
           owns multiple times.  */
        status = tx_mutex_get(&mutex_0, TX_WAIT_FOREVER);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 6)
                thread_6_ok = 0;
            else
                thread_7_ok = 0;
            break;
        }

        /* Sleep for 2 ticks to hold the mutex.  */
        tx_thread_sleep(2);

        /* Release the mutex.  */
        status = tx_mutex_put(&mutex_0);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 6)
                thread_6_ok = 0;
            else
                thread_7_ok = 0;
            break;
        }

        /* Release the mutex again.  This will actually
           release ownership since it was obtained twice.  */
        status = tx_mutex_put(&mutex_0);

        /* Check status.  */
        if (status != TX_SUCCESS)
        {
            if (thread_input == 6)
                thread_6_ok = 0;
            else
                thread_7_ok = 0;
            break;
        }
    }
}
