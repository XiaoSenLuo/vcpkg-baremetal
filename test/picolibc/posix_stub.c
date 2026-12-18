/* Entry point and POSIX surface for build-tier variants (no OS library, no
 * crt0). A plain object file contributes every symbol unconditionally, so
 * resolution does not depend on archive scan order. Never executed: the
 * variants that link this file have no runtime tier. */

int main(void);

void _start(void)
{
    main();
    for (;;)
    {
    }
}

int open(const char *path, int flags, ...)
{
    (void)path;
    (void)flags;
    return -1;
}

int read(int fd, void *buf, unsigned int n)
{
    (void)fd;
    (void)buf;
    (void)n;
    return -1;
}

int write(int fd, const void *buf, unsigned int n)
{
    (void)fd;
    (void)buf;
    return (int)n;
}

int lseek(int fd, long offset, int whence)
{
    (void)fd;
    (void)offset;
    (void)whence;
    return -1;
}

int close(int fd)
{
    (void)fd;
    return -1;
}

int fstat(int fd, void *st)
{
    (void)fd;
    (void)st;
    return -1;
}

int isatty(int fd)
{
    (void)fd;
    return 1;
}

void _exit(int status)
{
    (void)status;
    for (;;)
    {
    }
}
