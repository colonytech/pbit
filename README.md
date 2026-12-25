<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/mark-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/mark.svg">
  <img alt="pbit" src="assets/mark.svg" width="112">
</picture>

# pbit

**We address petabits in softerspace and carry reversible programs through one fixed bank.**

We separate the size of the address space from the amount of information that crosses the boundary at one time. We can visit a sequence of any finite length by reading a window, restoring the bank and using it again. The last word we read on the way out is the first we read on the way back. A partial window can change which words travel together. Each word keeps its absolute address.

[The stream interface](src/pbit_window.h) preserves each absolute address in either direction. [The proof](proofs/lean/pbit_window.lean) gives the order and the condition for exact return. Run `make stream` to check the compiled path across window boundaries. One window holds up to 1,024 words. The caller supplies the sequence.

In [qbit](https://github.com/colonytech/qbit) we use this same bank to run reversible quantum programs on classical silicon. [glean](https://github.com/colonytech/glean) supplies the law and its inverse. The [program theorem and reproducible checks](https://github.com/colonytech/qbit/blob/main/docs/recognition.md) connect the three protocols.

## address space

We address `N × 10^15` logical bits in `N` petabit banks. The C11 core uses a fixed 237,600-byte slab for sparse writes, undo records and the seal. The base array uses zero bytes. The bundled WebAssembly module runs with zero imports.

## run

```sh
npx github:colonytech/pbit verify --pbits 1000
npx github:colonytech/pbit probe 999999999999999 --pbits 1000 --bank 777
npx github:colonytech/pbit write 999999999999999 0x51a70123cafebabe --pbits 1000 --bank 777
npx github:colonytech/pbit merkle --pbits 1000 --bank 777
```

Each command starts a new bank set. The `write` command prints the changed bank root and rewinds the write in the same process. A separate `merkle` command reports the initial root of the selected bank.

## build and verify

```sh
git clone https://git.colony.technology/pbit.git
cd pbit
make -B test
make bench
```

Source mirrors are available on [Codeberg](https://codeberg.org/colonytech/pbit). To install the CLI from a mirror, run `sh install.sh`. Set `PBIT_REPO` to select the clone URL. The Node.js CLI uses the bundled module when the native executable is absent or when you specify `--wasm`. Rebuilding the module requires Clang with the WebAssembly target and `wasm-ld`. Set `WASM_CC` to select that compiler.

## storage and rewind

| Item | Capacity | Bytes |
| --- | ---: | ---: |
| Pass H vault | 4,096 slots × 40 | 163,840 |
| N2 undo history | 1,024 records × 72 | 73,728 |
| IMP-9 seal | 4 words × 8 | 32 |
| **Total slab** | | **237,600** |

A bank accepts coordinates from 0 through 999,999,999,999,999. One thousand banks address one exabit. The phase generator produces structured values from the coordinate and bank. Independent payloads occupy physical vault slots. All banks share the same 4,096 slots. The slab count excludes code, the execution stack and result buffers.

`pbit_write` records the previous state and the XOR change to the carrier and seal. Once the history is full, the next successful write replaces the oldest record. `pbit_rewind` returns the number of writes it restored. Read `pbit_undo_depth` for the available history and `pbit_undo_overflow_count` for the number of evictions since initialization.

## probes and commitments

The full probe returns the 48-bit Skilling Hilbert key, three 16-bit axes, the Zeckendorf representation and the payload. `pbit_probe_fast` skips the coordinate transforms and bypasses phase calculations for vacuum values. `pbit_probe_batch` returns a batch result for HWM1 framing. The CUDA source is in `cuda/` and the standalone integer helpers are in `src/pbit_softmath_kv.h`.

`pbit_bank_merkle_root` validates each active carrier and commits the selected bank to a `gg.domain-merkle-root.v1` SHA-256 root. Decimal coordinate names sort in string order, so `coord:10` precedes `coord:2`. The sort uses the spare word in each vault slot and clears it before returning. The root is independent of insertion order. Request it explicitly to keep the sort out of the write path.

## verification

At 1,000 banks the original core check returns `0xad7e6e0e` and rejects 128 of 128 single-bit changes. The extended check includes the bank root, rejects 129 of 129 changes and returns `0x403c2026`. The native C11 builds at `-O0` and `-O3` and the 25,050-byte `wasm32-simd128` build agree. The 500,000-probe result is `0x81fb71b461c449f0`.

The Lean 4.35.0 modules in [proofs/lean](proofs/lean) specify the slab accounting, reversible state transitions, bank commitments and kinetic charts for pulsar. [architecture-lock.json](architecture-lock.json) lists the required declarations and native exports. The runtime checks exercise the C and WebAssembly implementations.

## lineage

Part of the colony.technology and aquarius softspace stack. See [softspace](https://doi.org/10.5281/zenodo.25464671), [aquarius 2.2.2](https://doi.org/10.5281/zenodo.25464866) and [pulsar](https://github.com/aquariuslab/pulsar).

## license

Apache-2.0 ([LICENSE](LICENSE)). Copyright © 2026 colony.technology.
