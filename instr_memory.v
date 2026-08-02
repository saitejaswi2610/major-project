// =============================================================================
// Module  : instr_memory
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Synchronous read instruction memory (ROM).
//   - 256 x 32-bit words (1 KB).
//   - Address is word-aligned; byte address bits [1:0] are ignored.
//   - Pre-loaded with a simple test program in initial block (simulation only).
//
// Instruction encoding (32-bit fixed width):
//   [31:28] opcode
//   [27:24] dest register (rd)
//   [23:20] source register 1 (rs1)
//   [19:16] source register 2 (rs2)
//   [15: 0] immediate value
//
// Opcodes:
//   4'h0  LDI  rd, imm        — load immediate into rd
//   4'h1  ADD  rd, rs1, rs2   — rd = rs1 + rs2
//   4'h2  SUB  rd, rs1, rs2   — rd = rs1 - rs2
//   4'h3  AND  rd, rs1, rs2   — rd = rs1 & rs2
//   4'h4  OR   rd, rs1, rs2   — rd = rs1 | rs2
//   4'h5  XOR  rd, rs1, rs2   — rd = rs1 ^ rs2
//   4'h6  STR  rs1, rs2       — mem[rs2] = rs1  (store)
//   4'h7  LDR  rd,  rs2       — rd = mem[rs2]   (load)
//   4'h8  JMP  imm            — pc = imm
//   4'h9  BEQ  rs1, rs2, imm  — branch if rs1==rs2
//   4'hA  GPIO rs1            — gpio_out = rs1
//   4'hB  RTI                 — return from interrupt
//   4'hF  NOP
// =============================================================================

module instr_memory #(
    parameter MEM_DEPTH = 256
) (
    input  wire        clk,
    input  wire [31:0] addr,       // Byte address (word-aligned)
    output reg  [31:0] instr       // Fetched instruction
);

    reg [31:0] mem [0:MEM_DEPTH-1];

    // -------------------------------------------------------------------------
    // Test program (simulation only)
    // -------------------------------------------------------------------------
    integer i;
    initial begin
        // Zero-init all locations
        for (i = 0; i < MEM_DEPTH; i = i + 1)
            mem[i] = 32'hF000_0000; // NOP

        // --- Main program (starts at 0x00) ---
        // LDI  R1, 10       → R1 = 10
        mem[0]  = {4'h0, 4'd1, 4'd0, 4'd0, 16'd10};
        // LDI  R2, 20       → R2 = 20
        mem[1]  = {4'h0, 4'd2, 4'd0, 4'd0, 16'd20};
        // ADD  R3, R1, R2   → R3 = 30
        mem[2]  = {4'h1, 4'd3, 4'd1, 4'd2, 16'd0};
        // SUB  R4, R2, R1   → R4 = 10
        mem[3]  = {4'h2, 4'd4, 4'd2, 4'd1, 16'd0};
        // AND  R5, R3, R4   → R5 = 10 & 30
        mem[4]  = {4'h3, 4'd5, 4'd3, 4'd4, 16'd0};
        // OR   R6, R3, R4
        mem[5]  = {4'h4, 4'd6, 4'd3, 4'd4, 16'd0};
        // GPIO R3            → output R3 on GPIO
        mem[6]  = {4'hA, 4'd0, 4'd3, 4'd0, 16'd0};
        // STR  R3, R1        → mem[R1] = R3
        mem[7]  = {4'h6, 4'd0, 4'd3, 4'd1, 16'd0};
        // LDR  R7, R1        → R7 = mem[R1]
        mem[8]  = {4'h7, 4'd7, 4'd0, 4'd1, 16'd0};
        // JMP  0             → loop forever (halt)
        mem[9]  = {4'h8, 4'd0, 4'd0, 4'd0, 16'd9};

        // --- ISR (starts at word address 16 = byte 0x40) ---
        // LDI  R8, 0xFF      → flag ISR entry
        mem[16] = {4'h0, 4'd8, 4'd0, 4'd0, 16'hFF};
        // GPIO R8            → drive 0xFF on GPIO during ISR
        mem[17] = {4'hA, 4'd0, 4'd8, 4'd0, 16'd0};
        // RTI                → return from interrupt
        mem[18] = {4'hB, 4'd0, 4'd0, 4'd0, 16'd0};
    end

    // Synchronous read
    always @(posedge clk) begin
        instr <= mem[addr[31:2]]; // Word-align: drop byte address bits [1:0]
    end

endmodule
