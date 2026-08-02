`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_instr_decoder
// Module    : instr_decoder
// Tests     : Every opcode — checks all control signals and field extraction
// =============================================================================

module tb_instr_decoder;

    reg  [31:0] instr;
    wire [ 3:0] opcode, rd, rs1, rs2;
    wire [15:0] imm;
    wire [31:0] imm_ext;
    wire [ 3:0] alu_op;
    wire        alu_src, reg_write, mem_read, mem_write;
    wire        mem_to_reg, branch, jump, gpio_write, rti, is_nop;

    // DUT
    instr_decoder uut (
        .instr(instr),
        .opcode(opcode), .rd(rd), .rs1(rs1), .rs2(rs2),
        .imm(imm), .imm_ext(imm_ext),
        .alu_op(alu_op), .alu_src(alu_src),
        .reg_write(reg_write), .mem_read(mem_read),
        .mem_write(mem_write), .mem_to_reg(mem_to_reg),
        .branch(branch), .jump(jump),
        .gpio_write(gpio_write), .rti(rti), .is_nop(is_nop)
    );

    integer pass_count, fail_count;

    task check_signals;
        input [64*8-1:0] name;
        input [3:0] exp_alu_op;
        input       exp_alu_src, exp_reg_write, exp_mem_read;
        input       exp_mem_write, exp_mem_to_reg;
        input       exp_branch, exp_jump, exp_gpio, exp_rti, exp_nop;
        begin
            #2;
            if (alu_op===exp_alu_op && alu_src===exp_alu_src &&
                reg_write===exp_reg_write && mem_read===exp_mem_read &&
                mem_write===exp_mem_write && mem_to_reg===exp_mem_to_reg &&
                branch===exp_branch && jump===exp_jump &&
                gpio_write===exp_gpio && rti===exp_rti && is_nop===exp_nop)
            begin
                $display("PASS | %0s", name);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s", name);
                $display("      alu_op=%b(exp %b) src=%b rw=%b mr=%b mw=%b m2r=%b br=%b jmp=%b gpio=%b rti=%b nop=%b",
                    alu_op,exp_alu_op, alu_src,reg_write,mem_read,
                    mem_write,mem_to_reg,branch,jump,gpio_write,rti,is_nop);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_fields;
        input [64*8-1:0] name;
        input [3:0]  exp_op, exp_rd, exp_rs1, exp_rs2;
        input [15:0] exp_imm;
        input [31:0] exp_imm_ext;
        begin
            #2;
            if (opcode===exp_op && rd===exp_rd && rs1===exp_rs1 &&
                rs2===exp_rs2 && imm===exp_imm && imm_ext===exp_imm_ext) begin
                $display("PASS | %0s fields | op=%h rd=%0d rs1=%0d rs2=%0d imm=%h imm_ext=%h",
                    name, opcode, rd, rs1, rs2, imm, imm_ext);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s fields | op=%h rd=%0d rs1=%0d rs2=%0d imm=%h imm_ext=%h",
                    name, opcode, rd, rs1, rs2, imm, imm_ext);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_instr_decoder);
        pass_count=0; fail_count=0;

        $display("---- Field Extraction ----");
        // LDI R1, 10 = {4'h0, 4'd1, 4'd0, 4'd0, 16'd10}
        instr = {4'h0, 4'd1, 4'd0, 4'd0, 16'd10};
        check_fields("LDI R1,10", 4'h0, 4'd1, 4'd0, 4'd0, 16'd10, 32'd10);

        // ADD R3, R1, R2 = {4'h1, 4'd3, 4'd1, 4'd2, 16'd0}
        instr = {4'h1, 4'd3, 4'd1, 4'd2, 16'd0};
        check_fields("ADD R3,R1,R2", 4'h1, 4'd3, 4'd1, 4'd2, 16'd0, 32'd0);

        // Sign extension: negative immediate
        instr = {4'h0, 4'd1, 4'd0, 4'd0, 16'hFF00};
        check_fields("LDI neg imm", 4'h0, 4'd1, 4'd0, 4'd0, 16'hFF00, 32'hFFFFFF00);

        $display("---- Control Signals ----");
        //                                   alu_op  src rw  mr  mw  m2r br  jmp gpio rti nop
        instr={4'h0,4'd1,4'd0,4'd0,16'd10}; check_signals("LDI",  4'b1001,1,1, 0,0,0,  0,0,0,0,0);
        instr={4'h1,4'd3,4'd1,4'd2,16'd0};  check_signals("ADD",  4'b0000,0,1, 0,0,0,  0,0,0,0,0);
        instr={4'h2,4'd4,4'd2,4'd1,16'd0};  check_signals("SUB",  4'b0001,0,1, 0,0,0,  0,0,0,0,0);
        instr={4'h3,4'd5,4'd3,4'd4,16'd0};  check_signals("AND",  4'b0010,0,1, 0,0,0,  0,0,0,0,0);
        instr={4'h4,4'd6,4'd3,4'd4,16'd0};  check_signals("OR",   4'b0011,0,1, 0,0,0,  0,0,0,0,0);
        instr={4'h5,4'd7,4'd3,4'd4,16'd0};  check_signals("XOR",  4'b0100,0,1, 0,0,0,  0,0,0,0,0);
        instr={4'h6,4'd0,4'd3,4'd1,16'd0};  check_signals("STR",  4'b1001,0,0, 0,1,0,  0,0,0,0,0);
        instr={4'h7,4'd7,4'd0,4'd1,16'd0};  check_signals("LDR",  4'b1001,0,1, 1,0,1,  0,0,0,0,0);
        instr={4'h8,4'd0,4'd0,4'd0,16'd9};  check_signals("JMP",  4'b1001,1,0, 0,0,0,  0,1,0,0,0);
        instr={4'h9,4'd0,4'd1,4'd2,16'd0};  check_signals("BEQ",  4'b0001,0,0, 0,0,0,  1,0,0,0,0);
        instr={4'hA,4'd0,4'd3,4'd0,16'd0};  check_signals("GPIO", 4'b1001,0,0, 0,0,0,  0,0,1,0,0);
        instr={4'hB,4'd0,4'd0,4'd0,16'd0};  check_signals("RTI",  4'b1001,0,0, 0,0,0,  0,0,0,1,0);
        instr={4'hF,4'd0,4'd0,4'd0,16'd0};  check_signals("NOP",  4'b1001,0,0, 0,0,0,  0,0,0,0,1);
        instr={4'hC,4'd0,4'd0,4'd0,16'd0};  check_signals("DEFAULT",4'b1001,0,0,0,0,0, 0,0,0,0,1);

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
