// =============================================================================
// Module  : instr_decoder
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Decodes a 32-bit instruction and produces all control signals for the
//   datapath.  Pure combinational logic — no state.
//
// Instruction format: {opcode[31:28], rd[27:24], rs1[23:20], rs2[19:16], imm[15:0]}
// =============================================================================

module instr_decoder (
    input  wire [31:0] instr,       // Raw instruction word from IF/ID register
    // Decoded fields
    output wire [ 3:0] opcode,      // Raw opcode
    output wire [ 3:0] rd,          // Destination register
    output wire [ 3:0] rs1,         // Source register 1
    output wire [ 3:0] rs2,         // Source register 2
    output wire [15:0] imm,         // 16-bit immediate
    output wire [31:0] imm_ext,     // Sign-extended 32-bit immediate
    // Control signals
    output reg  [ 3:0] alu_op,      // ALU operation select
    output reg         alu_src,     // 0=use rs2 data, 1=use imm_ext as op_b
    output reg         reg_write,   // Enable write to register file
    output reg         mem_read,    // Enable data memory read
    output reg         mem_write,   // Enable data memory write
    output reg         mem_to_reg,  // 0=ALU result→rd, 1=mem data→rd
    output reg         branch,      // Instruction is a conditional branch
    output reg         jump,        // Instruction is an unconditional jump
    output reg         gpio_write,  // Drive GPIO output
    output reg         rti,         // Return from interrupt
    output reg         is_nop       // NOP — no side effects
);

    // -------------------------------------------------------------------------
    // Bit-field extraction
    // -------------------------------------------------------------------------
    assign opcode  = instr[31:28];
    assign rd      = instr[27:24];
    assign rs1     = instr[23:20];
    assign rs2     = instr[19:16];
    assign imm     = instr[15:0];

    // Sign-extend 16-bit immediate to 32 bits
    assign imm_ext = {{16{imm[15]}}, imm};

    // -------------------------------------------------------------------------
    // Control logic
    // -------------------------------------------------------------------------
    always @(*) begin
        // Safe defaults — no side effects
        alu_op     = 4'b1001; // PASS
        alu_src    = 1'b0;
        reg_write  = 1'b0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 1'b0;
        branch     = 1'b0;
        jump       = 1'b0;
        gpio_write = 1'b0;
        rti        = 1'b0;
        is_nop     = 1'b0;

        case (opcode)
            4'h0: begin // LDI  rd, imm  (load immediate)
                alu_op    = 4'b1001; // PASS imm through ALU
                alu_src   = 1'b1;    // op_b = imm_ext
                reg_write = 1'b1;
            end

            4'h1: begin // ADD  rd, rs1, rs2
                alu_op    = 4'b0000;
                reg_write = 1'b1;
            end

            4'h2: begin // SUB  rd, rs1, rs2
                alu_op    = 4'b0001;
                reg_write = 1'b1;
            end

            4'h3: begin // AND  rd, rs1, rs2
                alu_op    = 4'b0010;
                reg_write = 1'b1;
            end

            4'h4: begin // OR   rd, rs1, rs2
                alu_op    = 4'b0011;
                reg_write = 1'b1;
            end

            4'h5: begin // XOR  rd, rs1, rs2
                alu_op    = 4'b0100;
                reg_write = 1'b1;
            end

            4'h6: begin // STR  rs1, rs2  — mem[rs2] = rs1
                alu_op    = 4'b1001; // Pass rs2 (address) through ALU
                mem_write = 1'b1;
            end

            4'h7: begin // LDR  rd, rs2  — rd = mem[rs2]
                alu_op    = 4'b1001;
                mem_read  = 1'b1;
                mem_to_reg = 1'b1;
                reg_write = 1'b1;
            end

            4'h8: begin // JMP  imm — unconditional jump
                alu_src = 1'b1;     // target = imm_ext
                jump    = 1'b1;
            end

            4'h9: begin // BEQ  rs1, rs2, imm — branch if equal
                alu_op  = 4'b0001; // SUB to test equality (Z flag)
                alu_src = 1'b0;
                branch  = 1'b1;
            end

            4'hA: begin // GPIO rs1 — drive GPIO output
                gpio_write = 1'b1;
            end

            4'hB: begin // RTI — return from interrupt
                rti = 1'b1;
            end

            4'hF: begin // NOP
                is_nop = 1'b1;
            end

            default: begin
                is_nop = 1'b1;
            end
        endcase
    end

endmodule
