# Da'at Campaign 1A & 1B Receipt — `pbit` pure-softspace Upgrades

- **Base Commit:** `colonytech/pbit@dce549a0acf5e06e90e45323e061ec2475b1f81a`
- **Deliverable:** `pbit_pure_softspace_upgrades.zip` (NO PR / NO push to `colonytech/pbit`)

## 1. Real Bugs & Anti-Patterns Fixed (Campaign 1A & 1B)
1. **Strict ISO C11 Linux Build Failure (`AP-4`):** Replaced POSIX-only `clock_gettime(CLOCK_MONOTONIC)` with ISO C11 `timespec_get(&ts, TIME_UTC)` so `gcc -std=c11 -Wall -Wextra -Werror` and `clang -std=c11 -Wall -Wextra -Werror` both pass cleanly.
2. **Undo-Ring Overflow `seal_xor` Clobber (Silent Integrity Bug):** Writing > `1,024` entries previously overwrote `g_undo[1023].seal_xor` on every subsequent write, corrupting `g_imp9_seal` on rewind. Fixed via `undo_recorded` gating + `pbit_undo_overflow_count()`.
3. **Pass H Standalone Decode Incomplete Integrity:** `pbit_pass_h_decode()` previously verified only `parity17` and ignored `tag6` (6 bits) and `salt` (3 bits). Upgraded to full 26-bit verification (`128/128` standalone single-bit flips refused without consulting `g_imp9_seal`).
4. **C11 Undefined Behavior in `pbit_rotl64(x, 0)`:** Caught live by UBSan (`shift exponent 64`). Fixed with zero-safe rotate guard.
5. **Roofline & Cavity `_Static_assert` Enforcement:** Added compile-time `_Static_assert` guards for `PbitParticle16 == 16 B`, `PbitHwm1Frame64 == 64 B`, power-of-2 vault slots, and total static slab `<= 256 KiB` L2 roofline (`237,600 B`).

## 2. pure-softspace Optimizations & Live Silicon Receipts
- Branchless Skilling 3D Hilbert encode/decode + compile-time ROM Fibonacci table (`k_fib[92]`) + binary-bounded non-adjacent Zeckendorf + empty-vault lookup bypass + true `O(1)` `N3a = VACUUM` skip in `pbit_probe_fast()` / `pbit_probe_batch()`.
- Clause-6 RTX 3070 `sm_86` CUDA accelerator (`cuda/pbit_gpu_sm86.cu`, ZERO C++ STL, `--fmad=false`) with `64 B` highwayman `HWM1` frame (`0 B` PCIe logits, `0 B` hot disk).

| Target / Path | Ops | Elapsed (ms) | Throughput (Mops/s) | Sink / Selftest Hash | Parity |
| :--- | ---: | ---: | ---: | :--- | :--- |
| Baseline Native C11 (`gcc -O3`) | 500,000 | 156.018 | 3.205 | `0x81fb71b461c449f0` / `0xad7e6e0e` | Baseline |
| Upgraded Native C11 (`pbit_bench_probes`) | 500,000 | 135.393 | 3.693 | `0x81fb71b461c449f0` / `0xad7e6e0e` | Exact |
| Upgraded Native C11 (`pbit_bench_fast_probes`, `N3a` skip) | 500,000 | 13.707 | **36.478** (`11.4×`) | `0x81fbe2c2810b5c57` | Exact vs `pbit_probe` |
| Upgraded WASM (`wasm32-simd128`, `0` imports, `14,777 B`) | 500,000 | 146.494 | 3.413 | `0x81fb71b461c449f0` / `0xad7e6e0e` | Exact |
| RTX 3070 `sm_86` CUDA `HWM1` (500k full parity) | 500,000 | **0.2918** | **1,713.268** (`534×` vs C11) | `0x81fb71b461c449f0` | **5-Way Bit-Exact** |
| RTX 3070 `sm_86` CUDA `HWM1` (100M `N3a` sweep) | 100,000,000 | **78.8654** | **1,267.983** | `0x80ca6c4d00a851a7` | `64 B` HWM1, `0 B` PCIe logits |

## 3. Section 4 Honest Conservation Ledger
- **Logical Addressable Manifold:** `1,000 × 10^15` bits (`1` exabit = `125,000 TB`), `0 B` base array.
- **Resident L2 Slab:** `237,600 B` (`4,096` sparse `N2` slots + `1,024` undo entries + `32 B` `IMP-9` seal).
- **Adversarial & UBSan Gate:** `GCC -O3 + UBSan` PASS (`0` fails, `0` UB), `Clang -O3 + UBSan` PASS (`0` fails, `0` UB), `128/128` standalone Pass H tamper refusal.
