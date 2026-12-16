<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/mark-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/mark.svg">
  <img alt="pbit" src="assets/mark.svg" width="112">
</picture>

# pbit

**Arbitrary-petabit `softerspace` manifold in `237 KB` of resident RAM (`0 B` base array, freestanding C11 + `11 KB` zero-import `wasm32-simd128`).**

Simulate `1` petabit (`10^15` bits = `125 TB`), `1,000` petabits (`1` exabit = `125,000 TB`), or as many petabit banks as you want inside one constant L2-resident memory slab. Every coordinate resolves in $O(1)$ through a bijective 48-bit Skilling 3D Hilbert locality cube, 64-bit Fibonacci Zeckendorf encoding, zero-byte inline `N3a` regime trits, register-level trigonometric phase expansion on $\mathbb{Z}_M$, 16-byte Pass H normal-shell carriers with 17-bit algebraic parity, and reversible `N2` sparse XOR overlays sealed under an `IMP-9` incremental vault seal.

## Quickstart

### Run Immediately With `npx` (Zero Compilation, Zero Dependencies)

```sh
npx github:colonytech/pbit verify --pbits 1000
npx github:colonytech/pbit probe 999999999999999 --pbits 1000 --bank 777
npx github:colonytech/pbit write 999999999999999 0x51a70123cafebabe --pbits 1000 --bank 777
npx github:colonytech/pbit bench --pbits 1000 --ops 500000
```

### Install Locally With `curl | sh` (macOS + Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/colonytech/pbit/main/install.sh | sh
pbit bench --pbits 1000000 --ops 500000
```

### Build From Source

```sh
git clone https://github.com/colonytech/pbit.git
cd pbit
make test
make bench
```

## Architecture and Honest Conservation Ledger

`pbit` keeps all four physical ledgers explicitly separated in accordance with `draft-lmtlssss-softspace-04` and Obstruction Theorem 1:

- **Logical Addressable Manifold (`N x 10^15` bits, `0 B` base array):** Every `(bank_id, coord)` maps bijectively onto a `16 x 16 x 16` Skilling 3D Hilbert cube and a unique non-adjacent Fibonacci Zeckendorf integer coordinate with zero base memory allocated.
- **Zero-Byte Inline `N3a` Trits (`0..3`):** Each 16-byte Pass H normal-shell `[1.0, 2.0)` particle carries an orthogonal 2-bit regime trit selecting `0` (`VACUUM` skip), `1` (`TRIG_GEN` register-level Givens/Cayley phase expansion on $M = 1{,}474{,}560{,}000$), `2` (`TRIG + N2_DELTA` sparse overlay), or `3` (`DIRECT_RESIDENT` vault payload).
- **Reversible `N2` Sparse Vault and `IMP-9` Incremental Seal (`237,600 B` static RAM):** Writes land in a fixed L2-resident sparse XOR table protected by 17-bit algebraic parity (`128/128` single-bit alterations rejected fail-closed), `{1,1,1,1}` single-XOR vacuum involution (`restore_abs_err = 0.0`), and exact involutory rewind (`pbit rewind`).
- **Shannon Source-Coding Conservation:** Trigonometric phase generators expand smooth, structured coordinates in registers from `0 B` of base array; uncorrelated random payloads consume literal bytes inside the resident sparse vault.

## Verified Parity (`-O0 == -O3 == WASM`)

- **Freestanding WASM (`wasm/pbit.wasm`):** `11,191 B`, `0` external imports, bit-exact `selftest_hash = 0xad7e6e0e` matching both `-O0` and `-O3` native C11 (`0` Hilbert errors, `0` Zeckendorf errors, `0` parity errors, `0` vacuum involution errors, `0` rewind errors, `128/128` single-bit alterations refused).
- **1-Exabit (`1,000` Petabits) Measured Throughput (Apple M1, `500,000` full probes):** `5.295 Mops/s` native C11 (`94.4 ms`) and `2.97 Mops/s` freestanding WASM (`168.1 ms`), identical sink `0x81fb71b461c449f0`, `237,600 B` resident slab, `0 B` base array.

## Lineage

Part of the `colony.technology` and `aquarius` `softspace` stack (`draft-lmtlssss-softspace-04`, `aquarius` Paper 2.2.0 `doi:10.5281/zenodo.24958314`, and `jolt: From Warehouse to Generator`).

## License

Apache-2.0 (`LICENSE`). Copyright (c) 2026 colony.technology.
