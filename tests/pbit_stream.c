/* Run one reversible word program in both orders, across partial windows,
   a stopped visitor and a retry. Check every absolute position and word.
   The input array belongs to the caller. The slab stays at 237,600 bytes. */
#include "../src/pbit_window.h"
#include <stdio.h>

enum { LONG_RUN = 65539 };
static uint64_t input[LONG_RUN];
static const uint64_t start = UINT64_C(0xcafe01234abcde78);

typedef struct {
    size_t total, seen, stop;
    uint32_t width;
    int reverse;
    uint64_t value;
} Run;

static int visit(void *ctx, size_t index, uint64_t word) {
    Run *r = ctx;
    if (r->seen >= r->total) return 1;
    const size_t position = r->reverse ? r->total - 1 - r->seen : r->seen;
    const size_t left = r->total - (r->seen / r->width) * r->width;
    const size_t current = left < r->width ? left : r->width;
    if (index != position || word != input[position] ||
        pbit_vault_count() != current || pbit_undo_depth() != current ||
        pbit_undo_overflow_count() || pbit_resident_slab_bytes() != 237600)
        return 1;
    if (r->seen == r->stop) return 1;
    if (r->reverse) {
        r->value = ((r->value >> 7) | (r->value << 57)) ^ word;
    } else {
        r->value ^= word;
        r->value = (r->value << 7) | (r->value >> 57);
    }
    ++r->seen;
    return 0;
}

static int local_visit(void *ctx, uint32_t index, uint64_t word) {
    return visit(ctx, index, word);
}

static int restored(void) {
    return !pbit_vault_count() && !pbit_undo_depth() &&
           !pbit_undo_overflow_count() && pbit_verify_vault() &&
           !(pbit_seal_word(0) | pbit_seal_word(1) |
             pbit_seal_word(2) | pbit_seal_word(3));
}

static int roundtrip(size_t n, uint32_t width, size_t stop) {
    Run f = {n, 0, stop, width, 0, start};
    const char *err = n <= width
        ? pbit_visit_window(input, (uint32_t)n, local_visit, &f)
        : pbit_visit_stream(input, n, width, 0, visit, &f);
    if ((err != NULL) != (stop < n) || f.seen != stop || !restored()) return 1;
    Run b = {f.seen, 0, f.seen, width, 1, f.value};
    err = pbit_visit_stream(input, b.total, width, 1, visit, &b);
    if (err || b.seen != f.seen || b.value != start || !restored()) return 1;
    printf("pbit stream %zu words, window %u, %zu out and back, "
           "1 logical petabit, %u slab bytes\n", n, width, b.seen,
           (unsigned)pbit_resident_slab_bytes());
    return 0;
}

int main(void) {
    for (size_t i = 0; i < LONG_RUN; ++i)
        input[i] = (uint64_t)i * UINT64_C(0x9e3779b97f4a7c15);
    input[1024] = UINT64_MAX;
    pbit_init(1, 51);
    if (roundtrip(1024, 1024, 1024) || roundtrip(1025, 1, 1025) ||
        roundtrip(4097, 127, 4097) || roundtrip(LONG_RUN, 1024, 2053) ||
        roundtrip(LONG_RUN, 1024, LONG_RUN)) {
        fputs("pbit stream delivery or rewind failed\n", stderr);
        return 1;
    }
    return 0;
}
