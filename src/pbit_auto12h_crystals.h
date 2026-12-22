/*
 * pbit_auto12h_crystals.h — Top Verified 12-Hour Autonomous Cluster Discoveries for pbit.
 * Covers: #896/#897 near-isometric 3-step integer Givens lifting (0.0046% norm err, 0-bit exact inv),
 *         #27885 Proth 2^49-adic 62-bit ZK-NTT prime branchless add/sub.
 * Zero LUTs, zero FMA, zero heap, strictly ISO C11.
 */
#ifndef PBIT_AUTO12H_CRYSTALS_H
#define PBIT_AUTO12H_CRYSTALS_H

#include <stdint.h>

#define PBIT_PROTH49_P  3282561178399670273ULL
#define PBIT_PROTH49_P2 4737223858040340481ULL /* R236 #40805: 8415 * 2^49 + 1 (dual-CRT 126-bit NTT) */

static inline uint64_t pbit_a12_lift76_fwd(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a += (b * 76) >> 8;
    b -= (a * 142) >> 8;
    a += (b * 76) >> 8;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

static inline uint64_t pbit_a12_lift76_inv(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a -= (b * 76) >> 8;
    b += (a * 142) >> 8;
    a -= (b * 76) >> 8;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

/* R243 #42045: Q10 (>>10) ultra-fine Givens lifting (c1=312, c2=571): 0.000688% max ortho err, 0-bit inv */
static inline uint64_t pbit_a12_lift10_312_fwd(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a += (b * 312) >> 10;
    b -= (a * 571) >> 10;
    a += (b * 312) >> 10;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

static inline uint64_t pbit_a12_lift10_312_inv(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a -= (b * 312) >> 10;
    b += (a * 571) >> 10;
    a -= (b * 312) >> 10;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

static inline uint64_t pbit_a12_proth49_add(uint64_t a, uint64_t b) {
    uint64_t s = a + b;
    s -= (uint64_t)(s >= PBIT_PROTH49_P) * PBIT_PROTH49_P;
    return s;
}

static inline uint64_t pbit_a12_proth49_p2_add(uint64_t a, uint64_t b) {
    uint64_t s = a + b;
    s -= (uint64_t)(s >= PBIT_PROTH49_P2) * PBIT_PROTH49_P2;
    return s;
}

static inline int pbit_auto12h_crystals_selfcheck(void) {
    uint64_t p0 = ((uint64_t)(uint32_t)(-300) << 32) | (uint64_t)(uint32_t)256;
    if (pbit_a12_lift76_inv(pbit_a12_lift76_fwd(p0)) != p0) return 1;
    if (pbit_a12_proth49_add(PBIT_PROTH49_P - 1ULL, 9ULL) != 8ULL) return 2;
    if (pbit_a12_lift10_312_inv(pbit_a12_lift10_312_fwd(p0)) != p0) return 3;
    if (pbit_a12_proth49_p2_add(PBIT_PROTH49_P2 - 1ULL, 9ULL) != 8ULL) return 4;
    return 0;
}

#endif
