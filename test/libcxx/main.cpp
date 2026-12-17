/* Self-checking semihosting demo: every check prints PASS/FAIL, the last line
 * is ALL-PASS or ALL-FAIL, and returning from main lets picolibc's semihosting
 * crt0 call exit(), terminating QEMU. The exceptions/RTTI sections are gated
 * on the features the preset installed (and the compile options the CMake
 * project re-enables for them). */
#include <cstdio>
#include <vector>
#include <string>
#include <memory>
#include <algorithm>

#ifdef LIBCXX_TEST_EXCEPTIONS
#include <stdexcept>
#endif

static int failures = 0;

static void check(const char *name, int ok)
{
    printf("%-14s %s\n", name, ok ? "PASS" : "FAIL");
    if (!ok)
        failures++;
}

int main(void)
{
    std::vector<int> v{5, 3, 1, 4, 2};
    std::sort(v.begin(), v.end());
    check("vector-sort", v.size() == 5 && v[0] == 1 && v[4] == 5);

    std::string s("libc");
    s += "xx";
    check("string", s == "libcxx" && s.size() == 6);

    auto p = std::make_unique<unsigned>(42u);
    check("unique-ptr", p != nullptr && *p == 42u);

    std::vector<std::string> vs{"b", "a", "c"};
    std::sort(vs.begin(), vs.end());
    check("string-vector", vs.size() == 3 && vs[0] == "a" && vs[2] == "c");

#ifdef LIBCXX_TEST_EXCEPTIONS
    {
        int caught = 0;
        try
        {
            throw std::runtime_error("boom");
        }
        catch (const std::exception &e)
        {
            caught = e.what()[0] == 'b';
        }
        check("exceptions", caught);
    }
#endif

#ifdef LIBCXX_TEST_RTTI
    {
        struct Base
        {
            virtual ~Base() = default;
        };
        struct Derived : Base
        {
        };
        Base *b = new Derived;
        check("typeid", typeid(*b) == typeid(Derived));
        check("dynamic-cast", dynamic_cast<Derived *>(b) != nullptr);
        delete b;
    }
#endif

    printf("%s\n", failures == 0 ? "ALL-PASS" : "ALL-FAIL");
    return failures == 0 ? 0 : 1;
}
