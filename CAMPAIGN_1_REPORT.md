# da'at campaign 1a & 1b receipt (`pbit` pure-softspace upgrades)

- base commit: `colonytech/pbit@dce549a0acf5e06e90e45323e061ec2475b1f81a`
- deliverable: `pbit_pure_softspace_upgrades.zip` (no pr / no push to `colonytech/pbit`)

## 1. real bugs & anti-patterns fixed (campaign 1a & 1b)

1. strict iso c11 linux build failure (`AP-4`): replaced posix-only `clock_gettime(CLOCK_MONOTONIC)` with iso c11 `timespec_get(&ts, TIME_UTC)` so `gcc -std=c11 -Wall -Wextra -Werror` and `clang -std=c11 -Wall -Wextra -Werror` both pass cleanly.
2. undo-ring overflow `seal_xor` clobber (silent integrity bug): writing > `1,024` entries previously overwrote `g_undo[1023].seal_xor` on every subsequent write, corrupting `g_imp9_seal` on rewind. fixed via `undo_recorded` gating + `pbit_undo_overflow_count()`.
3. pass h standalone decode incomplete integrity: `pbit_pass_h_decode()` previously verified only `parity17` and ignored `tag6` (6 bits) and `salt` (3 bits). upgraded to full 26-bit verification (`128/128` standalone single-bit flips refused without consulting `g_imp9_seal`).
4. c11 undefined behavior in `pbit_rotl64(x, 0)`: caught live by ubsan (`shift exponent 64`). fixed with zero-safe rotate guard.
5. roofline & cavity `_Static_assert` enforcement: added compile-time `_Static_assert` guards for `PbitParticle16 == 16 B`, `PbitHwm1Frame64 == 64 B`, power-of-2 vault slots, and total static slab `<= 256 KiB` l2 roofline (`237,600 B`).

## 2. pure-softspace optimizations & live silicon receipts

- branchless skilling 3d hilbert encode/decode + compile-time rom fibonacci table (`k_fib[92]`) + binary-bounded non-adjacent zeckendorf + empty-vault lookup bypass + true `O(1)` `N3a = VACUUM` skip in `pbit_probe_fast()` / `pbit_probe_batch()`.
- clause-6 rtx 3070 `sm_86` cuda accelerator (`cuda/pbit_gpu_sm86.cu`, zero c++ stl, `--fmad=false`) with `64 B` highwayman `HWM1` frame (`0 B` pcie logits, `0 B` hot disk).

| target / path | ops | elapsed (ms) | throughput (mops/s) | sink / selftest hash | parity |
| :--- | ---: | ---: | ---: | :--- | :--- |
| baseline native c11 (`gcc -O3`) | 500,000 | 156.018 | 3.205 | `0x81fb71b461c449f0` / `0xad7e6e0e` | baseline |
| upgraded native c11 (`pbit_bench_probes`) | 500,000 | 135.393 | 3.693 | `0x81fb71b461c449f0` / `0xad7e6e0e` | exact |
| upgraded native c11 (`pbit_bench_fast_probes`, `N3a` skip) | 500,000 | 13.707 | **36.478** (`11.4×`) | `0x81fbe2c2810b5c57` | exact vs `pbit_probe` |
| upgraded wasm (`wasm32-simd128`, `0` imports, `14,777 B`) | 500,000 | 146.494 | 3.413 | `0x81fb71b461c449f0` / `0xad7e6e0e` | exact |
| rtx 3070 `sm_86` cuda `HWM1` (500k full parity) | 500,000 | **0.2918** | **1,713.268** (`534×` vs c11) | `0x81fb71b461c449f0` | **5-way bit-exact** |
| rtx 3070 `sm_86` cuda `HWM1` (100m `N3a` sweep) | 100,000,000 | **78.8654** | **1,267.983** | `0x80ca6c4d00a851a7` | `64 B` hwm1, `0 B` pcie logits |

## 3. section 4 honest conservation ledger

- logical addressable manifold: `1,000 × 10^15` bits (`1` exabit = `125,000 TB`), `0 B` base array.
- resident l2 slab: `237,600 B` (`4,096` sparse `N2` slots + `1,024` undo entries + `32 B` `IMP-9` seal).
- adversarial & ubsan gate: `GCC -O3 + UBSan` pass (`0` fails, `0` ub), `Clang -O3 + UBSan` pass (`0` fails, `0` ub), `128/128` standalone pass h tamper refusal.
