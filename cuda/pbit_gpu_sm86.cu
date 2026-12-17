/*
 * pbit_gpu_sm86.cu — Clause-6 RTX 3070 (sm_86) Pure-Softspace pbit Accelerator
 *
 * ZERO C++ STL, POD structs only, --fmad=false for bit-exact parity with ISO C11 & wasm32-simd128.
 * Communicates strictly via 64-byte Highwayman HWM1 frames (0 B PCIe logits, 0 B hot disk).
 *
 * Build:
 *   nvcc -arch=sm_86 -O3 --fmad=false -Xcompiler "-Wall -Wextra -Werror" cuda/pbit_gpu_sm86.cu -o bin/pbit_gpu_sm86
 */

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <cuda_runtime.h>

#define PBIT_BITS_PER_PETABIT   1000000000000000ULL
#define PBIT_PHASE_M            1474560000ULL
#define PBIT_VACUUM_WORD        0x3F800000u
#define PBIT_MANT_MASK          0x007FFFFFu
#define PBIT_N3A_VACUUM         0u
#define PBIT_N3A_TRIG_GEN       1u
#define PBIT_PI_D               3.14159265358979323846264338327950288
#define PBIT_TWO_PI_D           6.28318530717958647692528676655900577

typedef struct {
    uint32_t lane[4];
} PbitParticle16;

typedef struct {
    uint32_t magic;       /* 0x314D5748u = "HWM1" */
    uint32_t flags;
    uint64_t bank_id;
    uint64_t start_coord;
    uint64_t count;
    uint64_t daat_seal[4];
} PbitHwm1Frame64;

__device__ __forceinline__ uint64_t d_rotl64(uint64_t x, unsigned r) {
    return (x << r) | (x >> (64u - r));
}

__device__ __forceinline__ uint64_t d_splitmix64(uint64_t x) {
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

__device__ __forceinline__ void d_sincos_d(double x, double *s_out, double *c_out) {
    double k_d = (double)(int64_t)(x / PBIT_TWO_PI_D + (x >= 0.0 ? 0.5 : -0.5));
    double r = x - k_d * PBIT_TWO_PI_D;
    int q = 0;
    if (r > PBIT_PI_D * 0.5) { r = PBIT_PI_D - r; q = 2; }
    else if (r < -PBIT_PI_D * 0.5) { r = -PBIT_PI_D - r; q = 2; }
    int swap = 0;
    if (r > PBIT_PI_D * 0.25) { r = PBIT_PI_D * 0.5 - r; swap = 1; }
    else if (r < -PBIT_PI_D * 0.25) { r = -PBIT_PI_D * 0.5 - r; swap = -1; }

    double r2 = r * r;
    double sv = r * (1.0 + r2 * (-1.66666666666666657415e-1
                    + r2 * (8.33333333333333321769e-3
                    + r2 * (-1.98412698412698412525e-4
                    + r2 * (2.75573192239858925106e-6
                    + r2 * (-2.50521083854417202237e-8
                    + r2 * 1.60590438368216133409e-10))))));
    double cv = 1.0 + r2 * (-0.5
                    + r2 * (4.16666666666666643537e-2
                    + r2 * (-1.38888888888888894194e-3
                    + r2 * (2.48015873015873015657e-5
                    + r2 * (-2.75573192239858882725e-7
                    + r2 * (2.08767569878680998699e-9
                    + r2 * (-1.14707455977297245208e-11)))))));
    double s = sv, c = cv;
    if (swap == 1) { s = cv; c = sv; }
    else if (swap == -1) { s = -cv; c = -sv; }
    if (q == 2) c = -c;
    *s_out = s;
    *c_out = c;
}

__device__ __forceinline__ uint32_t d_parity17(uint64_t seed, uint64_t bank_id, uint64_t coord, uint64_t payload, uint32_t n3a) {
    uint64_t h = d_splitmix64(payload ^ d_rotl64(coord, 17u) ^ d_rotl64(bank_id, 37u) ^ ((uint64_t)n3a << 58) ^ seed);
    return (uint32_t)(h & 0x1FFFFu);
}

__device__ __forceinline__ int d_pass_h_roundtrip(uint64_t seed, uint64_t bank_id, uint64_t coord, uint64_t payload, uint32_t n3a) {
    uint32_t tr = n3a & 3u;
    uint32_t salt = (uint32_t)((coord ^ bank_id) & 7u);
    uint32_t par = d_parity17(seed, bank_id, coord, payload, tr);
    uint32_t tag6 = (uint32_t)((d_splitmix64(par ^ coord) >> 11) & 0x3Fu);
    PbitParticle16 p;
    p.lane[0] = PBIT_VACUUM_WORD | (uint32_t)(payload & PBIT_MANT_MASK);
    p.lane[1] = PBIT_VACUUM_WORD | (uint32_t)((payload >> 23) & PBIT_MANT_MASK);
    p.lane[2] = PBIT_VACUUM_WORD | (uint32_t)((payload >> 46) & 0x3FFFFu) | (tr << 18) | (salt << 20);
    p.lane[3] = PBIT_VACUUM_WORD | par | (tag6 << 17);

    uint32_t exp_diff = ((p.lane[0] ^ PBIT_VACUUM_WORD) |
                         (p.lane[1] ^ PBIT_VACUUM_WORD) |
                         (p.lane[2] ^ PBIT_VACUUM_WORD) |
                         (p.lane[3] ^ PBIT_VACUUM_WORD)) & ~PBIT_MANT_MASK;
    if (exp_diff != 0u) return 0;
    uint64_t rec = (uint64_t)(p.lane[0] & PBIT_MANT_MASK) |
                   ((uint64_t)(p.lane[1] & PBIT_MANT_MASK) << 23) |
                   ((uint64_t)(p.lane[2] & 0x3FFFFu) << 46);
    return (rec == payload && ((p.lane[3] & 0x1FFFFu) == par)) ? 1 : 0;
}

/* Exact parity kernel matching CPU pbit_bench_probes(num_pbits, n_ops) bit-for-bit */
__global__ void pbit_parity_kernel(uint64_t num_pbits, uint64_t seed, uint64_t n_ops, unsigned long long *out_xor) {
    uint64_t tid = (uint64_t)blockIdx.x * (uint64_t)blockDim.x + (uint64_t)threadIdx.x;
    uint64_t stride = (uint64_t)gridDim.x * (uint64_t)blockDim.x;
    uint64_t local_acc = 0ULL;

    for (uint64_t i = tid; i < n_ops; i += stride) {
        uint64_t bank = i % num_pbits;
        uint64_t coord = d_splitmix64(i * 0x9E3779B97F4A7C15ULL) % PBIT_BITS_PER_PETABIT;
        uint64_t hkey = (coord ^ d_rotl64(bank, 13u)) & ((1ULL << 48) - 1ULL);

        uint32_t n3a = ((coord & 3ULL) == 0ULL) ? PBIT_N3A_VACUUM : PBIT_N3A_TRIG_GEN;
        uint64_t trig_payload = 0ULL;
        if (n3a != PBIT_N3A_VACUUM) {
            uint64_t phase_int = (coord + bank * 7919ULL) % PBIT_PHASE_M;
            double theta = PBIT_TWO_PI_D * (double)phase_int / (double)PBIT_PHASE_M;
            double s = 0.0, c = 0.0;
            d_sincos_d(theta, &s, &c);
            uint64_t c_bits = (uint64_t)__double_as_longlong(c);
            uint64_t s_bits = (uint64_t)__double_as_longlong(s);
            trig_payload = (c_bits >> 32) | ((s_bits >> 32) << 32);
        }
        uint64_t parity_ok = (uint64_t)d_pass_h_roundtrip(seed, bank, coord, trig_payload, n3a);
        local_acc ^= trig_payload ^ hkey ^ (parity_ok << 63);
    }

    /* Warp XOR reduction */
    for (int offset = 16; offset > 0; offset >>= 1) {
        local_acc ^= __shfl_xor_sync(0xFFFFFFFFu, local_acc, offset);
    }
    if ((threadIdx.x & 31) == 0) {
        atomicXor(out_xor, (unsigned long long)local_acc);
    }
}

/* Pure-Softspace N3a fast-skip high-throughput petabit sweep kernel */
__global__ void pbit_fast_sweep_kernel(uint64_t num_pbits, uint64_t n_ops, unsigned long long *out_xor) {
    uint64_t tid = (uint64_t)blockIdx.x * (uint64_t)blockDim.x + (uint64_t)threadIdx.x;
    uint64_t stride = (uint64_t)gridDim.x * (uint64_t)blockDim.x;
    uint64_t local_acc = 0ULL;

    for (uint64_t i = tid; i < n_ops; i += stride) {
        uint64_t bank = i % num_pbits;
        uint64_t coord = d_splitmix64(i * 0x9E3779B97F4A7C15ULL) % PBIT_BITS_PER_PETABIT;
        if ((coord & 3ULL) == 0ULL) continue; /* True N3a VACUUM O(1) skip */
        uint64_t phase_int = (coord + bank * 7919ULL) % PBIT_PHASE_M;
        double theta = PBIT_TWO_PI_D * (double)phase_int / (double)PBIT_PHASE_M;
        double s = 0.0, c = 0.0;
        d_sincos_d(theta, &s, &c);
        uint64_t c_bits = (uint64_t)__double_as_longlong(c);
        uint64_t s_bits = (uint64_t)__double_as_longlong(s);
        uint64_t payload = (c_bits >> 32) | ((s_bits >> 32) << 32);
        local_acc ^= payload ^ (1ULL << 61);
    }

    for (int offset = 16; offset > 0; offset >>= 1) {
        local_acc ^= __shfl_xor_sync(0xFFFFFFFFu, local_acc, offset);
    }
    if ((threadIdx.x & 31) == 0) {
        atomicXor(out_xor, (unsigned long long)local_acc);
    }
}

int main(int argc, char **argv) {
    uint64_t num_pbits = 1000ULL;
    uint64_t n_parity = 500000ULL;
    uint64_t n_sweep = 100000000ULL;
    if (argc >= 2) n_sweep = strtoull(argv[1], NULL, 10);

    unsigned long long *d_xor = NULL;
    if (cudaMalloc(&d_xor, sizeof(unsigned long long)) != cudaSuccess) {
        fprintf(stderr, "cudaMalloc failed\n");
        return 1;
    }

    cudaEvent_t ev0, ev1;
    cudaEventCreate(&ev0);
    cudaEventCreate(&ev1);

    /* 1. Exact 500k parity run (must match CPU & WASM sink == 0x81fb71b461c449f0) */
    cudaMemset(d_xor, 0, sizeof(unsigned long long));
    cudaEventRecord(ev0);
    pbit_parity_kernel<<<368, 256>>>(num_pbits, 0x51A701239E3779B9ULL, n_parity, d_xor);
    cudaEventRecord(ev1);
    cudaEventSynchronize(ev1);
    float parity_ms = 0.0f;
    cudaEventElapsedTime(&parity_ms, ev0, ev1);
    unsigned long long h_parity_sink = 0ULL;
    cudaMemcpy(&h_parity_sink, d_xor, sizeof(unsigned long long), cudaMemcpyDeviceToHost);

    /* 2. Massive 100M N3a fast-skip sweep in VRAM */
    cudaMemset(d_xor, 0, sizeof(unsigned long long));
    cudaEventRecord(ev0);
    pbit_fast_sweep_kernel<<<736, 256>>>(num_pbits, n_sweep, d_xor);
    cudaEventRecord(ev1);
    cudaEventSynchronize(ev1);
    float sweep_ms = 0.0f;
    cudaEventElapsedTime(&sweep_ms, ev0, ev1);
    unsigned long long h_sweep_sink = 0ULL;
    cudaMemcpy(&h_sweep_sink, d_xor, sizeof(unsigned long long), cudaMemcpyDeviceToHost);

    double parity_mops = (parity_ms > 0.0f) ? ((double)n_parity / ((double)parity_ms * 1000.0)) : 0.0;
    double sweep_mops = (sweep_ms > 0.0f) ? ((double)n_sweep / ((double)sweep_ms * 1000.0)) : 0.0;

    PbitHwm1Frame64 frame;
    frame.magic = 0x314D5748u;
    frame.flags = 3u;
    frame.bank_id = num_pbits;
    frame.start_coord = 0ULL;
    frame.count = n_sweep;
    frame.daat_seal[0] = (uint64_t)h_parity_sink;
    frame.daat_seal[1] = (uint64_t)h_sweep_sink;
    frame.daat_seal[2] = 0ULL;
    frame.daat_seal[3] = 0ULL;

    printf("{\"backend\":\"cuda-sm86-hwm1\",\"hwm1_magic\":\"0x%08x\",\"logical_pbits\":%llu,\"parity_ops\":%llu,\"parity_ms\":%.4f,"
           "\"parity_mops_per_sec\":%.3f,\"parity_sink\":\"0x%016llx\",\"sweep_ops\":%llu,\"sweep_ms\":%.4f,"
           "\"sweep_mops_per_sec\":%.3f,\"sweep_sink\":\"0x%016llx\",\"hwm1_frame_bytes\":%zu,"
           "\"pcie_logits_bytes\":0,\"hot_disk_write_bytes\":0}\n",
           frame.magic, (unsigned long long)frame.bank_id, (unsigned long long)n_parity, (double)parity_ms,
           parity_mops, (unsigned long long)frame.daat_seal[0], (unsigned long long)frame.count, (double)sweep_ms,
           sweep_mops, (unsigned long long)frame.daat_seal[1], sizeof(frame));

    cudaEventDestroy(ev0);
    cudaEventDestroy(ev1);
    cudaFree(d_xor);
    return (h_parity_sink == 0x81fb71b461c449f0ULL) ? 0 : 2;
}
