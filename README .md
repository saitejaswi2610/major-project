# Design and Analysis of an ARM Cortex-M3 Class Processor
### Using RTL, CMOS Logic, and 6T SRAM Bitcell Analog Layout

> **Report of Project Work Phase-1**  
> Bachelor of Engineering in Electronics and Communication Engineering  
> Academic Year 2025-26

---

## 🏫 Institution

**CMR Institute of Technology, Bengaluru – 560 037**  
Department of Electronics and Communication Engineering  
*(Accredited with A++ Grade by NAAC)*

**University:** Visvesvaraya Technological University, Belagavi

---

## 👥 Team

| USN | Name |
|---|---|
| 1CR23EC051 | Darshan Barma |
| 1CR23EC156 | Pragati Kumari |
| 1CR23EC190 | Sai Tejaswi P |
| 1CR23EC213 | Srijan Shivakumar Kakhandaki |

**Guide:** Dr. P Susheelkumar S, Asst. Professor, Dept. of ECE, CMRIT, Bengaluru  
**HOD:** Dr. Pappa M, Head of the Department, Dept. of ECE, CMRIT, Bengaluru

---

## 📌 Project Overview

This project focuses on the RTL design of a simplified ARM Cortex-M3 inspired processor, along with CMOS implementation of important blocks and a 6T SRAM bitcell design. Microcontrollers and embedded processors are widely used in modern electronic systems for automation, communication, and digital processing applications. With the growth of VLSI technology, there is a need for high-speed and low-power processor architectures.

---

## 🎯 Objectives

- Design and verify a simplified processor architecture using RTL and CMOS design techniques
- Develop a 32-bit processor RTL architecture using Verilog HDL
- Integrate ALU, Register File, GPIO, and Interrupt Handling
- Implement CMOS logic for critical processor blocks
- Design and analyze a 6T SRAM memory cell
- Evaluate VLSI parameters such as power, delay, and area

---

## 🗂️ Repository Structure

```
cortex-m3-rtl-processor/
│
├── README.md
│
├── rtl/
│   ├── alu.v                  # 32-bit ALU with NZCV flags
│   ├── register_file.v        # 16 x 32-bit register file
│   ├── program_counter.v      # PC with branch/IRQ/stall support
│   ├── instr_memory.v         # 256 x 32-bit instruction ROM
│   ├── instr_decoder.v        # Control signal decoder
│   ├── data_memory.v          # 256 x 32-bit data RAM
│   ├── gpio.v                 # 32-bit GPIO interface
│   ├── interrupt_ctrl.v       # Edge-triggered interrupt controller
│   ├── pipeline_regs.v        # IF/ID and ID/EX pipeline registers
│   └── cortex_m3_top.v        # Top-level integration
│
└── tb/
    └── tb_cortex_m3.v         # Full system testbench
```

---

## 🔧 Module Descriptions

### `alu.v` — Arithmetic Logic Unit
32-bit ALU supporting 10 operations with full NZCV flag generation.

| Opcode | Operation | Description |
|---|---|---|
| `4'b0000` | ADD | Addition with carry and overflow detection |
| `4'b0001` | SUB | Subtraction via two's complement |
| `4'b0010` | AND | Bitwise AND |
| `4'b0011` | OR  | Bitwise OR |
| `4'b0100` | XOR | Bitwise XOR |
| `4'b0101` | NOT | Bitwise invert (op_b ignored) |
| `4'b0110` | SHL | Logical shift left |
| `4'b0111` | SHR | Logical shift right |
| `4'b1000` | ASR | Arithmetic shift right (sign preserved) |
| `4'b1001` | PASS | Pass op_a through (load immediate) |

**Flags:** N (Negative), Z (Zero), C (Carry), V (Overflow)

---

### `register_file.v` — Register File
- 16 × 32-bit general-purpose registers
- Dual asynchronous read ports
- One synchronous write port
- R0 hardwired to zero

---

### `program_counter.v` — Program Counter
- 32-bit PC with synchronous reset to `0x00000000`
- Supports stall (hold), branch/jump load, and sequential increment (+4)
- Priority: IRQ > Jump > Branch > Sequential

---

### `instr_memory.v` — Instruction Memory
- 256 × 32-bit word-aligned ROM
- Pre-loaded test program with main program and ISR
- Instruction format: `{opcode[31:28], rd[27:24], rs1[23:20], rs2[19:16], imm[15:0]}`

| Opcode | Instruction | Operation |
|---|---|---|
| `4'h0` | LDI rd, imm | Load immediate |
| `4'h1` | ADD rd, rs1, rs2 | Addition |
| `4'h2` | SUB rd, rs1, rs2 | Subtraction |
| `4'h3` | AND rd, rs1, rs2 | Bitwise AND |
| `4'h4` | OR rd, rs1, rs2 | Bitwise OR |
| `4'h5` | XOR rd, rs1, rs2 | Bitwise XOR |
| `4'h6` | STR rs1, rs2 | Store to memory |
| `4'h7` | LDR rd, rs2 | Load from memory |
| `4'h8` | JMP imm | Unconditional jump |
| `4'h9` | BEQ rs1, rs2, imm | Branch if equal |
| `4'hA` | GPIO rs1 | Drive GPIO output |
| `4'hB` | RTI | Return from interrupt |
| `4'hF` | NOP | No operation |

---

### `instr_decoder.v` — Instruction Decoder
- Pure combinational logic
- Decodes opcode into all datapath control signals
- Safe defaults on all outputs to prevent latches

---

### `data_memory.v` — Data Memory
- 256 × 32-bit synchronous read/write RAM
- Word-aligned access only
- Separate read enable and write enable

---

### `gpio.v` — GPIO Interface
- 32-bit output register latched on write enable
- 32-bit input sampled every clock cycle
- Connects processor to external peripherals

---

### `interrupt_ctrl.v` — Interrupt Controller
- Rising-edge triggered external interrupt detection
- Global interrupt enable control
- Saves return address at time of interrupt
- IRQ acknowledgement and RTI support
- ISR base address: `0x00000040`

---

### `pipeline_regs.v` — Pipeline Registers
Two pipeline stage buffers:
- **IF/ID Register** — buffers PC and instruction between Fetch and Decode
- **ID/EX Register** — buffers all control signals and operands between Decode and Execute
- Both support flush (inserts NOP) and stall (holds value)

---

### `cortex_m3_top.v` — Top-Level Processor

**Pipeline stages:**
```
IF → IF/ID → ID → ID/EX → EX → MEM → WB
```

**Features:**
- EX-to-EX forwarding (eliminates most RAW stalls)
- Load-use hazard detection (inserts one bubble)
- Branch resolution in EX stage
- IRQ has highest PC-mux priority
- GPIO and data memory in MEM stage
- Write-back to register file

---

## 🖥️ Software Tools Used

| Tool | Purpose |
|---|---|
| Verilog HDL | RTL design and processor module implementation |
| Xilinx Vivado / ModelSim | Functional verification and waveform analysis |
| Cadence Virtuoso | CMOS schematic design, layout, and SRAM implementation |
| EDA Playground | Online simulation and verification |

---

## ▶️ How to Simulate on EDA Playground

1. Go to [edaplayground.com](https://edaplayground.com)
2. Select **Icarus Verilog 12.0** as simulator
3. Paste all `rtl/` files into the **Design pane** (in order, `cortex_m3_top.v` last)
4. Paste `tb/tb_cortex_m3.v` into the **Testbench pane**
5. Tick **"Open EPWave after run"**
6. Click **Run**

**Recommended EPWave signals to observe:**

| Signal | What it shows |
|---|---|
| `clk` | System clock |
| `dbg_pc` | PC stepping through instructions |
| `dbg_alu_result` | ALU output each cycle |
| `gpio_out` | Changes to `0x1E` on GPIO instr, `0xFF` during ISR |
| `ext_irq` | Interrupt pulse |
| `reset` | Reset period |

---

## 📊 Results Summary

The processor was verified through simulation confirming:

- ✅ Successful instruction execution (LDI, ADD, SUB, AND, OR, GPIO, STR, LDR, JMP)
- ✅ Correct ALU operation with proper NZCV flag generation
- ✅ GPIO output driven correctly (`0x1E` = 30 during normal execution)
- ✅ External interrupt detected within one clock cycle
- ✅ ISR executed correctly (GPIO driven to `0xFF` during ISR)
- ✅ RTI returns to main program flow
- ✅ Pipeline registers and forwarding working correctly
- ✅ Load-use hazard detection and bubble insertion working

**ALU Testbench: 29/29 tests PASSED**

---

## 🔄 Data Flow

```
Testbench Inputs          Instruction Memory         Processor Registers
─────────────────         ──────────────────         ───────────────────
reset = 1       ───►  PC frozen at 0x00
reset = 0       ───►  mem[0]: LDI R1, 10   ────►    R1 = 10
                      mem[1]: LDI R2, 20   ────►    R2 = 20
                      mem[2]: ADD R3,R1,R2 ────►    R3 = 30
                      mem[3]: SUB R4,R2,R1 ────►    R4 = 10
                      mem[6]: GPIO R3      ────►    gpio_out = 0x1E
irq_enable = 1  ───►  Interrupts armed
ext_irq = 1     ───►  PC jumps to 0x40
                      mem[16]: LDI R8,0xFF ────►    R8 = 255
                      mem[17]: GPIO R8     ────►    gpio_out = 0xFF
                      mem[18]: RTI         ────►    PC returns to main
```

---

## 📋 Applications

- FPGA-based embedded systems
- Real-time digital control applications
- Educational processor design laboratories
- VLSI and RTL design research
- Low-power digital processing systems
- Industrial automation controllers
- Digital signal processing applications

---

## 🔮 Future Scope

- Pipelined processor architecture enhancement
- Advanced instruction set implementation
- Cache memory integration
- UART, SPI, and I2C communication interfaces
- Power optimization techniques
- Multi-core processor architecture
- AI-assisted embedded processing systems
- FPGA hardware prototyping and ASIC implementation
- Advanced SRAM optimization techniques
- Low-power CMOS design methodologies

---

## 📚 References

1. M. Morris Mano and Michael D. Ciletti, *Digital Design*, 5th Edition, Pearson Education, 2013.
2. Stephen Brown and Zvonko Vranesic, *Fundamentals of Digital Logic with Verilog Design*, McGraw-Hill Education, 2014.
3. Jan M. Rabaey, Anantha Chandrakasan, and Borivoje Nikolic, *Digital Integrated Circuits: A Design Perspective*, 2nd Edition, Pearson Education, 2009.
4. Neil H. E. Weste and David Harris, *CMOS VLSI Design: A Circuits and Systems Perspective*, 4th Edition, Pearson Education, 2011.
5. Samir Palnitkar, *Verilog HDL: A Guide to Digital Design and Synthesis*, 2nd Edition, Pearson Education, 2003.
6. ARM Ltd., *ARM Cortex-M3 Technical Reference Manual*, ARM Documentation, 2023.
7. Sung-Mo Kang and Yusuf Leblebici, *CMOS Digital Integrated Circuits: Analysis and Design*, McGraw-Hill Education, 2003.
8. IEEE, "Low Power CMOS Design Techniques for Embedded Processors," *IEEE Transactions on VLSI Systems*, vol. 28, no. 5, pp. 1102–1112, 2020.
9. IEEE, "RTL Design and Verification of Embedded Processor Architectures," *IEEE International Conference on VLSI Design*, 2021.
10. Springer, "Design and Analysis of 6T SRAM Cell for Low Power Applications," *Journal of Semiconductor Technology and Science*, vol. 19, no. 4, pp. 421–430, 2022.

---

*Department of Electronics and Communication Engineering — CMR Institute of Technology, Bengaluru*
