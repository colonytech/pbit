# repository invariants

Start with the [stream](src/pbit_window.h) and [its proof](proofs/lean/pbit_window.lean). Check the absolute coordinates, order and restoration with `make stream`. Report logical addresses, resident words, undo depth and total words visited separately. A window can serve successive transfers for the entire program. See [qbit](https://git.colony.technology/qbit) for the nested execution path.

- `pbit` is a standalone, zero-dependency universal-primitives repository implementing arbitrary-petabit (`N x 10^15`-bit) sparse `softerspace` manifolds under `draft-lmtlssss-softspace-04` and `aquarius` Paper 2.2.0 (`doi:10.5281/zenodo.24958314`).
- Keep `src/pbit_core.c` strictly ISO C11 (`-Wall -Wextra -Werror -ffp-contract=off`), dual-compiling bit-identically (`-O0 == -O3 == wasm32-simd128`) with strictly `0` external WASM imports.
- Keep Section 4 ledger separation explicit everywhere: report logical addressable petabits alongside literal resident slab bytes (`237,600 B`) and honor Obstruction Theorem 1 (Shannon source-coding conservation for uncorrelated payloads).
- Keep all ecosystem names lowercase (`colony`, `colony.technology`, `softspace`, `softerspace`, `aquarius`, `pbit`).
