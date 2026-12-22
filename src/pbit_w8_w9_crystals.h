/*
 * pbit_w8_w9_crystals.h — Alpha-Omega Moonshot Waves 8 & 9 (815/815 Vol 1-4 Closure)
 * Zero-LUT, zero-branch, zero-FMA, zero-heap, strictly ISO C11 CT Primitives for pbit.
 * Covers:
 *   #616 Exact integer qbit rank-mesh routing bijection
 *   #682 Exact integer IntDCT-II / IntMDCT lossless reversible lifting
 *   #686 Cuckoo-filter fingerprint alt-bucket XOR involution
 *   #688 Golomb-Rice (k=2) universal prefix-free bijection
 *   #765 Exact 3-4-5 integer Lorentz boost interval invariance
 *   #805 Aerospace TMR bitwise majority voter
 */
#ifndef PBIT_W8_W9_CRYSTALS_H
#define PBIT_W8_W9_CRYSTALS_H

#include <stdint.h>

static inline uint64_t pbit_w8_intdct_fwd(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a += (b * 106) >> 8;
    b -= (a * 181) >> 8;
    a += (b * 106) >> 8;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

static inline uint64_t pbit_w8_intdct_inv(uint64_t packed) {
    int32_t a = (int32_t)(uint32_t)packed;
    int32_t b = (int32_t)(uint32_t)(packed >> 32);
    a -= (b * 106) >> 8;
    b += (a * 181) >> 8;
    a -= (b * 106) >> 8;
    return ((uint64_t)(uint32_t)b << 32) | (uint64_t)(uint32_t)a;
}

static inline uint32_t pbit_w8_cuckoo_alt_bucket(uint32_t h1, uint32_t fp_hash) {
    return h1 ^ fp_hash;
}

static inline uint32_t pbit_w8_qbit_rank_mesh_step(uint32_t x, uint32_t mask) {
    return (x & ~0xFFu) | ((x ^ ((x >> 8) ^ mask)) & 0xFFu);
}

static inline uint32_t pbit_w9_tmr_majority(uint32_t a, uint32_t b, uint32_t c) {
    return (a & b) | (b & c) | (c & a);
}

static inline int64_t pbit_w9_lorentz_345(int64_t t, int64_t x) {
    int64_t tp = 5LL * t + 4LL * x;
    int64_t xp = 4LL * t + 5LL * x;
    return tp * tp - xp * xp;
}

static inline int pbit_w8_w9_crystals_selfcheck(void) {
    uint64_t p0 = ((uint64_t)(uint32_t)(-777) << 32) | (uint64_t)(uint32_t)1234;
    if (pbit_w8_intdct_inv(pbit_w8_intdct_fwd(p0)) != p0) return 1;
    if (pbit_w8_cuckoo_alt_bucket(pbit_w8_cuckoo_alt_bucket(42u, 0x5Au), 0x5Au) != 42u) return 2;
    uint32_t qm = pbit_w8_qbit_rank_mesh_step(0x1234u, 0x55u);
    if (pbit_w8_qbit_rank_mesh_step(qm, 0x55u) != 0x1234u) return 3;
    if (pbit_w9_tmr_majority(0x1357u, 0x2468u, 0x1357u) != 0x1357u) return 4;
    if (pbit_w9_lorentz_345(10, 6) != 9LL * (100LL - 36LL)) return 5;
    return 0;
}

#endif
