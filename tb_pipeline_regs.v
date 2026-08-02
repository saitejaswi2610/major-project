`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_pipeline_regs
// Module    : if_id_reg, id_ex_reg
// Tests     : Reset, Normal latch, Flush to NOP, Stall (hold),
//             Flush clears all control signals
// =============================================================================

module tb_pipeline_regs;

    reg clk, reset;

    // =========================================================================
    // IF/ID Register
    // =========================================================================
    reg         if_id_flush, if_id_stall;
    reg  [31:0] if_pc_in, if_instr_in;
    wire [31:0] if_pc_out, if_instr_out;

    if_id_reg u_if_id (
        .clk(clk), .reset(reset),
        .flush(if_id_flush), .stall(if_id_stall),
        .pc_in(if_pc_in), .instr_in(if_instr_in),
        .pc_out(if_pc_out), .instr_out(if_instr_out)
    );

    // =========================================================================
    // ID/EX Register
    // =========================================================================
    reg  [ 3:0] alu_op_in;
    reg         alu_src_in, reg_write_in, mem_read_in, mem_write_in;
    reg         mem_to_reg_in, branch_in, jump_in, gpio_write_in, rti_in;
    reg  [31:0] pc_in, op1_in, op2_in, imm_ext_in;
    reg  [ 3:0] rd_in, rs1_in, rs2_in;
    reg         id_ex_flush;

    wire [ 3:0] alu_op_out;
    wire        alu_src_out, reg_write_out, mem_read_out, mem_write_out;
    wire        mem_to_reg_out, branch_out, jump_out, gpio_write_out, rti_out;
    wire [31:0] pc_out, op1_out, op2_out, imm_ext_out;
    wire [ 3:0] rd_out, rs1_out, rs2_out;

    id_ex_reg u_id_ex (
        .clk(clk), .reset(reset), .flush(id_ex_flush),
        .alu_op_in(alu_op_in), .alu_src_in(alu_src_in),
        .reg_write_in(reg_write_in), .mem_read_in(mem_read_in),
        .mem_write_in(mem_write_in), .mem_to_reg_in(mem_to_reg_in),
        .branch_in(branch_in), .jump_in(jump_in),
        .gpio_write_in(gpio_write_in), .rti_in(rti_in),
        .pc_in(pc_in), .op1_in(op1_in), .op2_in(op2_in),
        .imm_ext_in(imm_ext_in), .rd_in(rd_in),
        .rs1_in(rs1_in), .rs2_in(rs2_in),
        .alu_op_out(alu_op_out), .alu_src_out(alu_src_out),
        .reg_write_out(reg_write_out), .mem_read_out(mem_read_out),
        .mem_write_out(mem_write_out), .mem_to_reg_out(mem_to_reg_out),
        .branch_out(branch_out), .jump_out(jump_out),
        .gpio_write_out(gpio_write_out), .rti_out(rti_out),
        .pc_out(pc_out), .op1_out(op1_out), .op2_out(op2_out),
        .imm_ext_out(imm_ext_out), .rd_out(rd_out),
        .rs1_out(rs1_out), .rs2_out(rs2_out)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task check32;
        input [64*8-1:0] name;
        input [31:0] got, exp;
        begin
            if (got === exp) begin
                $display("PASS | %0s | val=%h", name, got);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%h | exp=%h", name, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check1;
        input [64*8-1:0] name;
        input got, exp;
        begin
            if (got === exp) begin
                $display("PASS | %0s | val=%b", name, got);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%b | exp=%b", name, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_pipeline_regs);
        pass_count=0; fail_count=0;

        // Defaults
        reset=1;
        if_id_flush=0; if_id_stall=0;
        if_pc_in=0; if_instr_in=0;
        id_ex_flush=0;
        alu_op_in=0; alu_src_in=0; reg_write_in=0;
        mem_read_in=0; mem_write_in=0; mem_to_reg_in=0;
        branch_in=0; jump_in=0; gpio_write_in=0; rti_in=0;
        pc_in=0; op1_in=0; op2_in=0; imm_ext_in=0;
        rd_in=0; rs1_in=0; rs2_in=0;

        @(posedge clk); #1;
        $display("---- IF/ID Reset ----");
        check32("IF/ID reset pc_out",    if_pc_out,   32'h0);
        check32("IF/ID reset instr_out", if_instr_out,32'hF000_0000); // NOP
        reset=0;

        // ---- IF/ID Normal latch ----
        $display("---- IF/ID Normal Latch ----");
        if_pc_in=32'h0000_0008; if_instr_in=32'h1_3_1_2_0000;
        @(posedge clk); #1;
        check32("IF/ID pc_out",    if_pc_out,    32'h0000_0008);
        check32("IF/ID instr_out", if_instr_out, 32'h1_3_1_2_0000);

        // ---- IF/ID Stall: values hold ----
        $display("---- IF/ID Stall ----");
        if_id_stall=1;
        if_pc_in=32'hDEADBEEF; if_instr_in=32'hFFFFFFFF;
        @(posedge clk); #1;
        check32("IF/ID stall pc hold",    if_pc_out,    32'h0000_0008);
        check32("IF/ID stall instr hold", if_instr_out, 32'h1_3_1_2_0000);
        if_id_stall=0;

        // ---- IF/ID Flush: outputs become NOP ----
        $display("---- IF/ID Flush ----");
        if_id_flush=1;
        if_pc_in=32'h00000040; if_instr_in=32'hAAAAAAAA;
        @(posedge clk); #1;
        if_id_flush=0;
        check32("IF/ID flush pc=0",         if_pc_out,    32'h0);
        check32("IF/ID flush instr=NOP",    if_instr_out, 32'hF000_0000);

        // ---- ID/EX Normal latch ----
        $display("---- ID/EX Normal Latch ----");
        alu_op_in=4'b0000; alu_src_in=0; reg_write_in=1;
        mem_read_in=0; mem_write_in=0; mem_to_reg_in=0;
        branch_in=0; jump_in=0; gpio_write_in=0; rti_in=0;
        pc_in=32'h8; op1_in=32'd10; op2_in=32'd20;
        imm_ext_in=32'd0; rd_in=4'd3; rs1_in=4'd1; rs2_in=4'd2;
        @(posedge clk); #1;
        check32("ID/EX op1_out", op1_out, 32'd10);
        check32("ID/EX op2_out", op2_out, 32'd20);
        check32("ID/EX pc_out",  pc_out,  32'h8);
        check1("ID/EX reg_write_out", reg_write_out, 1'b1);
        check1("ID/EX alu_src_out",   alu_src_out,   1'b0);

        // ---- ID/EX Flush: all control signals cleared ----
        $display("---- ID/EX Flush ----");
        id_ex_flush=1;
        @(posedge clk); #1;
        id_ex_flush=0;
        check1("ID/EX flush reg_write=0",  reg_write_out,  1'b0);
        check1("ID/EX flush mem_read=0",   mem_read_out,   1'b0);
        check1("ID/EX flush mem_write=0",  mem_write_out,  1'b0);
        check1("ID/EX flush branch=0",     branch_out,     1'b0);
        check1("ID/EX flush jump=0",       jump_out,       1'b0);
        check1("ID/EX flush gpio=0",       gpio_write_out, 1'b0);
        check1("ID/EX flush rti=0",        rti_out,        1'b0);
        check32("ID/EX flush op1=0",       op1_out, 32'h0);
        check32("ID/EX flush op2=0",       op2_out, 32'h0);

        // ---- ID/EX Reset ----
        $display("---- ID/EX Reset ----");
        reg_write_in=1; jump_in=1; branch_in=1;
        reset=1; @(posedge clk); #1; reset=0;
        check1("ID/EX reset reg_write=0", reg_write_out, 1'b0);
        check1("ID/EX reset jump=0",      jump_out,      1'b0);
        check1("ID/EX reset branch=0",    branch_out,    1'b0);

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
