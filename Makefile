# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 PrimoLab (primolab.dev)
# Part of Primo ARM Miner. Additional terms under section 7 of the GNU GPL
# version 3 apply to this file: see the NOTICE file.

# Primo ARM Miner Makefile

ifeq ($(origin CC), default)
CC := $(firstword $(foreach c,clang-16 clang-22 clang-21 clang-20 clang-19 clang-18 clang-17 clang cc,$(if $(shell command -v $(c) 2>/dev/null),$(c))))
endif

ifeq ($(origin CXX), default)
CXX := $(firstword $(foreach c,clang++-16 clang++-22 clang++-21 clang++-20 clang++-19 clang++-18 clang++-17 clang++ c++,$(if $(shell command -v $(c) 2>/dev/null),$(c))))
endif

CC_VERSION_LINE := $(shell $(CC) --version 2>/dev/null | head -1 | tr '[:upper:]' '[:lower:]')
CC_IS_CLANG := $(findstring clang,$(CC_VERSION_LINE))
CC_IS_ZIG := $(findstring zig,$(CC))

ifeq ($(findstring clang version 16,$(CC_VERSION_LINE)),)
$(shell printf '%s\n' 'primo: building with $(CC) -- clang-16 is the validated/fastest toolchain here' >&2)
endif

ifneq ($(CC_IS_CLANG),)
PRIMO_LLD_OK := $(shell printf 'int main(void){return 0;}' | $(CC) -fuse-ld=lld -x c - -o /dev/null >/dev/null 2>&1 && echo yes)
ifeq ($(PRIMO_LLD_OK),yes)
PRIMO_LINKER ?= lld
else
PRIMO_LINKER ?=
endif
else
PRIMO_LINKER ?=
endif

PROFILE ?= rk3588

COMMON_CPPFLAGS = -flax-vector-conversions -I./include -I./src
DEPFLAGS = -MMD -MP
COMMON_OPT_FLAGS = -O3 -ffinite-loops -ffast-math
COMMON_OPT_FLAGS += -D_REENTRANT
COMMON_OPT_FLAGS += -falign-functions=16 -fomit-frame-pointer -fpic
COMMON_OPT_FLAGS += -pthread -flto -fno-stack-protector -Wall

PRIMO_MARCH ?= armv8-a+crypto
PRIMO_MTUNE ?= cortex_a53
BASE_ARCH_FLAGS = $(or $(strip $(PRIMO_ARCH_FLAGS_OVERRIDE)),-march=$(PRIMO_MARCH) -mtune=$(PRIMO_MTUNE))

ifeq ($(PROFILE),generic)
else
ifneq ($(PRIMO_A53_ERRATA),0)
COMMON_OPT_FLAGS += -mfix-cortex-a53-835769
endif
endif

PRIMO_CPPFLAGS = $(COMMON_CPPFLAGS) $(PRIMO_EXTRA_CPPFLAGS)
PRIMO_CFLAGS = $(BASE_ARCH_FLAGS) $(COMMON_OPT_FLAGS) -std=gnu11 $(PRIMO_EXTRA_CFLAGS)
# Zig sudah menggunakan libc++ secara internal; -stdlib=libc++ hanya untuk clang non-Zig
ifneq ($(CC_IS_ZIG),)
PRIMO_CXXFLAGS = $(BASE_ARCH_FLAGS) $(COMMON_OPT_FLAGS) -funroll-loops -std=c++14 $(PRIMO_EXTRA_CXXFLAGS)
else
PRIMO_CXXFLAGS = $(BASE_ARCH_FLAGS) $(COMMON_OPT_FLAGS) -funroll-loops -std=c++14 -stdlib=libc++ $(PRIMO_EXTRA_CXXFLAGS)
endif
PRIMO_LDFLAGS = -flto -pthread $(PRIMO_EXTRA_LDFLAGS)
PRIMO_LDLIBS = $(or $(strip $(PRIMO_LDLIBS_OVERRIDE)),-lcurl -ljansson -lm)

PRIMO_RANDOMX ?= 1
RANDOMX_DIR = third_party/RandomX
RANDOMX_BUILD_DIR = $(RANDOMX_DIR)/build
RANDOMX_LIB = $(RANDOMX_BUILD_DIR)/librandomx.a
ifneq ($(PRIMO_RANDOMX),0)
PRIMO_CPPFLAGS += -DPRIMO_RANDOMX=1 -I$(RANDOMX_DIR)/src
RANDOMX_LINK = $(RANDOMX_LIB)
else
RANDOMX_LINK =
endif

ifneq ($(CC_IS_CLANG),)
PRIMO_CFLAGS += -mllvm -enable-loop-distribute
SCRYPT_NOSLP_FLAG = -fno-slp-vectorize
else
SCRYPT_NOSLP_FLAG = -fno-tree-slp-vectorize
endif

ifneq ($(strip $(PRIMO_LINKER)),)
PRIMO_LDFLAGS += -fuse-ld=$(PRIMO_LINKER)
endif

HOT_SYMBOLS = src/hot-symbols.txt
PRIMO_LINKER_IS_LLD := $(if $(filter lld lld-% ld.lld ld.lld-%,$(notdir $(strip $(PRIMO_LINKER)))),yes,$(if \
    $(strip $(PRIMO_LINKER)),,$(if $(shell $(CC) -Wl,--version 2>/dev/null | head -1 | grep 'LLD'),yes)))
ifeq ($(PRIMO_LINKER_IS_LLD)$(shell uname -s),yesLinux)
PRIMO_LDFLAGS += -Wl,--symbol-ordering-file=$(HOT_SYMBOLS) -Wl,--no-warn-symbol-ordering
endif

CPPFLAGS += $(PRIMO_CPPFLAGS)
CFLAGS += $(PRIMO_CFLAGS)
CXXFLAGS += $(PRIMO_CXXFLAGS)
LDFLAGS += $(PRIMO_LDFLAGS)
LDLIBS += $(PRIMO_LDLIBS)

CLHASH_EXTRA_FLAGS ?=
CLHASH_LAYOUT_KNOBS = PRIMO_CLHASH_X2_JOURNAL_PAIRS
$(foreach knob,$(CLHASH_LAYOUT_KNOBS),\
  $(if $(findstring $(knob),$(CLHASH_EXTRA_FLAGS)),\
    $(error $(knob) is a cross-TU layout contract between the CLHash entries and verus.cpp; CLHASH_EXTRA_FLAGS reaches only the CLHash TUs. Use: make PRIMO_EXTRA_CPPFLAGS=-D$(knob)=<value>)))

SOURCES_C = \
	src/utils/dns_fallback.c \
	src/algorithm/clhash_native.c \
	src/algorithm/clhash_native_noasm.c \
	src/algorithm/clhash_native_exact.c \
	src/algorithm/clhash_native_v23.c \
	src/algorithm/clhash_native_v23_exact.c \
	src/algorithm/haraka_native.c \
	src/algorithm/verus_selftest.c \
	src/algorithm/cpu_features.c \
	src/algorithm/scrypt_neon.c \
	src/algorithm/sha256_neon.c

SOURCES_CPP = \
	src/main.cpp \
	src/config.cpp \
	src/api.cpp \
	src/miner.cpp \
	src/dev_fee.cpp \
	src/stratum.cpp \
	src/stratum_state.cpp \
	src/stratum_job.cpp \
	src/stratum_rpc.cpp \
	src/stratum_handshake.cpp \
	src/stratum_transport.cpp \
	src/stratum_session.cpp \
	src/stratum_standard.cpp \
	src/stratum_verus.cpp \
	src/algorithm/verus.cpp \
	src/utils/log.cpp

ifneq ($(PRIMO_RANDOMX),0)
SOURCES_CPP += src/algorithm/randomx_algo.cpp \
	src/stratum_xmr.cpp
endif

SOURCES_ASM = \
	src/algorithm/sha256_ce_asm.S \
	src/algorithm/sha256_ce_asm_nopre.S \
	src/algorithm/sha256_ce_asm_ref.S \
	src/algorithm/scrypt_blockmix_asm.S

OBJECTS = $(SOURCES_C:.c=.o) $(SOURCES_CPP:.cpp=.o) $(SOURCES_ASM:.S=.o)

CONTROL_PLANE_SOURCES = src/main.cpp src/config.cpp src/api.cpp src/dev_fee.cpp \
	src/stratum.cpp src/stratum_state.cpp src/stratum_job.cpp src/stratum_rpc.cpp \
	src/stratum_handshake.cpp src/stratum_transport.cpp src/stratum_session.cpp \
	src/stratum_standard.cpp src/stratum_verus.cpp src/stratum_xmr.cpp \
	src/utils/log.cpp src/utils/dns_fallback.c
CONTROL_PLANE_OBJECTS = $(addsuffix .o,$(basename $(CONTROL_PLANE_SOURCES))) \
	$(addsuffix .testhooks.o,$(basename $(filter %.cpp,$(CONTROL_PLANE_SOURCES))))
$(CONTROL_PLANE_OBJECTS): CFLAGS += -fstack-protector-strong
$(CONTROL_PLANE_OBJECTS): CXXFLAGS += -fstack-protector-strong

TARGET = primo-arm-miner

.PHONY: all clean test print-objects print-toolchain

all: $(TARGET)

-include tests/suite.mk
ifndef PRIMO_SUITE
test: $(TARGET)
	@bash tests/run_tests.sh ./$(TARGET)
endif

BUILD_FLAGS_STAMP = .build-flags
BUILD_FLAGS_NOW := $(strip $(CC) | $(CXX) | $(CPPFLAGS) | $(CFLAGS) | $(CXXFLAGS) | $(LDFLAGS) | $(LDLIBS) | $(CLHASH_EXTRA_FLAGS))
ifneq ($(BUILD_FLAGS_NOW),$(strip $(file <$(BUILD_FLAGS_STAMP))))
$(file >$(BUILD_FLAGS_STAMP),$(BUILD_FLAGS_NOW))
endif
$(OBJECTS) $(TEST_HOOK_OBJECTS): $(BUILD_FLAGS_STAMP)

RANDOMX_FLAGS_STAMP = $(RANDOMX_DIR)/.primo-build-compiler
primo_wrapper_sum = $(shell f=$$(command -v $(1) 2>/dev/null); [ -n "$$f" ] && [ -f "$$f" ] && \
    [ $$(wc -c < "$$f") -lt 65536 ] && cksum < "$$f")
RANDOMX_COMPILER_NOW := $(strip $(CC) | $(CXX) | $(call primo_wrapper_sum,$(CC)) | $(call primo_wrapper_sum,$(CXX)))
ifneq ($(PRIMO_RANDOMX),0)
ifneq ($(RANDOMX_COMPILER_NOW),$(strip $(file <$(RANDOMX_FLAGS_STAMP))))
$(file >$(RANDOMX_FLAGS_STAMP),$(RANDOMX_COMPILER_NOW))
endif
endif
RANDOMX_SOURCES = $(wildcard $(RANDOMX_DIR)/src/*.cpp $(RANDOMX_DIR)/src/*.hpp \
                             $(RANDOMX_DIR)/src/*.c $(RANDOMX_DIR)/src/*.h $(RANDOMX_DIR)/src/*.S \
                             $(RANDOMX_DIR)/src/*/*.c $(RANDOMX_DIR)/src/*/*.h $(RANDOMX_DIR)/src/*/*.S \
                             $(RANDOMX_DIR)/src/*/*.inc $(RANDOMX_DIR)/CMakeLists.txt)

$(TARGET): $(OBJECTS) $(RANDOMX_LINK) $(HOT_SYMBOLS) $(BUILD_FLAGS_STAMP)
	@echo "Linking $(TARGET)..."
	$(CXX) $(OBJECTS) $(RANDOMX_LINK) $(LDFLAGS) $(LDLIBS) -o $(TARGET)
	@echo "Build complete!"
	@ls -lh $(TARGET)

# cmake build of the vendored library.
# Untuk Zig: gunakan format list (zig;cc;-target;aarch64-linux-musl)
# karena CMake tidak menerima -target sebagai bagian dari CMAKE_C_FLAGS.
$(RANDOMX_LIB): $(RANDOMX_SOURCES) $(RANDOMX_FLAGS_STAMP)
	@echo "Building vendored RandomX library..."
	@if [ -f $(RANDOMX_BUILD_DIR)/CMakeCache.txt ] && \
	    { ! grep -qx 'CMAKE_CXX_COMPILER:[A-Z]*=$(shell command -v $(CXX) 2>/dev/null || echo $(CXX))' $(RANDOMX_BUILD_DIR)/CMakeCache.txt || \
	      ! cmp -s $(RANDOMX_FLAGS_STAMP) $(RANDOMX_BUILD_DIR)/.primo-build-compiler; }; then \
		echo "  compiler changed: fresh RandomX build dir"; rm -rf $(RANDOMX_BUILD_DIR); fi
	@if [ -n "$(CC_IS_ZIG)" ]; then \
	  echo "  Zig compiler detected: using list-format CMAKE_*_COMPILER"; \
	  env -u CFLAGS -u CXXFLAGS -u LDFLAGS -u CPPFLAGS \
	    cmake -S $(RANDOMX_DIR) -B $(RANDOMX_BUILD_DIR) \
	    -DCMAKE_BUILD_TYPE=Release \
	    -DCMAKE_C_FLAGS= \
	    -DCMAKE_CXX_FLAGS= \
	    -DCMAKE_C_COMPILER='zig;cc;-target;aarch64-linux-musl' \
	    -DCMAKE_CXX_COMPILER='zig;c++;-target;aarch64-linux-musl' \
	    >/dev/null; \
	else \
	  env -u CFLAGS -u CXXFLAGS -u LDFLAGS -u CPPFLAGS \
	    cmake -S $(RANDOMX_DIR) -B $(RANDOMX_BUILD_DIR) \
	    -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS= -DCMAKE_CXX_FLAGS= \
	    -DCMAKE_C_COMPILER=$(CC) -DCMAKE_CXX_COMPILER=$(CXX) >/dev/null; \
	fi
	env -u CFLAGS -u CXXFLAGS -u LDFLAGS -u CPPFLAGS cmake --build $(RANDOMX_BUILD_DIR) --target randomx \
		-j $(shell nproc 2>/dev/null || echo 4)
	@cp $(RANDOMX_FLAGS_STAMP) $(RANDOMX_BUILD_DIR)/.primo-build-compiler
	@touch $@

.PHONY: randomx-clean
randomx-clean:
	rm -rf $(RANDOMX_BUILD_DIR)

src/algorithm/scrypt_neon.o: src/algorithm/scrypt_neon.c
	@echo "Compiling $< (no SLP vectorize)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) $(SCRYPT_NOSLP_FLAG) -c $< -o $@

src/algorithm/clhash_native.o: src/algorithm/clhash_native.c
	@echo "Compiling $< (no unroll-loops, asm variant)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops $(CLHASH_EXTRA_FLAGS) -c $< -o $@

src/algorithm/clhash_native_noasm.o: src/algorithm/clhash_native_noasm.c src/algorithm/clhash_native.c
	@echo "Compiling $< (no unroll-loops, no-asm variant)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops $(CLHASH_EXTRA_FLAGS) -c $< -o $@

src/algorithm/clhash_native_exact.o: src/algorithm/clhash_native_exact.c src/algorithm/clhash_native.c
	@echo "Compiling $< (no unroll-loops, exact-mulhrs x1 entry)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops $(CLHASH_EXTRA_FLAGS) -c $< -o $@

src/algorithm/clhash_native_v23.o: src/algorithm/clhash_native_v23.c src/algorithm/clhash_native.c
	@echo "Compiling $< (no unroll-loops, VerusHash 2.3 variant)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops $(CLHASH_EXTRA_FLAGS) -c $< -o $@

src/algorithm/clhash_native_v23_exact.o: src/algorithm/clhash_native_v23_exact.c src/algorithm/clhash_native.c
	@echo "Compiling $< (no unroll-loops, VerusHash 2.3 exact x1 entry)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops $(CLHASH_EXTRA_FLAGS) -c $< -o $@

src/algorithm/haraka_native.o: src/algorithm/haraka_native.c
	@echo "Compiling $< (no unroll-loops)..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -fno-unroll-loops -c $< -o $@

%.o: %.c
	@echo "Compiling $<..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -c $< -o $@

%.o: %.cpp
	@echo "Compiling $<..."
	$(CXX) $(CPPFLAGS) $(DEPFLAGS) $(CXXFLAGS) -c $< -o $@

%.o: %.S
	@echo "Assembling $<..."
	$(CC) $(CPPFLAGS) $(DEPFLAGS) $(CFLAGS) -c $< -o $@

clean:
	rm -f $(OBJECTS) $(OBJECTS:.o=.d) $(TARGET) $(SUITE_CLEAN)
	@echo "Clean complete"

print-objects:
	@echo $(OBJECTS)

print-toolchain:
	@echo '$(CC)|$(CXX)|$(PRIMO_LINKER)'

-include $(OBJECTS:.o=.d) $(TEST_HOOK_OBJECTS:.o=.d)