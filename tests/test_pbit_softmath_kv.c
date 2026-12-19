/* test_pbit_softmath_kv.c — Live verification of pbit_softmath_kv.h (Waves 2, 30, 33) */
#include <stdio.h>
#include <stdlib.h>
#include "../src/pbit_softmath_kv.h"

int main(void) {
    /* 1. Verify 3-Shift Chan-Hilbert 3D bijection (4096/4096 unique per shift) */
    uint8_t seen[3][4096] = {{0}};
    for (uint32_t x = 0; x < 16; ++x) {
        for (uint32_t y = 0; y < 16; ++y) {
            for (uint32_t z = 0; z < 16; ++z) {
                uint32_t h[3];
                pbit_sm_chan_hilbert3d_shifts(x, y, z, h);
                for (int s = 0; s < 3; ++s) seen[s][h[s]]++;
            }
        }
    }
    int hilbert_err = 0;
    for (int s = 0; s < 3; ++s)
        for (int b = 0; b < 4096; ++b)
            if (seen[s][b] != 1) hilbert_err++;

    /* 2. Verify Fibonacci-Zeckendorf exact round-trip & no adjacent 1-bits */
    int zeck_err = 0;
    for (uint32_t n = 1; n < 4096; ++n) {
        uint32_t c = pbit_sm_zeckendorf_encode(n);
        if ((c & (c >> 1u)) != 0u || pbit_sm_zeckendorf_decode(c) != n) zeck_err++;
    }

    /* 3. Verify branchless abs over [-32768..32767] */
    int abs_err = 0;
    for (int32_t x = -32768; x < 32768; ++x)
        if (pbit_sm_branchless_abs(x) != abs(x)) abs_err++;

    int ok = (hilbert_err == 0 && zeck_err == 0 && abs_err == 0);
    printf("{\"suite\":\"pbit_softmath_kv\",\"hilbert_3shift_err\":%d,\"zeckendorf_err\":%d,"
           "\"branchless_abs_err\":%d,\"pass\":%s}\n",
           hilbert_err, zeck_err, abs_err, ok ? "true" : "false");
    return ok ? 0 : 1;
}
