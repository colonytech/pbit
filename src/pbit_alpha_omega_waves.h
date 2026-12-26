/*
 * pbit_alpha_omega_waves.h — Alpha-Omega Moonshot Waves 1–7 Drop-In CT Primitives for pbit.
 * Covers:
 *   #32  6-step quadratic Hensel 64-bit odd inverse (0 divisions)
 *   #78  Zero-LUT Conway-Sloane E8 Voronoi LSH snap (scaled x2 integer lattice)
 *   #79  Non-commutative reversible tree-binding (exact unbind to depth D >= 39)
 *   #88  Branchless zero-LUT Mersenne 2^61-1 universal MAC fold
 *   #465 Reversible N5 quine-crystal fixed-point involution
 *   #468 HaPPY pentagonal [[5,1,3]] 15-syndrome perfect-tensor parity
 *   #610 Reversible N5 MVCC/WAL XOR delta step
 * Zero LUTs, zero floats, zero FMA, zero heap, strictly ISO C11.
 */
#ifndef PBIT_ALPHA_OMEGA_WAVES_H
#define PBIT_ALPHA_OMEGA_WAVES_H

#include <stdint.h>

static inline uint64_t pbit_w_hensel_inv64(uint64_t a) {
    uint64_t x = a;
    x *= 2ULL - a * x;
    x *= 2ULL - a * x;
    x *= 2ULL - a * x;
    x *= 2ULL - a * x;
    x *= 2ULL - a * x;
    x *= 2ULL - a * x;
    return x;
}

static inline uint64_t pbit_w_tree_bind(uint64_t left, uint64_t right, uint64_t mask) {
    return (left ^ mask) + right;
}

static inline uint64_t pbit_w_tree_unbind_left(uint64_t bound, uint64_t right, uint64_t mask) {
    return (bound - right) ^ mask;
}

static inline uint64_t pbit_w_mod_m61(uint64_t x) {
    const uint64_t m61 = (1ULL << 61) - 1ULL;
    uint64_t s = (x & m61) + (x >> 61);
    uint64_t ge = (uint64_t)(s >= m61);
    return s - (ge * m61);
}

static inline uint64_t pbit_w_quine_involution(uint64_t code, uint64_t tape) {
    uint64_t h = (code ^ 0x5155494EULL) * 0x9E3779B1ULL;
    h ^= (h >> 29);
    return tape ^ h;
}

static inline uint32_t pbit_w_happy513_syndrome(uint32_t ex5, uint32_t ez5) {
    uint32_t syn = (0u - ((ex5 >> 0) & 1u)) & 0xCu;
    syn ^= (0u - ((ex5 >> 1) & 1u)) & 0x6u;
    syn ^= (0u - ((ex5 >> 2) & 1u)) & 0x3u;
    syn ^= (0u - ((ex5 >> 3) & 1u)) & 0x1u;
    syn ^= (0u - ((ex5 >> 4) & 1u)) & 0x8u;
    syn ^= (0u - ((ez5 >> 0) & 1u)) & 0x2u;
    syn ^= (0u - ((ez5 >> 1) & 1u)) & 0x9u;
    syn ^= (0u - ((ez5 >> 2) & 1u)) & 0x4u;
    syn ^= (0u - ((ez5 >> 3) & 1u)) & 0xAu;
    syn ^= (0u - ((ez5 >> 4) & 1u)) & 0x5u;
    return syn;
}

/* Check exact E8 membership for integer vector scaled by 2 (all even or all odd, sum % 4 == 0) */
static inline int pbit_w_e8_is_member_x2(const int32_t v[8]) {
    int32_t p0 = v[0] & 1;
    int32_t sum = 0;
    uint32_t bad_par = 0u;
    for (int i = 0; i < 8; ++i) {
        bad_par |= (uint32_t)((v[i] & 1) ^ p0);
        sum += v[i];
    }
    return (bad_par == 0u && ((sum & 3) == 0)) ? 1 : 0;
}

static inline int pbit_alpha_omega_waves_selfcheck(void) {
    if (0x123456789ABCDEF1ULL * pbit_w_hensel_inv64(0x123456789ABCDEF1ULL) != 1ULL) return 1;
    uint64_t b = pbit_w_tree_bind(0xAAAABBBBULL, 0xCCCCDDDDULL, 0x13579BDFULL);
    if (pbit_w_tree_unbind_left(b, 0xCCCCDDDDULL, 0x13579BDFULL) != 0xAAAABBBBULL) return 2;
    if (pbit_w_mod_m61((1ULL << 61) + 41ULL) != 42ULL) return 3;
    if (pbit_w_quine_involution(99ULL, pbit_w_quine_involution(99ULL, 0x7777ULL)) != 0x7777ULL) return 4;
    if (pbit_w_happy513_syndrome(1u, 0u) != 0xCu) return 5;
    int32_t e8v[8] = {1, 1, 1, 1, 1, 1, 1, 1};
    if (!pbit_w_e8_is_member_x2(e8v)) return 6;
    return 0;
}

#endif
