#include <inttypes.h>
#include <stdio.h>
#include <string.h>

/* the bank held to the law. hilbert48.inc is what glean prints for laws/hilbert48.glean (make laws): the law out and its way back.
   4,096 places and carriers go through the law and through the bank's own functions, and the two agree on every one. */
#include "hilbert48.inc"
#include "../src/pbit_core.c"

static uint64_t fnv64(uint64_t h, uint64_t v) {
    for (int i = 0; i < 8; i++) {
        h ^= (v >> (i * 8)) & 0xFFu;
        h *= 1099511628211ULL;
    }
    return h;
}

int main(void) {
    static const uint32_t corners[][3] = {
        {0u, 0u, 0u}, {1u, 0u, 0u}, {0u, 1u, 0u}, {0u, 0u, 1u},
        {1u, 1u, 1u}, {65535u, 0u, 0u}, {0u, 65535u, 0u}, {0u, 0u, 65535u},
        {65535u, 65535u, 65535u}, {32768u, 32768u, 32768u}, {32767u, 32768u, 16384u},
        {0xAAAAu, 0x5555u, 0xF0F0u}, {0x1234u, 0x5678u, 0x9ABCu},
    };
    const size_t n_corners = sizeof(corners) / sizeof(corners[0]);
    uint64_t digest = 1469598103934665603ULL;
    uint64_t rng = 0x51A701239E3779B9ULL;

    pbit_init(1000ULL, 0x51A701239E3779B9ULL);

    for (size_t i = 0; i < 4096; i++) {
        uint32_t qx, qy, qz;
        if (i < n_corners) {
            qx = corners[i][0];
            qy = corners[i][1];
            qz = corners[i][2];
        } else {
            rng = pbit_splitmix64(rng + i);
            qx = (uint32_t)(rng & 0xFFFFu);
            qy = (uint32_t)((rng >> 16) & 0xFFFFu);
            qz = (uint32_t)((rng >> 32) & 0xFFFFu);
        }

        pbit_hilbert w;
        memset(&w, 0, sizeof(w));
        w.x[0] = qx;
        w.x[1] = qy;
        w.x[2] = qz;
        pbit_hilbert orig = w;

        hilbert48(&w);
        const uint64_t ref_key = pbit_hilbert48_encode(qx, qy, qz);
        if (w.key[0] != ref_key || w.x[0] != 0u || w.x[1] != 0u || w.x[2] != 0u) {
            fprintf(stderr, "forward mismatch at %zu: got=%" PRIu64 " ref=%" PRIu64 "\n", i, w.key[0], ref_key);
            return 1;
        }
        digest = fnv64(digest, w.key[0]);

        uint32_t dx = 0u, dy = 0u, dz = 0u;
        pbit_hilbert48_decode(ref_key, &dx, &dy, &dz);
        hilbert48_back(&w);
        if (w.key[0] != 0u || w.x[0] != qx || w.x[1] != qy || w.x[2] != qz ||
            dx != qx || dy != qy || dz != qz || memcmp(&w, &orig, sizeof(w)) != 0) {
            fprintf(stderr, "reverse mismatch at %zu\n", i);
            return 2;
        }

        /* Pass H normal-shell carrier involution parity */
        const uint64_t payload = pbit_splitmix64(ref_key ^ (uint64_t)i);
        const uint32_t trit = (uint32_t)(i & 3u);
        const PbitParticle16 ref_p = pbit_pass_h_encode(777ULL, ref_key, payload, trit);
        w.lane[0] = PBIT_VACUUM_WORD;
        w.lane[1] = PBIT_VACUUM_WORD;
        w.lane[2] = PBIT_VACUUM_WORD;
        w.lane[3] = PBIT_VACUUM_WORD;
        const pbit_hilbert vac = w;
        pass_h_mask(&w,
            (int64_t)(ref_p.lane[0] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[1] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[2] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[3] ^ PBIT_VACUUM_WORD));
        if (w.lane[0] != ref_p.lane[0] || w.lane[1] != ref_p.lane[1] ||
            w.lane[2] != ref_p.lane[2] || w.lane[3] != ref_p.lane[3]) {
            fprintf(stderr, "pass_h forward mismatch at %zu\n", i);
            return 3;
        }
        digest = fnv64(digest, ((uint64_t)w.lane[0] << 32) | w.lane[3]);
        pass_h_mask_back(&w,
            (int64_t)(ref_p.lane[0] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[1] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[2] ^ PBIT_VACUUM_WORD),
            (int64_t)(ref_p.lane[3] ^ PBIT_VACUUM_WORD));
        if (memcmp(&w, &vac, sizeof(w)) != 0) {
            fprintf(stderr, "pass_h reverse mismatch at %zu\n", i);
            return 4;
        }
    }

    printf("%zu bytes, 4096 hilbert48 and pass_h vectors, %016" PRIx64 ", returned\n",
           sizeof(pbit_hilbert), digest);
    return 0;
}
