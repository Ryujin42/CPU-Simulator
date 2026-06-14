# CPU Simulator

A complete development environment for writing, assembling, and debugging software on a fully custom 16-bit architecture. CPU Simulator includes an integrated assembly editor, a cycle-accurate virtual machine, memory-mapped devices (screen, controller, RNG, timer), and a real-time visual debugger with stepping, breakpoints, and execution tracing.

---

## Table of Contents

- [Features](#features)
- [Architecture Overview](#architecture-overview)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Instruction Set](#instruction-set)
- [Pseudo Instructions](#pseudo-instructions)
- [Memory Map](#memory-map)
- [Registers and Flags](#registers-and-flags)
- [Devices](#devices)
- [Debugger](#debugger)
- [Building](#building)
- [License](#license)

---

## Features

- **Integrated assembly editor** with syntax highlighting, line numbers, and breakpoint markers
- **Assembler pipeline** — lexer → parser → encoder producing flat 16-bit machine code
- **Cycle-accurate 16-bit CPU** with a fixed 16-bit instruction word and 16 general-purpose registers
- **64 KB address space** with distinct ROM, RAM, stack, VRAM, and device regions
- **160×144 display** at 4bpp (16 colors), rendered in real time from VRAM
- **32-character text overlay** above the screen, written directly via memory-mapped registers
- **Controller input** mapped to a single 16-bit bitmask register
- **Hardware RNG** — reading address `0xD022` always returns a fresh random byte
- **Visual debugger** with register panel, hex memory viewer, execution trace, adjustable speed, and step/step-over controls

---

## Architecture Overview

| Property | Value |
|---|---|
| Architecture | 16-bit |
| Address bus | 16-bit (64 KB) |
| Data bus | 16-bit |
| Instruction width | Fixed 16-bit (2 bytes) |
| Registers | 16 × 16-bit (r0–r15) |
| Special registers | r0 = hardwired zero, r14 = SP, r15 = PC |
| Flags | Z (zero), N (negative), C (carry), V (overflow) |
| Screen | 160 × 144 pixels, 4bpp, 16 colors |
| Text overlay | 32 ASCII characters |
| Stack | Grows downward from 0x7FFE |

---

## Getting Started

**Prerequisites:** GCC or Clang, GTK4, Make.

```bash
# Clone the repository
git clone https://github.com/yourname/cpu-simulator.git
cd cpu-simulator

# Build
make

# Run with an assembly file
./cpu-sim asm/fibonacci.asm

# Run in debugger mode
./cpu-sim --debug asm/fibonacci.asm
```

**Writing your first program:**

```asm
; hello.asm — write "HELLO" to the text overlay

.code
    ldi  r1, 0xD0       ; high byte of text overlay base (0xD000)
    ldi  r2, 0x00       ; low byte
    ; r3 = 0xD000 via shift + or (see docs for 16-bit immediate loading)

    ldi  r4, 'H'
    str  r3, r4, 0

    ldi  r4, 'E'
    str  r3, r4, 1

    ldi  r4, 'L'
    str  r3, r4, 2
    str  r3, r4, 3

    ldi  r4, 'O'
    str  r3, r4, 4

    hlt
```

---

## Project Structure

```
cpu-simulator/
├── Makefile
├── README.md
│
├── src/
│   ├── main.c
│   │
│   ├── assembler/
│   │   ├── lexer.c / lexer.h        # tokenisation
│   │   ├── parser.c / parser.h      # AST construction, pseudo expansion
│   │   └── encoder.c / encoder.h    # emit 16-bit machine code
│   │
│   ├── vm/
│   │   ├── cpu.c / cpu.h            # fetch / decode / execute loop
│   │   ├── memory.c / memory.h      # unified address space + routing
│   │   └── devices/
│   │       ├── display.c / display.h
│   │       ├── keyboard.c / keyboard.h
│   │       ├── rng.c / rng.h
│   │       └── timer.c / timer.h
│   │
│   └── gui/
│       ├── app.c / app.h
│       ├── editor.c / editor.h
│       ├── debugger.c / debugger.h
│       └── panels/
│           ├── registers.c / registers.h
│           ├── memory_view.c / memory_view.h
│           └── trace.c / trace.h
│
├── include/
│   └── common.h          # shared typedefs, constants, error codes
│
├── tests/
│   ├── test_lexer.c
│   ├── test_encoder.c
│   └── test_cpu.c
│
└── asm/
    ├── hello.asm
    └── fibonacci.asm
```

---

## Instruction Set

All instructions are exactly 16 bits wide. The opcode occupies bits [15:12] (the top 4 bits of byte 1).

```
Bit  15  14  13  12  11  10   9   8    7   6   5   4   3   2   1   0
     [    opcode    ] [         byte 1 operands        ] [  byte 2   ]
```

| Opcode | Mnemonic | Encoding | Operation | Flags |
|---|---|---|---|---|
| 0x0 | `NOP` | `0000 ---- ---- ----` | No operation | — |
| 0x1 | `HLT` | `0001 ---- ---- ----` | Halt CPU | — |
| 0x2 | `ADD rA, rB, rC` | `0010 AAAA BBBB CCCC` | rC ← rA + rB | Z N C V |
| 0x3 | `SUB rA, rB, rC` | `0011 AAAA BBBB CCCC` | rC ← rA − rB | Z N C V |
| 0x4 | `NOR rA, rB, rC` | `0100 AAAA BBBB CCCC` | rC ← !(rA \| rB) | Z N |
| 0x5 | `AND rA, rB, rC` | `0101 AAAA BBBB CCCC` | rC ← rA & rB | Z N |
| 0x6 | `XOR rA, rB, rC` | `0110 AAAA BBBB CCCC` | rC ← rA ^ rB | Z N |
| 0x7 | `RSH rA, rC` | `0111 AAAA 0000 CCCC` | rC ← rA >> 1 (logical) | — |
| 0x8 | `LDI rA, imm8` | `1000 AAAA IIII IIII` | rA ← imm8 | — |
| 0x9 | `ADI rA, imm8` | `1001 AAAA IIII IIII` | rA ← rA + imm8 | Z N C V |
| 0xA | `JMP addr12` | `1010 AAAA AAAA AAAA` | PC ← addr12 | — |
| 0xB | `BRH cond, addr10` | `1011 CC AA AAAA AAAA` | if cond: PC ← addr10 | — |
| 0xC | `CAL addr12` | `1100 AAAA AAAA AAAA` | push PC+1, PC ← addr12 | — |
| 0xD | `RET` | `1101 ---- ---- ----` | PC ← pop | — |
| 0xE | `LOD rA, rB, off4` | `1110 AAAA BBBB OOOO` | rB ← Mem[rA + off4] | — |
| 0xF | `STR rA, rB, off4` | `1111 AAAA BBBB OOOO` | Mem[rA + off4] ← rB | — |

**BRH condition codes (CC field):**

| CC | Condition | Test |
|---|---|---|
| 00 | `EQ` | Z = 1 |
| 01 | `NE` | Z = 0 |
| 10 | `LT` | N = 1 |
| 11 | `GE` | N = 0 |

**Address range notes:**
- `JMP` and `CAL` encode a 12-bit absolute address (0x000–0xFFF). Programs larger than 4096 instructions must load full addresses into registers and branch indirectly.
- `BRH` encodes a 10-bit address (0x000–0x3FF).
- `LDI` loads an 8-bit immediate (0–255). To load a 16-bit constant, use two `LDI`/`LSH`/`OR` sequences.
- `LOD`/`STR` support a 4-bit unsigned offset (0–15) added to the base register.

---

## Pseudo Instructions

The assembler expands these into one or more real instructions before encoding. `r0` is always zero, which makes most of these free.

| Mnemonic | Expands to | Operation |
|---|---|---|
| `MOV rA, rC` | `ADD rA, r0, rC` | rC ← rA |
| `NOT rA, rC` | `NOR rA, r0, rC` | rC ← ~rA |
| `NEG rA, rC` | `SUB r0, rA, rC` | rC ← 0 − rA |
| `LSH rA, rC` | `ADD rA, rA, rC` | rC ← rA << 1 |
| `INC rA` | `ADI rA, 1` | rA ← rA + 1 |
| `DEC rA` | `ADI rA, -1` | rA ← rA − 1 |
| `CMP rA, rB` | `SUB rA, rB, r0` | set flags on rA − rB, discard result |
| `PUSH rA` | `STR r14, rA, 0` then `DEC r14` | push rA onto stack |
| `POP rA` | `INC r14` then `LOD r14, rA, 0` | pop stack into rA |

---

## Memory Map

| Range | Size | Region | Description |
|---|---|---|---|
| `0x0000 – 0x3FFF` | 16 KB | ROM | Program code. Write attempts are silently ignored. |
| `0x4000 – 0x6FFF` | 12 KB | RAM | General-purpose data. |
| `0x7000 – 0x7FFF` | 4 KB | Stack | SP initialises to `0x7FFE`, grows downward. |
| `0x8000 – 0xCFFF` | 20 KB | VRAM | 160×144 framebuffer at 4bpp (11,520 bytes used). |
| `0xD000 – 0xD01F` | 32 B | Text overlay | One ASCII character per byte, displayed above the screen. |
| `0xD020 – 0xD021` | 2 B | Controller | Read-only 16-bit button bitmask. |
| `0xD022` | 1 B | RNG | Every read returns a new random byte. Writes are ignored. |
| `0xD023 – 0xD025` | 3 B | Timer | D023 = control, D024–D025 = 16-bit counter. |
| `0xD026 – 0xFFFF` | ~12 KB | Reserved | Available for future devices. |

**VRAM pixel format:** each byte holds two horizontally adjacent pixels. The high nibble is the left pixel, the low nibble is the right pixel. Pixel at (x, y): `addr = 0x8000 + y * 80 + x / 2`.

---

## Registers and Flags

### General-purpose registers

| Register | Alias | Role |
|---|---|---|
| r0 | — | Hardwired zero. Reads always return 0. Writes are ignored. |
| r1 – r12 | — | General purpose. |
| r13 | FP | Frame pointer (convention only, not enforced by hardware). |
| r14 | SP | Stack pointer. Initialised to `0x7FFE` on reset. |
| r15 | PC | Program counter. Points to the next instruction to fetch. |

### Flags

Set by arithmetic and logic instructions where noted.

| Flag | Name | Set when |
|---|---|---|
| Z | Zero | Result is exactly 0 |
| N | Negative | Bit 15 of the result is 1 |
| C | Carry | Unsigned addition overflows, or unsigned subtraction borrows |
| V | Overflow | Signed result overflows the 16-bit range |

---

## Devices

### Display

The 160×144 framebuffer lives at `0x8000`. The GUI redraws the screen whenever the `vram_dirty` flag is set by a write to that region. The 16-color palette is fixed and defined in `src/vm/devices/display.c`.

### Text overlay

32 bytes at `0xD000–0xD01F`. Each byte is one ASCII character rendered as a single row of text above the screen. Writing `0x00` to a position clears it.

### Controller

A 16-bit read-only register at `0xD020`. Each bit represents one button — 1 means pressed.

| Bit | Button | Bit | Button |
|---|---|---|---|
| 0 | D-pad Up | 8 | Start |
| 1 | D-pad Down | 9 | Select |
| 2 | D-pad Left | 10 | L shoulder |
| 3 | D-pad Right | 11 | R shoulder |
| 4 | A | 12–15 | Reserved |
| 5 | B | | |
| 6 | X | | |
| 7 | Y | | |

Reading the controller in assembly:

```asm
ldi  r1, 0xD0
ldi  r2, 0x20
; ... combine into r3 = 0xD020
lod  r3, r4, 0      ; r4 = button bitmask
ldi  r5, 0x01       ; mask for D-pad Up
and  r4, r5, r6     ; r6 != 0 if Up is pressed
```

### RNG

A single byte at `0xD022`. Every read triggers a call to `rand()` in the host and returns the low 8 bits. The value is never stored — there is no backing memory for this address.

### Timer

Three bytes starting at `0xD023`. Writing `0x01` to the control byte (`0xD023`) starts the counter. The 16-bit counter at `0xD024–0xD025` increments at a fixed rate and wraps at 65535.

---

## Debugger

The debugger panel provides:

- **Register view** — all 16 registers plus flags, with changed values highlighted
- **Memory view** — hex dump of any region, address-navigable, highlights the current PC
- **Execution trace** — log of the last N instructions with register side-effects
- **Breakpoints** — click the gutter in the editor to toggle; execution pauses before that instruction
- **Step / Step over** — advance one instruction, or run until the current `CAL` returns
- **Speed control** — slider from single-step to full-speed; underlying `QTimer` interval in GTK4

---

## Building

```bash
# Release build
make

# Debug build (adds -g, disables optimisations)
make debug

# Run tests
make test

# Clean
make clean
```

**Dependencies:**

| Dependency | Purpose | Install |
|---|---|---|
| GCC / Clang | Compiler | System package manager |
| GTK4 | GUI framework | `apt install libgtk-4-dev` / `brew install gtk4` |
| Make | Build system | Usually pre-installed |

---

## License

MIT — see [LICENSE](LICENSE) for details.

<sub>*Documentation written with the assistance of genAI*</sub>
