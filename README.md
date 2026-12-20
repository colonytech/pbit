<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/mark-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/mark.svg">
  <img alt="pbit" src="assets/mark.svg" width="112">
</picture>

# pbit

**arbitrary-petabit `softerspace` manifold in `237,600` bytes of resident ram (`0` bytes base array, lean 4.35.0 verified, freestanding iso c11 + `23,378`-byte zero-import `wasm32-simd128`).**

address `1` petabit (`10^15` bits = `125` tb), `1,000` petabits (`1` exabit = `125,000` tb), or any count of petabit banks inside one constant l2-resident memory slab. every coordinate resolves in $O(1)$ through a bijective 48-bit skilling 3d hilbert locality cube, 64-bit fibonacci zeckendorf encoding, zero-byte inline `n3a` regime trits, register-level trigonometric phase expansion on $\mathbb{Z}_M$, 16-byte pass h normal-shell carriers with 17-bit algebraic parity, reversible `n2` sparse xor overlays under an `imp-9` incremental vault seal, and canonical `gg.domain-merkle-root.v1` bank commitments (`pbit_bank_merkle_root`).

## quickstart

### build and run from source

```sh
git clone https://git.colony.technology/pbit.git
cd pbit
make test
make bench
```

### install locally with `curl | sh` (macos + linux)

```sh
curl -fsSL https://git.colony.technology/pbit/raw/branch/main/install.sh | sh
pbit verify --pbits 1000
pbit probe 999999999999999 --pbits 1000 --bank 777
pbit write 999999999999999 0x51a70123cafebabe --pbits 1000 --bank 777
pbit merkle --pbits 1000 --bank 777
pbit bench --pbits 1000 --ops 500000
```

## architecture and conservation ledger

`pbit` keeps all four physical ledgers explicitly separated in accordance with `draft-lmtlssss-softspace-04` and obstruction theorem 1:

- **logical addressable manifold (`n x 10^15` bits, `0` bytes base array):** every `(bank_id, coord)` maps bijectively onto a `16 x 16 x 16` skilling 3d hilbert cube and a unique non-adjacent fibonacci zeckendorf integer coordinate with zero base memory allocated.
- **zero-byte inline `n3a` trits (`0..3`):** each 16-byte pass h normal-shell `[1.0, 2.0)` particle carries an orthogonal 2-bit regime trit selecting `0` (`vacuum` skip), `1` (`trig_gen` register-level givens/cayley phase expansion on $M = 1{,}474{,}560{,}000$), `2` (`trig + n2_delta` sparse overlay), or `3` (`direct_resident` vault payload).
- **reversible `n2` sparse vault, `imp-9` seal, and canonical `domain_merkle` bank root (`237,600` bytes static ram):** writes land in a fixed 4096-slot l2-resident sparse xor table protected by 17-bit algebraic parity (`129/129` single-bit alterations rejected fail-closed), `{1,1,1,1}` single-xor vacuum involution (`restore_abs_err = 0.0`), exact involutory rewind (`pbit_rewind`), and order-invariant sha-256 `gg.domain-merkle-root.v1` commitment (`pbit_bank_merkle_root`, zero heap allocations).
- **shannon source-coding conservation:** trigonometric phase generators expand smooth, structured coordinates in registers from `0` bytes of base array; uncorrelated random payloads consume literal bytes inside the resident sparse vault.

## formal proofs and verified parity (`-O0 == -O3 == wasm`)

- **lean 4.35.0 specification (`proofs/lean/`):** `reverse_uno.lean`, `jolt_spec.lean`, `cavity_core.lean`, and `pbit_merkle_spec.lean` verify under `-DwarningAsError=true` with `0` `sorry`, `0` custom axioms, and standard axioms only (`propext`, `Quot.sound`), locked by `architecture-lock.json`.
- **freestanding wasm (`wasm/pbit.wasm`):** `23,378` bytes, `0` external imports, bit-exact `selftest_hash = 0x403c2026` matching both `-O0` and `-O3` native c11 (`0` hilbert errors, `0` zeckendorf errors, `0` parity errors, `0` vacuum involution errors, `0` rewind errors, `129/129` single-bit alterations refused).
- **1-exabit (`1,000` petabits) measured throughput (apple m6, `500,000` full probes):** `8.823 mops/s` native c11 (`56.672 ms`) and `3.065 mops/s` freestanding wasm (`163.123 ms`), identical sink `0x81fb71b461c449f0`, `237,600` bytes resident slab, `0` bytes base array.

## lineage

part of the `colony.technology` and `aquarius` `softspace` stack (`draft-lmtlssss-softspace-04`, `aquarius` paper 2.2.0 `doi:10.5281/zenodo.24958314`, and `jolt`).

## license

apache-2.0 (`LICENSE`). copyright (c) 2026 colony.technology.
