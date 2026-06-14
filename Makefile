# ─────────────────────────────────────────────
#  ISA Simulator — headless build
# ─────────────────────────────────────────────

CC      := gcc
CFLAGS  := -std=c11 -Wall -Wextra -Wpedantic -Isrc -Iinclude
LDFLAGS :=

# Directories
SRC_DIR   := src
BUILD_DIR := build
BIN_DIR   := bin

# Output binary
TARGET := $(BIN_DIR)/CPU-Simulator

# ─── Source discovery ─────────────────────────
#  Grab every .c under src/, excluding the gui/ subtree
SRCS := $(shell find $(SRC_DIR) -name '*.c' ! -path '*/gui/*')
OBJS := $(patsubst $(SRC_DIR)/%.c, $(BUILD_DIR)/%.o, $(SRCS))

# ─── Default target ───────────────────────────
.PHONY: all
all: release

# ─── Release build ────────────────────────────
.PHONY: release
release: CFLAGS += -O2 -DNDEBUG
release: $(TARGET)

# ─── Debug build ──────────────────────────────
.PHONY: debug
debug: CFLAGS += -g3 -O0 -DDEBUG -fsanitize=address,undefined
debug: LDFLAGS += -fsanitize=address,undefined
debug: $(TARGET)

# ─── Link ─────────────────────────────────────
$(TARGET): $(OBJS)
	@mkdir -p $(BIN_DIR)
	$(CC) $(CFLAGS) $^ -o $@ $(LDFLAGS)
	@echo "  → $(TARGET)"

# ─── Compile ──────────────────────────────────
$(BUILD_DIR)/%.o: $(SRC_DIR)/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -MMD -MP -c $< -o $@

# Include auto-generated dependency files
-include $(OBJS:.o=.d)

# ─── Run ──────────────────────────────────────
.PHONY: run
run: release
	./$(TARGET)

# ─── Tests ────────────────────────────────────
TEST_SRCS := $(wildcard tests/*.c)
TEST_BINS := $(patsubst tests/%.c, $(BUILD_DIR)/tests/%, $(TEST_SRCS))

.PHONY: test
test: $(TEST_BINS)
	@for t in $(TEST_BINS); do echo "running $$t"; ./$$t; done

$(BUILD_DIR)/tests/%: tests/%.c $(filter-out $(BUILD_DIR)/main.o, $(OBJS))
	@mkdir -p $(BUILD_DIR)/tests
	$(CC) $(CFLAGS) -g $^ -o $@ $(LDFLAGS)

# ─── Housekeeping ─────────────────────────────
.PHONY: clean
clean:
	rm -rf $(BUILD_DIR) $(BIN_DIR)

.PHONY: help
help:
	@echo ""
	@echo "  make          — release build (optimised)"
	@echo "  make debug    — debug build (ASan + UBSan, symbols)"
	@echo "  make run      — build and run"
	@echo "  make test     — build and run all tests"
	@echo "  make clean    — remove build artefacts"
	@echo ""
