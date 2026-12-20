#!/usr/bin/env node
/**
 * pbit — Arbitrary-petabit softerspace manifold CLI (zero dependencies).
 *
 * Executes either the native C11 binary (`bin/pbit`) or the bundled freestanding
 * zero-import `wasm/pbit.wasm` (`11 KB`, bit-exact parity across `-O0`, `-O3`, and WASM).
 *
 * Usage:
 *   pbit [verify|probe|write|merkle|bench|init] [--pbits N] [--bank B] [--ops K] [--wasm]
 */
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { performance } from "node:perf_hooks";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..");
const NATIVE_BIN = path.join(ROOT, "bin", "pbit");
const WASM_PATH = path.join(ROOT, "wasm", "pbit.wasm");

const N3A_NAMES = ["VACUUM", "TRIG_GEN", "TRIG_N2_DELTA", "DIRECT_RESIDENT"];

function parseArgs(argv) {
  const args = argv.slice(2);
  let cmd = "verify";
  let pbits = 1n;
  let bank = 0n;
  let ops = 500000;
  let coord = 42n;
  let value = 0x51a70123cafebaben;
  let forceWasm = false;
  let jsonOut = false;

  const positional = [];
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === "--pbits" && i + 1 < args.length) pbits = BigInt(args[++i]);
    else if (a === "--bank" && i + 1 < args.length) bank = BigInt(args[++i]);
    else if (a === "--ops" && i + 1 < args.length) ops = Number(args[++i]);
    else if (a === "--wasm") forceWasm = true;
    else if (a === "--json") jsonOut = true;
    else if (a === "-h" || a === "--help") cmd = "help";
    else positional.push(a);
  }
  if (cmd !== "help" && positional.length > 0) {
    cmd = positional[0];
    if (positional.length > 1) coord = BigInt(positional[1]);
    if (positional.length > 2) value = BigInt(positional[2]);
  }
  if (pbits < 1n) pbits = 1n;
  return { cmd, pbits, bank, ops, coord, value, forceWasm, jsonOut };
}

function loadWasm() {
  const bytes = fs.readFileSync(WASM_PATH);
  const mod = new WebAssembly.Module(bytes);
  const imports = WebAssembly.Module.imports(mod);
  if (imports.length !== 0) {
    throw new Error(`pbit.wasm expected 0 imports, found ${imports.length}`);
  }
  const inst = new WebAssembly.Instance(mod, {});
  return { ex: inst.exports, wasmBytes: bytes.byteLength };
}

function readSelftestReport(mem, ptr) {
  const dv = new DataView(mem.buffer, ptr, 48);
  const passed = dv.getUint32(0, true) === 1;
  const hilbert_errors = dv.getUint32(4, true);
  const zeckendorf_errors = dv.getUint32(8, true);
  const parity_errors = dv.getUint32(12, true);
  const vacuum_inv_errors = dv.getUint32(16, true);
  const rewind_errors = dv.getUint32(20, true);
  const tamper_detected = dv.getUint32(24, true);
  const tamper_tested = dv.getUint32(28, true);
  const selftest_hash = "0x" + (dv.getUint32(32, true) >>> 0).toString(16).padStart(8, "0");
  const resident_slab_bytes = dv.getUint32(36, true);
  const logical_pbits = dv.getBigUint64(40, true);
  return {
    status: passed ? "PASS" : "FAIL",
    logical_pbits: logical_pbits.toString(),
    logical_bits_expr: `${logical_pbits} x 10^15`,
    logical_tb: (logical_pbits * 125n).toString(),
    resident_slab_bytes,
    base_array_bytes: 0,
    hilbert_errors,
    zeckendorf_errors,
    parity_errors,
    vacuum_inv_errors,
    rewind_errors,
    tamper_refused: `${tamper_detected}/${tamper_tested}`,
    selftest_hash,
  };
}

function readProbeResult(mem, ptr) {
  const dv = new DataView(mem.buffer, ptr, 104);
  const bank = dv.getBigUint64(0, true);
  const coord = dv.getBigUint64(8, true);
  const hilbert48 = "0x" + dv.getBigUint64(16, true).toString(16).padStart(12, "0");
  const zlo = dv.getBigUint64(24, true);
  const zhi = dv.getBigUint64(32, true);
  const payload64 = "0x" + dv.getBigUint64(40, true).toString(16).padStart(16, "0");
  const qx = dv.getUint32(48, true);
  const qy = dv.getUint32(52, true);
  const qz = dv.getUint32(56, true);
  const n3a_trit = dv.getUint32(60, true);
  const parity_ok = dv.getUint32(64, true) === 1;
  const vacuum_inv_ok = dv.getUint32(68, true) === 1;
  const trig_cos = dv.getFloat64(72, true);
  const trig_sin = dv.getFloat64(80, true);
  return {
    bank: bank.toString(),
    coord: coord.toString(),
    hilbert48,
    hilbert_xyz: [qx, qy, qz],
    zeckendorf_hex: `0x${zhi.toString(16).padStart(7, "0")}${zlo.toString(16).padStart(16, "0")}`,
    n3a_trit,
    n3a_regime: N3A_NAMES[n3a_trit] ?? "UNKNOWN",
    trig_cos,
    trig_sin,
    payload64,
    parity_ok,
    vacuum_inv_ok,
  };
}

function readHex32(mem, ptr) {
  const bytes = new Uint8Array(mem.buffer, ptr, 32);
  let out = "";
  for (let i = 0; i < 32; i++) out += bytes[i].toString(16).padStart(2, "0");
  return out;
}

function hasNative() {
  try {
    fs.accessSync(NATIVE_BIN, fs.constants.X_OK);
    return true;
  } catch {
    return false;
  }
}

function printHelp() {
  console.log(`pbit · arbitrary-petabit softerspace manifold (0 B base array, freestanding C11 + 0-import WASM)

usage:
  pbit verify [--pbits N] [--wasm] [--json]
  pbit probe <coord> [--pbits N] [--bank B] [--wasm] [--json]
  pbit write <coord> [hex_u64] [--pbits N] [--bank B] [--json]
  pbit merkle [--pbits N] [--bank B] [--wasm] [--json]
  pbit bench [--pbits N] [--ops K] [--wasm] [--json]
  pbit init [--pbits N] [--json]

examples:
  pbit verify --pbits 1000
  pbit probe 999999999999999 --pbits 1000 --bank 777
  pbit bench --pbits 1000000 --ops 500000`);
}

function main() {
  const opts = parseArgs(process.argv);
  if (opts.cmd === "help") {
    printHelp();
    return;
  }

  const useNative = !opts.forceWasm && hasNative() && ["verify", "probe", "merkle", "bench"].includes(opts.cmd);
  if (useNative) {
    const cli = [opts.cmd, "--pbits", opts.pbits.toString()];
    if (opts.cmd === "probe") cli.push("--bank", opts.bank.toString(), opts.coord.toString());
    if (opts.cmd === "merkle") cli.push("--bank", opts.bank.toString());
    if (opts.cmd === "bench") cli.push("--ops", String(opts.ops));
    const raw = execFileSync(NATIVE_BIN, cli, { encoding: "utf8" }).trim();
    if (opts.jsonOut) {
      console.log(raw);
    } else {
      const obj = JSON.parse(raw);
      console.log(JSON.stringify({ ...obj, runtime: "native-c11" }, null, 2));
    }
    return;
  }

  const { ex, wasmBytes } = loadWasm();
  if (opts.cmd === "init") {
    ex.pbit_init(opts.pbits, 0x51a701239e3779b9n);
    const out = {
      status: "READY",
      runtime: "wasm32-simd128 (0 imports)",
      wasm_bytes: wasmBytes,
      logical_pbits: opts.pbits.toString(),
      logical_bits_expr: `${opts.pbits} x 10^15`,
      logical_tb: (opts.pbits * 125n).toString(),
      resident_slab_bytes: ex.pbit_resident_slab_bytes(),
      base_array_bytes: 0,
      shannon_note: "Obstruction Theorem 1: 0 B base allocation addresses arbitrary sparse coordinates and trigonometric generators; irreducible random payloads consume resident vault bytes.",
    };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    return;
  }

  if (opts.cmd === "verify") {
    const ptr = ex.pbit_selftest(opts.pbits);
    const rep = readSelftestReport(ex.memory, ptr);
    const out = { ...rep, runtime: "wasm32-simd128 (0 imports)", wasm_bytes: wasmBytes };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    if (rep.status !== "PASS") process.exit(1);
    return;
  }

  if (opts.cmd === "probe") {
    ex.pbit_init(opts.pbits, 0x51a701239e3779b9n);
    const ptr = ex.pbit_probe(opts.bank, opts.coord);
    const pr = readProbeResult(ex.memory, ptr);
    const out = {
      ...pr,
      logical_pbits: opts.pbits.toString(),
      resident_slab_bytes: ex.pbit_resident_slab_bytes(),
      base_array_bytes: 0,
      runtime: "wasm32-simd128 (0 imports)",
    };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    return;
  }

  if (opts.cmd === "merkle") {
    ex.pbit_init(opts.pbits, 0x51a701239e3779b9n);
    const b = opts.bank % opts.pbits;
    const rootPtr = ex.pbit_merkle_root_buf();
    const active = ex.pbit_bank_merkle_root(b, rootPtr);
    if (active < 0) throw new Error(`pbit_bank_merkle_root failed rc=${active}`);
    const out = {
      schema: "gg.domain-merkle-root.v1",
      domain: "pbit",
      bank: b.toString(),
      active_coords: active,
      root_sha256: readHex32(ex.memory, rootPtr),
      resident_slab_bytes: ex.pbit_resident_slab_bytes(),
      base_array_bytes: 0,
      runtime: "wasm32-simd128 (0 imports)",
    };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    return;
  }

  if (opts.cmd === "write") {
    ex.pbit_init(opts.pbits, 0x51a701239e3779b9n);
    const rootPtr = ex.pbit_merkle_root_buf();
    const beforeRootRc = ex.pbit_bank_merkle_root(opts.bank, rootPtr);
    if (beforeRootRc < 0) throw new Error(`pbit_bank_merkle_root failed rc=${beforeRootRc}`);
    const merkleBefore = readHex32(ex.memory, rootPtr);
    const beforePtr = ex.pbit_probe(opts.bank, opts.coord);
    const before = readProbeResult(ex.memory, beforePtr);
    const rc = ex.pbit_write(opts.bank, opts.coord, opts.value, 2);
    if (rc !== 0) throw new Error(`pbit_write failed rc=${rc}`);
    const afterRootRc = ex.pbit_bank_merkle_root(opts.bank, rootPtr);
    if (afterRootRc !== 1) throw new Error(`pbit_bank_merkle_root expected 1 active coord, got ${afterRootRc}`);
    const merkleAfterWrite = readHex32(ex.memory, rootPtr);
    const sealAfterWrite = "0x" + BigInt.asUintN(64, ex.pbit_seal_word(0)).toString(16).padStart(16, "0");
    const afterPtr = ex.pbit_probe(opts.bank, opts.coord);
    const after = readProbeResult(ex.memory, afterPtr);
    ex.pbit_rewind(1);
    const unwoundRootRc = ex.pbit_bank_merkle_root(opts.bank, rootPtr);
    if (unwoundRootRc !== 0) throw new Error(`pbit_bank_merkle_root expected 0 active coords after rewind, got ${unwoundRootRc}`);
    const merkleAfterRewind = readHex32(ex.memory, rootPtr);
    const unwoundPtr = ex.pbit_probe(opts.bank, opts.coord);
    const unwound = readProbeResult(ex.memory, unwoundPtr);
    const sealAfterRewind = "0x" + BigInt.asUintN(64, ex.pbit_seal_word(0)).toString(16).padStart(16, "0");
    const out = {
      status:
        unwound.payload64 === before.payload64 &&
        sealAfterRewind === "0x0000000000000000" &&
        merkleAfterRewind === merkleBefore &&
        merkleAfterWrite !== merkleBefore
          ? "PASS"
          : "FAIL",
      bank: opts.bank.toString(),
      coord: opts.coord.toString(),
      before_payload: before.payload64,
      written_payload: after.payload64,
      imp9_seal_word0: sealAfterWrite,
      bank_merkle_root: merkleAfterWrite,
      rewound_payload: unwound.payload64,
      imp9_seal_after_rewind: sealAfterRewind,
      bank_merkle_root_after_rewind: merkleAfterRewind,
      vault_used_after_rewind: ex.pbit_vault_count(),
      resident_slab_bytes: ex.pbit_resident_slab_bytes(),
    };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    if (out.status !== "PASS") process.exit(1);
    return;
  }

  if (opts.cmd === "bench") {
    const t0 = performance.now();
    const sink = BigInt.asUintN(64, ex.pbit_bench_probes(opts.pbits, opts.ops));
    const dt = performance.now() - t0;
    const out = {
      runtime: "wasm32-simd128 (0 imports)",
      wasm_bytes: wasmBytes,
      logical_pbits: opts.pbits.toString(),
      logical_tb: (opts.pbits * 125n).toString(),
      ops: opts.ops,
      elapsed_ms: Number(dt.toFixed(3)),
      mops_per_sec: Number((opts.ops / (dt * 1000)).toFixed(3)),
      resident_slab_bytes: ex.pbit_resident_slab_bytes(),
      base_array_bytes: 0,
      sink: "0x" + sink.toString(16).padStart(16, "0"),
    };
    console.log(opts.jsonOut ? JSON.stringify(out) : JSON.stringify(out, null, 2));
    return;
  }

  printHelp();
  process.exit(2);
}

main();
