/* Self-checking semihosting demo: every check prints PASS/FAIL, the last line
 * is ALL-PASS or ALL-FAIL, and exit() terminates QEMU through semihosting.
 * With PICOLIBC_TEST_MALLOC_ABORT the demo additionally triggers a malloc
 * usage error after the regular checks pass. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int failures = 0;

static void check(const char *name, int ok)
{
    printf("%-14s %s\n", name, ok ? "PASS" : "FAIL");
    if (!ok)
        failures++;
}

int main(void)
{
    char buf[32];
    char *p;

    strcpy(buf, "picolibc");
    check("strcmp", strcmp(buf, "picolibc") == 0);

    memset(buf, 'x', sizeof(buf));
    check("memset", buf[31] == 'x');

    p = malloc(128);
    if (p != NULL)
    {
        memset(p, 0x5a, 128);
        check("malloc", ((unsigned char *)p)[0] == 0x5a && ((unsigned char *)p)[127] == 0x5a);
        free(p);
    }
    else
    {
        check("malloc", 0);
    }

    check("printf-int", snprintf(buf, sizeof(buf), "%d/%s", 42, "x") == 4 && strcmp(buf, "42/x") == 0);

#ifdef PICOLIBC_TEST_MALLOC_ABORT
    printf("MALLOC-PASS\n");
    fflush(stdout);
    {
        /* volatile laundering keeps the compiler from folding away the
         * second free (double free is UB, so -O3 would eliminate it) */
        char *volatile q = malloc(64);
        free(q);
        free(q); /* malloc usage error: must abort, never reach exit() */
        printf("MALLOC-NO-ABORT\n");
        fflush(stdout);
    }
#endif

    printf("%s\n", failures == 0 ? "ALL-PASS" : "ALL-FAIL");
    exit(failures == 0 ? 0 : 1);
}
