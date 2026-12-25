CC       ?= cc
WASM_CC  ?= $(shell [ -x /opt/homebrew/opt/llvm/bin/clang ] && echo /opt/homebrew/opt/llvm/bin/clang || echo clang)
NVCC     ?= nvcc
CFLAGS   := -O3 -std=c11 -Wall -Wextra -Werror -ffp-contract=off
WFLAGS   := --target=wasm32 -O3 -msimd128 -mbulk-memory -fno-builtin -nostdlib -ffp-contract=off -Wall -Wextra -Werror

.PHONY: all native wasm cuda test bench adversarial stream laws clean

all: native wasm

native: bin/pbit

bin/pbit: src/pbit_core.c
	@mkdir -p bin
	$(CC) $(CFLAGS) -DPBIT_NATIVE_MAIN src/pbit_core.c -o bin/pbit.tmp && mv -f bin/pbit.tmp bin/pbit

wasm: wasm/pbit.wasm

wasm/pbit.wasm: src/pbit_core.c
	@mkdir -p wasm
	$(WASM_CC) $(WFLAGS) -Wl,--no-entry -Wl,--export-dynamic -Wl,--gc-sections src/pbit_core.c -o wasm/pbit.wasm.tmp && mv -f wasm/pbit.wasm.tmp wasm/pbit.wasm

cuda: bin/pbit_gpu_sm86

bin/pbit_gpu_sm86: cuda/pbit_gpu_sm86.cu
	@mkdir -p bin
	$(NVCC) -ccbin clang-14 -arch=sm_86 -O3 --fmad=false -Xcompiler "-Wall -Wextra -Werror" cuda/pbit_gpu_sm86.cu -o bin/pbit_gpu_sm86.tmp && mv -f bin/pbit_gpu_sm86.tmp bin/pbit_gpu_sm86

test: native wasm adversarial stream laws
	@echo "=== Checking -O0 == -O3 == WASM bit-exact parity ==="
	@set -eu; d=$$(mktemp -d); trap 'rm -f "$$d/o0"; rmdir "$$d"' EXIT; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O0 -DPBIT_NATIVE_MAIN src/pbit_core.c -o "$$d/o0"; \
	 O0=$$("$$d/o0" verify --pbits 1000); \
	 O3=$$(./bin/pbit verify --pbits 1000); \
	 test "$$O0" = "$$O3" || { echo "O0 != O3"; exit 1; }; \
	 W=$$(node bin/pbit.mjs verify --pbits 1000 --wasm --json); \
	 echo "$$W"; \
	 node -e 'const [n,w] = process.argv.slice(1).map(JSON.parse); for (const k of Object.keys(n)) if (String(n[k]) !== String(w[k])) throw Error(k + " differs"); if (n.selftest_hash !== "0x403c2026" || n.tamper_refused !== "129/129") throw Error("unexpected Merkle report")' "$$O3" "$$W"
	@node bin/pbit.mjs write 999999999999999 0x51a70123cafebabe --pbits 1000 --bank 777 --wasm --json
	@node bin/pbit.mjs merkle --pbits 1000 --bank 777 --wasm --json
	@echo "ALL PBIT PARITY GATES PASS"

adversarial: src/pbit_core.c src/pbit_softmath_kv.h tests/test_pbit_adversarial.c tests/test_pbit_softmath_kv.c
	@set -eu; d=$$(mktemp -d); trap 'rm -f "$$d/check"; rmdir "$$d"' EXIT; \
	 for f in tests/test_pbit_adversarial.c tests/test_pbit_softmath_kv.c; do \
	   $(CC) $(CFLAGS) -fsanitize=undefined -fno-sanitize-recover=all "$$f" -o "$$d/check"; \
	   "$$d/check"; \
	 done

stream: src/pbit_core.c src/pbit_core.h src/pbit_window.h tests/pbit_stream.c
	@set -eu; d=$$(mktemp -d); trap 'rm -f "$$d/stream"; rmdir "$$d"' EXIT; \
	 for opt in -O0 -O3; do \
	   $(CC) $(filter-out -O3,$(CFLAGS)) "$$opt" -fsanitize=undefined -fno-sanitize-recover=all tests/pbit_stream.c src/pbit_core.c -o "$$d/stream"; \
	   "$$d/stream"; \
	 done

laws: laws/hilbert48.c laws/hilbert48.inc laws/phi_fib.c laws/phi_fib.inc src/pbit_core.c src/pbit_core.h
	@set -eu; d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O3 -Ilaws laws/hilbert48.c -o "$$d/o3" -lm; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O0 -Ilaws laws/hilbert48.c -o "$$d/o0" -lm; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O2 -DGLEAN_TRUE -Ilaws laws/hilbert48.c -o "$$d/true" -lm; \
	 O3=$$("$$d/o3"); O0=$$("$$d/o0"); TR=$$("$$d/true" 2>"$$d/w.txt"); \
	 test "$$O3" = "$$O0" && test "$$O3" = "$$TR"; \
	 grep -Eq '^[0-9]+ numbers were asked for and 0 of them were wrong$$' "$$d/w.txt"; \
	 echo "$$O3"; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O3 -Ilaws laws/phi_fib.c -o "$$d/p3"; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O0 -Ilaws laws/phi_fib.c -o "$$d/p0"; \
	 $(CC) $(filter-out -O3,$(CFLAGS)) -O2 -DGLEAN_TRUE -Ilaws laws/phi_fib.c -o "$$d/pt"; \
	 P3=$$("$$d/p3"); P0=$$("$$d/p0"); PT=$$("$$d/pt" 2>"$$d/pw.txt"); \
	 test "$$P3" = "$$P0" && test "$$P3" = "$$PT"; \
	 grep -Eq '^[0-9]+ numbers were asked for and 0 of them were wrong$$' "$$d/pw.txt"; \
	 echo "$$P3"

bench: native wasm
	@./bin/pbit bench --pbits 1000 --ops 500000
	@./bin/pbit bench-fast --pbits 1000 --ops 500000
	@node bin/pbit.mjs bench --pbits 1000 --ops 500000 --wasm --json

clean:
	rm -f bin/pbit bin/pbit_clang bin/pbit_gpu_sm86
