# ALU — Simulation Waveform Analysis

## Module : `alu.v`
## Testbench : `tb_alu.v`

---

## Simulation Waveform


<img width="1313" height="269" alt="image" src="https://github.com/user-attachments/assets/70a65d24-bb0e-4cd3-8101-054915c567ed" />

<!-- Replace YOUR_ALU_IMAGE_URL_HERE with the actual GitHub image URL after uploading -->

> **Simulation Tool:** EDA Playground — Icarus Verilog 12.0
> **Time Range:** 0ps to 155,000ps
> **Result: ✅ All 29 tests PASSED — fail_count = 0**

---

## Overview

This waveform shows the complete functional verification of the 32-bit ALU
module. The simulation tests all 10 operations — ADD, SUB, AND, OR, XOR,
NOT, SHL, SHR, ASR, PASS — along with the DEFAULT opcode, covering all
NZCV flag combinations. Every test passes — `fail_count` stays at `0`
throughout and `pass_count` reaches `29` (0x1C) by the end.

---

## Signal-by-Signal Description

### `alu_op[3:0]`
Selects the ALU operation. Steps through all opcodes from `0` to `F`
as each group of tests runs. Visible transitions on the waveform:

| Value | Operation | Time Region |
|---|---|---|
| `0` | ADD | 0 – 25,000ps |
| `1` | SUB | 25,000 – 50,000ps |
| `2` | AND | 50,000 – 60,000ps |
| `3` | OR  | 60,000 – 70,000ps |
| `4` | XOR | 70,000 – 80,000ps |
| `5` | NOT | 80,000 – 90,000ps |
| `6` | SHL | 90,000 – 105,000ps |
| `7` | SHR | 105,000 – 120,000ps |
| `8` | ASR | 120,000 – 135,000ps |
| `9` | PASS | 135,000 – 145,000ps |
| `F` | DEFAULT | 145,000 – 155,000ps |

---

### `fail_count[31:0]`
Stays at **`0`** for the entire 155,000ps simulation.
No test fails at any point — confirms full ALU correctness.

---

### `flag_c` — Carry Flag
Pulses HIGH during operations that produce a carry or borrow:
- **ADD carry test:** `0xFFFFFFFF + 1 = 0` — carry out detected
- **ADD ovfl neg:** `0x80000000 + 0x80000000` — carry out detected
- **SUB 30-10:** carry=1 (no borrow, op_a > op_b)
- **SUB equal:** carry=1 (no borrow)
- **SUB ovfl neg:** carry=1
- **SHL carry:** MSB shifted out
- **SHR carry:** LSB shifted out
Stays LOW for AND, OR, XOR, NOT, PASS, DEFAULT operations.

---

### `flag_n` — Negative Flag
Goes HIGH whenever **result bit 31 = 1** (MSB set, negative in signed):
- HIGH during SUB negative result (`0xFFFFFFFB`)
- HIGH during OR all-ones (`0xFFFFFFFF`)
- HIGH during XOR diff (`0xFFFFFFFF`)
- HIGH during NOT zeros (`0xFFFFFFFF`)
- HIGH during SHL by 0 (`0xABCD1234` — MSB=1)
- HIGH during ASR negative tests
- HIGH during PASS `0xDEADBEEF`
Returns LOW whenever result MSB = 0.

---

### `flag_v` — Overflow Flag
Pulses HIGH only during **signed overflow** conditions:
- **ADD ovfl pos:** `0x7FFFFFFF + 1 = 0x80000000` (pos+pos=neg)
- **ADD ovfl neg:** `0x80000000 + 0x80000000 = 0` (neg+neg=pos)
- **SUB ovfl neg:** `0x80000000 - 1 = 0x7FFFFFFF` (neg-pos=pos)
Stays LOW for all logical and shift operations.

---

### `flag_z` — Zero Flag
Starts **HIGH** (first test ADD 0+0 = 0) and toggles throughout:
- HIGH whenever result = `0x00000000`
- Key HIGH moments: ADD 0+0, ADD carry (`0xFFFF+1=0`),
  ADD ovfl neg, SUB equal, AND zero (`0xAAAA & 0x5555`),
  OR zeros, XOR same, NOT ones, SHL carry, SHR carry, DEFAULT
- Goes LOW whenever result is non-zero

---

### `op_a[31:0]` — Operand A
Changes with every test case feeding different input values into the ALU.
Key values visible on the waveform:

| Value | Test |
|---|---|
| `0x0000000A` (10) | ADD 10+20 |
| `0xFFFFFFFF` | ADD carry, XOR same, NOT ones |
| `0x00000000` | ADD 0+0 |
| `0x7FFFFFFF` | ADD overflow positive |
| `0x80000000` | ADD/SUB overflow negative, SHL carry, SHR logical, ASR neg |
| `0xFF00FF00` | AND mask |
| `0xAAAAAAAA` | AND zero, XOR diff |
| `0xF0F0F0F0` | OR ones |
| `0xABCD1234` | SHL by 0 |
| `0xFFFFFFF0` | ASR neg full |
| `0xDEADBEEF` | PASS value |

---

### `op_b[31:0]` — Operand B
Second operand, ignored for NOT and PASS operations.
Key values visible:

| Value | Test |
|---|---|
| `0x00000014` (20) | ADD 10+20 |
| `0x00000001` | ADD/SUB carry/overflow tests |
| `0x0F0F0F0F` | AND mask, OR ones |
| `0x55555555` | AND zero, XOR diff |
| `0x00000004` | SHL/SHR/ASR by 4 |
| `0x00000001` | SHL/SHR/ASR by 1 |
| `0xFFFFFFFF` | DEFAULT, PASS zero (op_b ignored) |

---

### `pass_count[31:0]`
Increments by 1 after every passing test.
- Starts at `0`
- Reaches `1` after ADD 10+20 passes
- Climbs steadily: `1 → 2 → 3 → ... → 1C` (28) → `1D` (29)
- Final value `0x1D` = **29 tests passed**

---

### `result[31:0]`
ALU output — changes immediately when inputs change (combinational logic).
Key result values visible on the waveform:

| Result | Operation |
|---|---|
| `0x0000001E` (30) | ADD 10+20 |
| `0x00000000` | ADD 0+0, ADD carry, ADD ovfl neg |
| `0x80000000` | ADD overflow positive |
| `0x00000014` (20) | SUB 30-10 |
| `0xFFFFFFFB` | SUB negative result |
| `0x7FFFFFFF` | SUB overflow negative |
| `0x0F000F00` | AND mask |
| `0xFFFFFFFF` | OR ones, XOR diff, NOT zeros |
| `0x00000000` | XOR same, NOT ones |
| `0x00000010` (16) | SHL 1 by 4 |
| `0xC0000000` | ASR negative |
| `0xDEADBEEF` | PASS value |
| `0x00000000` | DEFAULT opcode |

---

## Key Test Events Timeline

| Time (ps) | Test | op_a | op_b | Result | Flags |
|---|---|---|---|---|---|
| 0 – 5,000 | ADD 10+20 | 10 | 20 | 30 | N=0 Z=0 C=0 V=0 |
| 5,000 – 10,000 | ADD 0+0 | 0 | 0 | 0 | N=0 Z=1 C=0 V=0 |
| 10,000 – 15,000 | ADD carry | `0xFFFFFFFF` | 1 | 0 | N=0 Z=1 C=1 V=0 |
| 15,000 – 20,000 | ADD ovfl pos | `0x7FFFFFFF` | 1 | `0x80000000` | N=1 Z=0 C=0 V=1 |
| 20,000 – 25,000 | ADD ovfl neg | `0x80000000` | `0x80000000` | 0 | N=0 Z=1 C=1 V=1 |
| 25,000 – 30,000 | SUB 30-10 | 30 | 10 | 20 | N=0 Z=0 C=1 V=0 |
| 30,000 – 35,000 | SUB equal | 15 | 15 | 0 | N=0 Z=1 C=1 V=0 |
| 35,000 – 40,000 | SUB neg | 5 | 10 | `0xFFFFFFFB` | N=1 Z=0 C=0 V=0 |
| 40,000 – 45,000 | SUB ovfl neg | `0x80000000` | 1 | `0x7FFFFFFF` | N=0 Z=0 C=1 V=1 |
| 45,000 – 50,000 | AND mask | `0xFF00FF00` | `0x0F0F0F0F` | `0x0F000F00` | N=0 Z=0 C=0 V=0 |
| 50,000 – 55,000 | AND zero | `0xAAAAAAAA` | `0x55555555` | 0 | N=0 Z=1 C=0 V=0 |
| 55,000 – 65,000 | OR ones/zeros | — | — | `0xFFFFFFFF`/0 | varies |
| 65,000 – 75,000 | XOR same/diff | — | — | 0/`0xFFFFFFFF` | varies |
| 75,000 – 85,000 | NOT zeros/ones | — | — | `0xFFFFFFFF`/0 | varies |
| 85,000 – 105,000 | SHL tests | — | — | 16/0/`0xABCD1234` | varies |
| 105,000 – 120,000 | SHR tests | — | — | 1/0/`0x40000000` | varies |
| 120,000 – 135,000 | ASR tests | — | — | 4/`0xC0000000`/`0xFFFFFFFF` | N varies |
| 135,000 – 145,000 | PASS tests | — | — | `0xDEADBEEF`/0 | varies |
| 145,000 – 155,000 | DEFAULT | — | — | 0 | N=0 Z=1 C=0 V=0 |

---

## Verified Behaviors

| Behavior | Status |
|---|---|
| ADD produces correct sum with carry detection | ✅ Confirmed |
| ADD detects signed overflow (V flag) | ✅ Confirmed |
| SUB uses two's complement correctly | ✅ Confirmed |
| SUB detects borrow via carry flag | ✅ Confirmed |
| SUB detects signed overflow | ✅ Confirmed |
| AND, OR, XOR bitwise operations correct | ✅ Confirmed |
| NOT inverts all 32 bits | ✅ Confirmed |
| SHL fills zeros from right, carry = last bit shifted out | ✅ Confirmed |
| SHR fills zeros from left (logical — no sign extension) | ✅ Confirmed |
| ASR preserves sign bit (arithmetic right shift) | ✅ Confirmed |
| PASS passes op_a unchanged, op_b ignored | ✅ Confirmed |
| DEFAULT / unknown opcode outputs zero safely | ✅ Confirmed |
| N flag = result bit 31 | ✅ Confirmed |
| Z flag = result is exactly zero | ✅ Confirmed |
| C flag correct for ADD carry, SUB borrow, shift out | ✅ Confirmed |
| V flag only set on signed overflow | ✅ Confirmed |

---

## ALU Architecture

```
        ┌─────────────────────────────────────┐
op_a ──►│                                     │──► result[31:0]
        │         32-bit ALU                  │
op_b ──►│                                     │──► flag_n (result[31])
        │   alu_op selects operation:         │──► flag_z (result==0)
alu_op►│   0000 ADD   0001 SUB               │──► flag_c (carry/borrow)
        │   0010 AND   0011 OR                │──► flag_v (signed overflow)
        │   0100 XOR   0101 NOT               │
        │   0110 SHL   0111 SHR               │
        │   1000 ASR   1001 PASS              │
        │   others → result = 0               │
        └─────────────────────────────────────┘
```

---

## SHR vs ASR — Key Difference Visible in Waveform

| Operation | op_a | Shift | Result | Explanation |
|---|---|---|---|---|
| SHR (logical) | `0x80000000` | >> 1 | `0x40000000` | MSB filled with 0 |
| ASR (arithmetic) | `0x80000000` | >>> 1 | `0xC0000000` | MSB filled with 1 (sign preserved) |

This difference is clearly visible in the waveform at the SHR and ASR
test regions — the `flag_n` signal behaves differently for the same
input value depending on which shift operation is used.

---

*Department of Electronics and Communication Engineering*
*CMR Institute of Technology, Bengaluru*
*Project: ARM Cortex-M3 Inspired Processor — RTL Design*
