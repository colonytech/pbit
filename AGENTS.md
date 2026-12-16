# repository invariants

- `pbit` is a standalone, zero-dependency universal-primitives repository implementing arbitrary-petabit (`N x 10^15`-bit) sparse `softerspace` manifolds under `draft-lmtlssss-softspace-04` and `aquarius` Paper 2.2.0 (`doi:10.5281/zenodo.24958314`).
- Keep `src/pbit_core.c` strictly ISO C11 (`-Wall -Wextra -Werror -ffp-contract=off`), dual-compiling bit-identically (`-O0 == -O3 == wasm32-simd128`) with strictly `0` external WASM imports.
- Keep Section 4 ledger separation explicit everywhere: report logical addressable petabits alongside literal resident slab bytes (`237,600 B`) and honor Obstruction Theorem 1 (Shannon source-coding conservation for uncorrelated payloads).
- Keep all ecosystem names lowercase (`colony`, `colony.technology`, `softspace`, `softerspace`, `aquarius`, `pbit`).
