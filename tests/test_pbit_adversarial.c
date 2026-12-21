/*
 * test_pbit_adversarial.c — Campaign 1B Adversarial & Bugfix Certification Suite
 * Verifies every Campaign 1A/1B fix under ASan + UBSan with zero tolerance for silent failures.
 */

#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "../src/pbit_core.c"

static int g_fails = 0;

#define CHECK(cond, msg) do { \
    if (!(cond)) { \
        fprintf(stderr, "FAIL: %s (line %d)\n", (msg), __LINE__); \
        g_fails++; \
    } \
} while (0)

int main(void) {
    /* 1. Standard selftest parity */
    PbitSelftestReport *rep = pbit_selftest_core(1000ULL);
    CHECK(rep->passed == 1u, "pbit_selftest_core(1000) PASS");
    CHECK(rep->selftest_hash == 0xad7e6e0eu, "legacy selftest_hash == 0xad7e6e0e");
    CHECK(rep->tamper_detected == 128u && rep->tamper_tested == 128u, "128/128 tamper refused");

    /* 2. Standalone Pass H 26-bit integrity (128/128 single-bit flips refused WITHOUT vault) */
    pbit_init(1000ULL, 0x51A701239E3779B9ULL);
    PbitParticle16 orig = pbit_pass_h_encode(777ULL, 999999999999999ULL, 0x51a70123cafebabeULL, PBIT_N3A_DIRECT);
    int standalone_caught = 0;
    for (int bit = 0; bit < 128; bit++) {
        PbitParticle16 mut = orig;
        mut.lane[bit >> 5] ^= (1u << (bit & 31));
        uint64_t out_p = 0ULL; uint32_t out_t = 0u;
        if (!pbit_pass_h_decode(777ULL, 999999999999999ULL, mut, &out_p, &out_t)) {
            standalone_caught++;
        }
    }
    CHECK(standalone_caught == 128, "standalone Pass H decode refuses 128/128 single-bit flips");

    /* 3. Boundary coordinates & Zeckendorf non-adjacency */
    uint64_t edges[5] = { 0ULL, 1ULL, 2ULL, PBIT_BITS_PER_PETABIT - 1ULL, 0xFFFFFFFFFFFFFFFFULL };
    for (int i = 0; i < 5; i++) {
        uint64_t zlo = 0ULL, zhi = 0ULL;
        pbit_zeckendorf_encode(edges[i], &zlo, &zhi);
        CHECK(pbit_zeckendorf_decode(zlo, zhi) == edges[i], "edge Zeckendorf exact roundtrip");
        CHECK((zlo & (zlo << 1)) == 0ULL && (zhi & (zhi << 1)) == 0ULL, "edge Zeckendorf non-adjacent");
        CHECK(!(((zlo >> 63) & 1ULL) && (zhi & 1ULL)), "edge Zeckendorf bit 63-64 non-adjacent");
    }

    /* 4. Undo-ring overflow (>1024 writes) MUST NOT corrupt g_imp9_seal */
    pbit_init(1000ULL, 0x51A701239E3779B9ULL);
    for (uint32_t i = 0u; i < 1200u; i++) {
        uint64_t c = pbit_splitmix64(0x5500ULL + i) % PBIT_BITS_PER_PETABIT;
        CHECK(pbit_write(i % 1000u, c, 0xCAFE0000ULL + i, PBIT_N3A_DIRECT) == 0, "write within vault cap");
    }
    CHECK(pbit_undo_depth() == PBIT_HISTORY_CAP, "undo depth capped at 1024");
    CHECK(pbit_undo_overflow_count() == 176u, "undo overflow count == 176");
    CHECK(pbit_verify_vault() == 1, "IMP-9 seal valid after 1200 writes (overflow)");

    /* 5. Vault-full saturation test (fill all 4096 slots, 4097th returns -2) */
    pbit_init(1000ULL, 0x51A701239E3779B9ULL);
    for (uint32_t i = 0u; i < PBIT_VAULT_SLOTS; i++) {
        int32_t rc = pbit_write(0ULL, (uint64_t)i * 7ULL + 1ULL, 0x100000ULL + i, PBIT_N3A_DIRECT);
        CHECK(rc == 0, "vault fill slot succeeds");
    }
    CHECK(pbit_vault_count() == PBIT_VAULT_SLOTS, "vault count == 4096");
    CHECK(pbit_write(0ULL, 99999999ULL, 0xDEADULL, PBIT_N3A_DIRECT) == -2, "4097th distinct write returns -2");
    CHECK(pbit_verify_vault() == 1, "IMP-9 seal intact at 100% vault saturation");

    /* 6. Equivalence: pbit_probe_fast() == pbit_probe() across 10,000 coords + mutated slots */
    pbit_init(1000ULL, 0x51A701239E3779B9ULL);
    for (uint32_t i = 0u; i < 64u; i++) {
        pbit_write(i % 1000u, (uint64_t)i * 13ULL, 0xBEEF0000ULL + i, PBIT_N3A_TRIG_N2_DELTA);
    }
    for (uint32_t i = 0u; i < 10000u; i++) {
        uint64_t b = i % 1000u;
        uint64_t c = (i < 64u) ? ((uint64_t)i * 13ULL) : (pbit_splitmix64(0x7700ULL + i) % PBIT_BITS_PER_PETABIT);
        PbitProbeResult *full = pbit_probe(b, c);
        uint32_t ftr = 0u;
        uint64_t fp = pbit_probe_fast(b, c, &ftr);
        CHECK(fp == full->payload64 && ftr == full->n3a_trit, "pbit_probe_fast == pbit_probe exact match");
    }

    /* 7. Batch + Highwayman HWM1 seal check */
    uint64_t batch_out[64];
    uint8_t trits_out[64];
    uint64_t bsink = pbit_probe_batch(7ULL, 1000ULL, 64u, batch_out, trits_out);
    PbitHwm1Frame64 frame;
    pbit_hwm1_seal_frame(7ULL, 1000ULL, 64ULL, bsink, &frame);
    CHECK(frame.magic == 0x314D5748u && (frame.flags & 1u) == 1u, "HWM1 frame magic & vault seal valid");

    printf("{\"suite\":\"pbit_adversarial_c1b\",\"fails\":%d,\"standalone_tamper\":\"%d/128\","
           "\"hwm1_daat0\":\"0x%016llx\",\"status\":\"%s\"}\n",
           g_fails, standalone_caught, (unsigned long long)frame.daat_seal[0],
           g_fails == 0 ? "PASS" : "FAIL");
    return g_fails == 0 ? 0 : 1;
}
