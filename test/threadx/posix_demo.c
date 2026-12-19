/* POSIX compatibility layer demo, adapted from upstream
 * utility/rtos_compatibility_layers/posix/posix_demo.c (six pthreads of
 * different priorities exercising a POSIX message queue, a named semaphore
 * and a mutex). Adapted for the test framework: bounded loops, a polling
 * verifier (the layer has no pthread_join/pthread_cancel), per-component
 * PASS/FAIL output, ALL-PASS last, semihosting exit. */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pthread.h"

#define DEMO_STACK_SIZE 2048
#define MAX_MESSAGE_SIZE 50
#define DEMO_FREE_MEM_SIZE (192 * 1024)
#define P0_SLEEP_CYCLES 3
#define P0_SLEEP_MS 400
#define WORKER_ITERS 20
#define WORKER_SLEEP_MS 10
#define SEM_ITERS 10
#define MSG_TEXT "This is a test message"

/* Define the POSIX pthread object control blocks ... */

pthread_t pthread_0;
pthread_t pthread_1;
pthread_t pthread_2;
pthread_t pthread_3;
pthread_t pthread_4;
pthread_t pthread_5;

pthread_attr_t ptattr0;
pthread_attr_t ptattr1;
pthread_attr_t ptattr2;
pthread_attr_t ptattr3;
pthread_attr_t ptattr4;
pthread_attr_t ptattr5;

struct mq_attr queue_atrr;
mqd_t q_des;
sem_t *sem;
pthread_mutex_t mutex1;
pthread_mutexattr_t mta1;

/* Counters and completion flags (the verifier polls done_count). */

static ULONG pthread_0_counter;
static ULONG pthread_1_counter;
static ULONG pthread_1_message_sent;
static ULONG pthread_2_counter;
static ULONG pthread_2_message_received;
static ULONG pthread_3_counter;
static ULONG pthread_4_counter;
static ULONG pthread_5_counter;
static volatile UINT done_count;
static volatile UINT worker_ok = 1;
static volatile char worker_err[64];
static CHAR last_received[MAX_MESSAGE_SIZE];

static VOID *pthread_0_entry(VOID *);
static VOID *pthread_1_entry(VOID *);
static VOID *pthread_2_entry(VOID *);
static VOID *pthread_3_entry(VOID *);
static VOID *pthread_4_entry(VOID *);
static VOID *pthread_5_entry(VOID *);

static ULONG free_memory[DEMO_FREE_MEM_SIZE / sizeof(ULONG)];

/* Define main entry point.  */

INT main(void)
{
    /* Enter the ThreadX kernel.  */
    tx_kernel_enter();
}

static VOID msleep(ULONG ms)
{
    struct timespec ts = {.tv_sec = 0, .tv_nsec = ms * 1000000ul};
    nanosleep(&ts, 0);
}

/* Define what the initial system looks like.  */

VOID tx_application_define(VOID *first_unused_memory)
{
    VOID *storage_ptr;
    struct sched_param param;

    (void)first_unused_memory;

    queue_atrr.mq_maxmsg = 124;
    queue_atrr.mq_msgsize = MAX_MESSAGE_SIZE;

    /* Init POSIX Wrapper */
    storage_ptr = (VOID *)posix_initialize(free_memory);

    pthread_attr_init(&ptattr0);
    pthread_attr_init(&ptattr1);
    pthread_attr_init(&ptattr2);
    pthread_attr_init(&ptattr3);
    pthread_attr_init(&ptattr4);
    pthread_attr_init(&ptattr5);

    memset(&param, 0, sizeof(param));

    param.sched_priority = 10;
    pthread_attr_setschedparam(&ptattr0, &param);
    pthread_attr_setstackaddr(&ptattr0, storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_0, &ptattr0, pthread_0_entry, NULL);

    param.sched_priority = 15;
    pthread_attr_setschedparam(&ptattr1, &param);
    pthread_attr_setstackaddr(&ptattr1, (VOID *)storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_1, &ptattr1, pthread_1_entry, NULL);

    param.sched_priority = 20;
    pthread_attr_setschedparam(&ptattr2, &param);
    pthread_attr_setstackaddr(&ptattr2, (VOID *)storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_2, &ptattr2, pthread_2_entry, NULL);

    param.sched_priority = 25;
    pthread_attr_setschedparam(&ptattr3, &param);
    pthread_attr_setstackaddr(&ptattr3, (VOID *)storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_3, &ptattr3, pthread_3_entry, NULL);

    param.sched_priority = 30;
    pthread_attr_setschedparam(&ptattr4, &param);
    pthread_attr_setstackaddr(&ptattr4, (VOID *)storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_4, &ptattr4, pthread_4_entry, NULL);

    param.sched_priority = 5;
    pthread_attr_setschedparam(&ptattr5, &param);
    pthread_attr_setstackaddr(&ptattr5, (VOID *)storage_ptr);
    storage_ptr = (int *)storage_ptr + DEMO_STACK_SIZE;
    pthread_create(&pthread_5, &ptattr5, pthread_5_entry, NULL);

    /* Create a message queue, a named semaphore and a mutex.  */
    q_des = mq_open("Queue", O_CREAT | O_RDWR, 0, &queue_atrr);
    sem = sem_open("Sem0", O_CREAT | O_EXCL, 0, 1);
    pthread_mutex_init(&mutex1, NULL);
    (void)mta1;
}

/* Define the test pthreads.  */

static VOID *pthread_0_entry(VOID *input)
{
    UINT cycle;
    UINT poll;
    UINT failures = 0;

    (void)input;

#define CHECK(name, cond)                                     \
    do                                                        \
    {                                                         \
        printf("%-16s %s\n", name, (cond) ? "PASS" : "FAIL"); \
        if (!(cond))                                          \
            failures++;                                       \
    } while (0)

    /* highest priority: sleep while the workers make progress */
    for (cycle = 0; cycle < P0_SLEEP_CYCLES; cycle++)
    {
        pthread_0_counter++;
        msleep(P0_SLEEP_MS);
    }

    /* the layer has no pthread_join: poll for the five workers */
    for (poll = 0; poll < 5000 && done_count < 5; poll++)
        msleep(1);

    CHECK("mq", pthread_1_message_sent == WORKER_ITERS
              && pthread_2_message_received == WORKER_ITERS
              && worker_ok);
    CHECK("semaphore", pthread_3_counter == SEM_ITERS && worker_ok);
    CHECK("mutex", pthread_4_counter == SEM_ITERS && pthread_5_counter == SEM_ITERS && worker_ok);
    CHECK("join-done", done_count == 5);
    CHECK("p0-sleep", pthread_0_counter == P0_SLEEP_CYCLES);

    if (!worker_ok)
        printf("worker-err: %s\n", (const char *)worker_err);

    printf("%s\n", failures == 0 ? "ALL-PASS" : "ALL-FAIL");
    exit(failures == 0 ? 0 : 1);
#undef CHECK
}

static VOID *pthread_1_entry(VOID *input)
{
    ULONG i;

    (void)input;
    for (i = 0; i < WORKER_ITERS; i++)
    {
        pthread_1_counter++;
        if (mq_send(q_des, MSG_TEXT, strlen(MSG_TEXT), 3) != OK)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "mq_send i=%lu", i);
            worker_ok = 0;
            break;
        }
        pthread_1_message_sent++;
        msleep(WORKER_SLEEP_MS);
    }
    done_count++;
    return NULL;
}

static VOID *pthread_2_entry(VOID *input)
{
    CHAR buffer[MAX_MESSAGE_SIZE];
    ULONG priority;
    ULONG i;

    (void)input;
    for (i = 0; i < WORKER_ITERS; i++)
    {
        pthread_2_counter++;
        if (mq_receive(q_des, buffer, MAX_MESSAGE_SIZE, &priority) == ERROR)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "mq_receive i=%lu", i);
            worker_ok = 0;
            break;
        }
        if (memcmp(buffer, MSG_TEXT, strlen(MSG_TEXT)) != 0)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "mq_bad_content i=%lu", i);
            worker_ok = 0;
            break;
        }
        memcpy(last_received, buffer, strlen(MSG_TEXT));
        memcpy(last_received, buffer, sizeof(last_received));
        pthread_2_message_received++;
        msleep(WORKER_SLEEP_MS);
    }
    done_count++;
    return NULL;
}

static VOID *pthread_3_entry(VOID *input)
{
    ULONG i;

    (void)input;
    for (i = 0; i < SEM_ITERS; i++)
    {
        pthread_3_counter++;
        if (sem_wait(sem) != OK)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "sem_wait i=%lu", i);
            worker_ok = 0;
            break;
        }
        msleep(WORKER_SLEEP_MS);
        if (sem_post(sem) != OK)
        {
            worker_ok = 0;
            break;
        }
    }
    done_count++;
    return NULL;
}

static VOID *pthread_4_entry(VOID *input)
{
    ULONG i;

    (void)input;
    for (i = 0; i < SEM_ITERS; i++)
    {
        pthread_4_counter++;
        if (pthread_mutex_lock(&mutex1) != OK)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "mx4_lock i=%lu", i);
            worker_ok = 0;
            break;
        }
        msleep(WORKER_SLEEP_MS);
        if (pthread_mutex_unlock(&mutex1) != OK)
        {
            snprintf((char *)worker_err, sizeof(worker_err), "mx4_unlock i=%lu", i);
            worker_ok = 0;
            break;
        }
    }
    done_count++;
    return NULL;
}

static VOID *pthread_5_entry(VOID *input)
{
    ULONG i;

    (void)input;
    for (i = 0; i < SEM_ITERS; i++)
    {
        pthread_5_counter++;
        if (pthread_mutex_lock(&mutex1) != OK)
        {
            worker_ok = 0;
            break;
        }
        msleep(WORKER_SLEEP_MS);
        if (pthread_mutex_unlock(&mutex1) != OK)
        {
            worker_ok = 0;
            break;
        }
    }
    done_count++;
    return NULL;
}
