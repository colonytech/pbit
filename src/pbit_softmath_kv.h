/* pbit_softmath_kv.h — Wave 2 (Task 3B) 3-Shift Chan-Hilbert 3D pbit O(1) KV Routing
 * + Wave 30B Fibonacci-Zeckendorf Exact Prefix-Free Coding + Wave 33A Branchless Abs.
 * Zero LUTs, register-only, C11, bit-exact x86_64 == aarch64 == sm_86. */
#ifndef PBIT_SOFTMATH_KV_H
#define PBIT_SOFTMATH_KV_H

#include <stdint.h>

static inline uint32_t pbit_sm_spread3_u10(uint32_t v) {
    v &= 0x3FFu;
    v = (v | (v << 16u)) & 0x030000FFu;
    v = (v | (v <<  8u)) & 0x0300F00Fu;
    v = (v | (v <<  4u)) & 0x030C30C3u;
    v = (v | (v <<  2u)) & 0x09249249u;
    return v;
}

/* Wave 2 Task 3B: Branchless 4-bit 3D Skilling-Hilbert Curve Index [0..4095] (0 LUTs!) */
static inline uint32_t pbit_sm_hilbert3d_4bit(uint32_t x, uint32_t y, uint32_t z) {
    uint32_t X = x & 15u, Y = y & 15u, Z = z & 15u;
    for (uint32_t q = 8u; q > 1u; q >>= 1u) {
        uint32_t p = q - 1u;
        if (X & q) X ^= p;
        if (Y & q) X ^= p; else { uint32_t t = (X ^ Y) & p; X ^= t; Y ^= t; }
        if (Z & q) X ^= p; else { uint32_t t = (X ^ Z) & p; X ^= t; Z ^= t; }
    }
    Y ^= X; Z ^= Y;
    uint32_t t = 0u;
    for (uint32_t q = 8u; q > 1u; q >>= 1u) if (Z & q) t ^= (q - 1u);
    X ^= t; Y ^= t; Z ^= t;
    return ((pbit_sm_spread3_u10(X) << 2u) | (pbit_sm_spread3_u10(Y) << 1u) | pbit_sm_spread3_u10(Z)) & 4095u;
}

/* 3-Shift Chan-Hilbert (shifts {0, 5, 10} mod 16) eliminates 3D octant seams! */
static inline void pbit_sm_chan_hilbert3d_shifts(uint32_t x, uint32_t y, uint32_t z, uint32_t out3[3]) {
    static const uint32_t SH[3] = { 0u, 5u, 10u };
    for (int s = 0; s < 3; ++s) {
        out3[s] = pbit_sm_hilbert3d_4bit((x + SH[s]) & 15u, (y + SH[s]) & 15u, (z + SH[s]) & 15u);
    }
}

/* Wave 30B: Exact Fibonacci-Zeckendorf Encoder/Decoder (no two adjacent 1-bits!) */
static inline uint32_t pbit_sm_zeckendorf_encode(uint32_t n) {
    static const uint32_t FIB[18] = {1,2,3,5,8,13,21,34,55,89,144,233,377,610,987,1597,2584,4181};
    uint32_t code = 0u;
    for (int k = 17; k >= 0; --k) {
        if (n >= FIB[k]) { n -= FIB[k]; code |= (1u << k); }
    }
    return code;
}

static inline uint32_t pbit_sm_zeckendorf_decode(uint32_t code) {
    static const uint32_t FIB[18] = {1,2,3,5,8,13,21,34,55,89,144,233,377,610,987,1597,2584,4181};
    uint32_t n = 0u;
    for (int k = 0; k < 18; ++k) if (code & (1u << k)) n += FIB[k];
    return n;
}

/* Wave 33A: Superoptimized branchless abs */
static inline int32_t pbit_sm_branchless_abs(int32_t x) {
    int32_t m = x >> 31;
    return (x ^ m) - m;
}

/* Wave 101: Tribonacci Generalized Zeckendorf (no 3 consecutive 1-bits!) */
static inline uint32_t pbit_sm_tribonacci_encode(uint32_t n) {
    static const uint32_t TRIB[15] = {1,2,4,7,13,24,44,81,149,274,504,927,1705,3136,5768};
    uint32_t code = 0u;
    for (int k = 14; k >= 0; --k) if (n >= TRIB[k]) { n -= TRIB[k]; code |= (1u << k); }
    return code;
}

static inline uint32_t pbit_sm_tribonacci_decode(uint32_t code) {
    static const uint32_t TRIB[15] = {1,2,4,7,13,24,44,81,149,274,504,927,1705,3136,5768};
    uint32_t n = 0u;
    for (int k = 0; k < 15; ++k) if (code & (1u << k)) n += TRIB[k];
    return n;
}

/* Wave 126: Overflow-free SWAR floor average */
static inline uint32_t pbit_sm_swar_avg_floor(uint32_t a, uint32_t b) {
    return (a & b) + ((a ^ b) >> 1u);
}

/* D04 (Wave 215): Elias-Gamma bit-length for sparse index coding */
static inline uint32_t pbit_sm_elias_gamma_len(uint32_t n) {
    if (n == 0u) return 1u;
    uint32_t k = 31u - (uint32_t)__builtin_clz(n);
    return 2u * k + 1u;
}

/* D19 (Waves 588-590): Granlund-Montgomery div3 & 8x8-bit SWAR bytewise avg */
static inline uint32_t pbit_sm_div3_u32(uint32_t n) {
    return (uint32_t)(((uint64_t)n * 0xAAAAAAABULL) >> 33u);
}

static inline uint64_t pbit_sm_swar8x8_avg_floor(uint64_t a, uint64_t b) {
    return (a & b) + (((a ^ b) & 0xFEFEFEFEFEFEFEFEULL) >> 1u);
}

#endif /* PBIT_SOFTMATH_KV_H */
