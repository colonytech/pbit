#include <inttypes.h>
#include <stdio.h>
#include <string.h>
#include "phi_fib.inc"

int main(void) {
    phi_ladder w = {{0}, {0}, {0}, {0}}, was;
    w.f0[0] = 1;
    w.f1[0] = 1;
    was = w;
    fib_step(&w);
    fib_step_back(&w);
    if (memcmp(&w, &was, sizeof w) != 0) return 2;
    fill_fib_table(&w);
    uint64_t f0 = w.out[0], f10 = w.out[10], f89 = w.out[89];
    uint64_t h = 1469598103934665603ULL;
    for (size_t i = 0; i < sizeof w; ++i) h = (h ^ ((const unsigned char *)&w)[i]) * 1099511628211ULL;
    fill_fib_table_back(&w);
    int ok = (f0 == 1ULL) && (f10 == 144ULL) && (f89 == 4660046610375530309ULL) && (memcmp(&w, &was, sizeof w) == 0);
    printf("GLEAN_PHI_FIB: world=%zuB F2=%" PRIu64 " F12=%" PRIu64 " F91=%" PRIu64 " digest=%016llx %s\n",
           sizeof w, f0, f10, f89, (unsigned long long)h, ok ? "returned" : "FAILED");
    return !ok;
}
