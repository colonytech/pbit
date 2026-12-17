CC       ?= cc
WASM_CC  ?= $(shell [ -x /opt/homebrew/opt/llvm/bin/clang ] && echo /opt/homebrew/opt/llvm/bin/clang || echo clang)
NVCC     ?= nvcc
CFLAGS   := -O3 -std=c11 -Wall -Wextra -Werror -ffp-contract=off
WFLAGS   := --target=wasm32 -O3 -msimd128 -mbulk-memory -fno-builtin -nostdlib -ffp-contract=off -Wall -Wextra -Werror

.PHONY: all native wasm cuda test bench adversarial clean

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

test: native wasm adversarial
	@echo "=== Checking -O0 == -O3 == WASM bit-exact parity ==="
	@$(CC) -O0 -std=c11 -Wall -Wextra -Werror -ffp-contract=off -DPBIT_NATIVE_MAIN src/pbit_core.c -o /tmp/pbit_o0_check
	@O0=$$(/tmp/pbit_o0_check verify --pbits 1000); \
	 O3=$$(./bin/pbit verify --pbits 1000); \
	 rm -f /tmp/pbit_o0_check; \
	 test "$$O0" = "$$O3" || (echo "O0 != O3"; exit 1)
	@node bin/pbit.mjs verify --pbits 1000 --wasm --json
	@node bin/pbit.mjs write 999999999999999 0x51a70123cafebabe --pbits 1000 --bank 777 --json
	@echo "ALL PBIT PARITY GATES PASS"

adversarial: src/pbit_core.c tests/test_pbit_adversarial.c
	@$(CC) $(CFLAGS) -fsanitize=undefined -fno-sanitize-recover=all tests/test_pbit_adversarial.c -o /tmp/pbit_adv_ubsan
	@/tmp/pbit_adv_ubsan
	@rm -f /tmp/pbit_adv_ubsan

bench: native wasm
	@./bin/pbit bench --pbits 1000 --ops 500000
	@./bin/pbit bench-fast --pbits 1000 --ops 500000
	@node bin/pbit.mjs bench --pbits 1000 --ops 500000 --wasm --json

clean:
	rm -f bin/pbit bin/pbit_clang bin/pbit_gpu_sm86
