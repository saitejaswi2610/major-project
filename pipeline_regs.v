// =============================================================================
// Module  : if_id_reg
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Pipeline register between Instruction Fetch (IF) and Instruction Decode (ID).
//   Flushes to NOP (opcode=0xF) on reset, branch-taken, or IRQ.
// =============================================================================

module if_id_reg (
    input  wire        clk,
    input  wire        reset,
    input  wire        flush,       // Flush to NOP (branch taken / IRQ)
    input  wire        stall,       // Hold current value
    input  wire [31:0] pc_in,
    input  wire [31:0] instr_in,
    output reg  [31:0] pc_out,
    output reg  [31:0] instr_out
);

    localparam NOP_INSTR = 32'hF000_0000;

    always @(posedge clk) begin
        if (reset || flush) begin
            pc_out    <= 32'b0;
            instr_out <= NOP_INSTR;
        end else if (!stall) begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
        end
        // stall: hold current values implicitly
    end

endmodule


// =============================================================================
// Module  : id_ex_reg
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Pipeline register between Instruction Decode (ID) and Execute (EX).
//   Carries decoded control signals and operand values into the execute stage.
// =============================================================================

module id_ex_reg (
    input  wire        clk,
    input  wire        reset,
    input  wire        flush,
    // Control inputs
    input  wire [ 3:0] alu_op_in,
    input  wire        alu_src_in,
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        mem_to_reg_in,
    input  wire        branch_in,
    input  wire        jump_in,
    input  wire        gpio_write_in,
    input  wire        rti_in,
    // Data inputs
    input  wire [31:0] pc_in,
    input  wire [31:0] op1_in,
    input  wire [31:0] op2_in,
    input  wire [31:0] imm_ext_in,
    input  wire [ 3:0] rd_in,
    input  wire [ 3:0] rs1_in,
    input  wire [ 3:0] rs2_in,
    // Control outputs
    output reg  [ 3:0] alu_op_out,
    output reg         alu_src_out,
    output reg         reg_write_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         mem_to_reg_out,
    output reg         branch_out,
    output reg         jump_out,
    output reg         gpio_write_out,
    output reg         rti_out,
    // Data outputs
    output reg  [31:0] pc_out,
    output reg  [31:0] op1_out,
    output reg  [31:0] op2_out,
    output reg  [31:0] imm_ext_out,
    output reg  [ 3:0] rd_out,
    output reg  [ 3:0] rs1_out,
    output reg  [ 3:0] rs2_out
);

    always @(posedge clk) begin
        if (reset || flush) begin
            alu_op_out     <= 4'b1001;
            alu_src_out    <= 1'b0;
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            mem_to_reg_out <= 1'b0;
            branch_out     <= 1'b0;
            jump_out       <= 1'b0;
            gpio_write_out <= 1'b0;
            rti_out        <= 1'b0;
            pc_out         <= 32'b0;
            op1_out        <= 32'b0;
            op2_out        <= 32'b0;
            imm_ext_out    <= 32'b0;
            rd_out         <= 4'b0;
            rs1_out        <= 4'b0;
            rs2_out        <= 4'b0;
        end else begin
            alu_op_out     <= alu_op_in;
            alu_src_out    <= alu_src_in;
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            mem_to_reg_out <= mem_to_reg_in;
            branch_out     <= branch_in;
            jump_out       <= jump_in;
            gpio_write_out <= gpio_write_in;
            rti_out        <= rti_in;
            pc_out         <= pc_in;
            op1_out        <= op1_in;
            op2_out        <= op2_in;
            imm_ext_out    <= imm_ext_in;
            rd_out         <= rd_in;
            rs1_out        <= rs1_in;
            rs2_out        <= rs2_in;
        end
    end

endmodule
