/* API smoke for build-tier variants: touches the header/ABI surface gated by
 * the selected features without needing malloc or an OS layer at link time.
 * Never executed (no runtime tier). */
#include <stdio.h>
#include <string.h>

#ifdef PICOLIBC_TEST_WCHAR
#include <wchar.h>
#endif

int main(void)
{
    char buf[16];
    int ok = 1;

    strcpy(buf, "picolibc");
    ok = ok && strcmp(buf, "picolibc") == 0;
    ok = ok && strlen(buf) == 8;
    ok = ok && snprintf(buf, sizeof(buf), "%d", 42) == 2 && strcmp(buf, "42") == 0;

#ifdef PICOLIBC_TEST_WCHAR
    {
        wchar_t wbuf[16];
        ok = ok && swprintf(wbuf, sizeof(wbuf) / sizeof(wbuf[0]), L"%ls", L"picolibc") == 8;
        ok = ok && wcscmp(wbuf, L"picolibc") == 0;
    }
#endif

    return ok ? 0 : 1;
}
