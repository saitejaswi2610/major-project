<img width="1321" height="287" alt="image" src="https://github.com/user-attachments/assets/852aff93-25c0-4a86-98ec-c8a00b74cab0" />

Waveform Description — Register File Testbench
Overview

This simulation waveform shows the complete verification of the register_file module. All 15 test cases pass with fail_count = 0 and pass_count incrementing correctly throughout the simulation.

Signal-by-Signal Explanation

clk — System clock running at 10ns period (100 MHz). All register operations are synchronized to the rising edge.

fail_count[31:0] — Stays at 0 throughout the entire simulation confirming every test passed.

pass_count[31:0] — Increments from 0 upward after each successful check. Reaches 2 early and continues climbing as tests complete, confirming all checks pass sequentially.

rd[3:0] — Destination register address for write operations. Cycles through 1 → 2 → 0 → 3 → 4 → 5 → 1 as different registers are written during each test case.

rd_data1[31:0] — Read port A output. Key transitions:

Starts at 0 during reset
Shows aabb_ccdd after writing 0xAABBCCDD to R1
Shows 0 when R0 is read (hardwired zero test)
Shows 12c (decimal 300) after writing R5
Shows ffff_ffff after overwriting R1
Returns to 0 after final reset

rd_data2[31:0] — Read port B output. Key transitions:

Shows 1234_5678 after writing R2
Shows 0 during R0 hardwired zero test
Shows c8 (decimal 200) after writing R4
Returns to 0 after final reset

reset — Active high at the start for one cycle to clear all registers, then goes low to allow normal operation. Goes high again near the end to verify reset clears all registers.

rs1[3:0] — Read port A address. Changes through 0 → 1 → 0 → 5 → 1 as different registers are read during tests.

rs2[3:0] — Read port B address. Changes through 0 → 2 → 0 → 4 → 2 tracking different registers being read on port B.

we — Write enable signal. Pulses high during each write operation and returns low for read-only tests. Goes low during the R0 write test to confirm R0 ignores writes.

wr_data[31:0] — Data being written to the register file. Shows the sequence of test values:

aabb_ccdd → written to R1
1234_5678 → written to R2
dead_beef → attempted write to R0 (discarded)
64 (100 decimal) → written to R3
c8 (200 decimal) → written to R4
12c (300 decimal) → written to R5
ffff_ffff → overwrites R1
Key Test Events on the Waveform
Time Region	Test Being Performed
0 – 5,000ps	Reset — all registers cleared to 0
5,000 – 15,000ps	Write R1 = 0xAABBCCDD, read back on port A
15,000 – 25,000ps	Write R2 = 0x12345678, read back on port B
25,000 – 35,000ps	Dual port read — R1 on port A and R2 on port B simultaneously
35,000 – 40,000ps	Write to R0 attempted — rd_data1 stays 0 (hardwired zero confirmed)
40,000 – 60,000ps	Write R3=100, R4=200, R5=300 — verified on both ports
60,000 – 70,000ps	Overwrite R1 with 0xFFFFFFFF — old value replaced
70,000 – 87,000ps	Final reset — all outputs return to 0
