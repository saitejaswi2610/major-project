`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_alu
// Module    : alu
// Tests     : ADD, SUB, AND, OR, XOR, NOT, SHL, SHR, ASR, PASS, DEFAULT
// =============================================================================

module tb_alu;

    reg  [31:0] op_a, op_b;
    reg  [ 3:0] alu_op;
    wire [31:0] result;
    wire        flag_n, flag_z, flag_c, flag_v;

    // DUT
    alu uut (
        .op_a(op_a), .op_b(op_b), .alu_op(alu_op),
        .result(result),
        .flag_n(flag_n), .flag_z(flag_z),
        .flag_c(flag_c), .flag_v(flag_v)
    );

    integer pass_count, fail_count;

    task check;
        input [64*8-1:0] name;
        input [31:0] exp_res;
        input exp_n, exp_z, exp_c, exp_v;
        begin
            #5;
            if (result===exp_res && flag_n===exp_n && flag_z===exp_z &&
                flag_c===exp_c && flag_v===exp_v) begin
                $display("PASS | %0s | res=%h N=%b Z=%b C=%b V=%b",
                          name, result, flag_n, flag_z, flag_c, flag_v);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%h N=%b Z=%b C=%b V=%b | exp=%h N=%b Z=%b C=%b V=%b",
                          name, result, flag_n, flag_z, flag_c, flag_v,
                          exp_res, exp_n, exp_z, exp_c, exp_v);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_alu);
        pass_count=0; fail_count=0;
        op_a=0; op_b=0; alu_op=0; #10;

        $display("-------- ADD --------");
        alu_op=4'b0000; op_a=32'd10;       op_b=32'd20;       check("ADD 10+20",      32'd30,         0,0,0,0);
        alu_op=4'b0000; op_a=32'd0;        op_b=32'd0;        check("ADD 0+0",         32'd0,         0,1,0,0);
        alu_op=4'b0000; op_a=32'hFFFFFFFF; op_b=32'd1;        check("ADD carry",       32'd0,         0,1,1,0);
        alu_op=4'b0000; op_a=32'h7FFFFFFF; op_b=32'd1;        check("ADD ovfl pos",    32'h80000000,  1,0,0,1);
        alu_op=4'b0000; op_a=32'h80000000; op_b=32'h80000000; check("ADD ovfl neg",   32'd0,         0,1,1,1);

        $display("-------- SUB --------");
        alu_op=4'b0001; op_a=32'd30;       op_b=32'd10;       check("SUB 30-10",       32'd20,        0,0,1,0);
        alu_op=4'b0001; op_a=32'd15;       op_b=32'd15;       check("SUB equal",       32'd0,         0,1,1,0);
        alu_op=4'b0001; op_a=32'd5;        op_b=32'd10;       check("SUB neg",         32'hFFFFFFFB,  1,0,0,0);
        alu_op=4'b0001; op_a=32'h80000000; op_b=32'd1;        check("SUB ovfl neg",    32'h7FFFFFFF,  0,0,1,1);

        $display("-------- AND --------");
        alu_op=4'b0010; op_a=32'hFF00FF00; op_b=32'h0F0F0F0F; check("AND mask",       32'h0F000F00,  0,0,0,0);
        alu_op=4'b0010; op_a=32'hAAAAAAAA; op_b=32'h55555555; check("AND zero",        32'd0,         0,1,0,0);

        $display("--------- OR --------");
        alu_op=4'b0011; op_a=32'hF0F0F0F0; op_b=32'h0F0F0F0F; check("OR ones",       32'hFFFFFFFF,   1,0,0,0);
        alu_op=4'b0011; op_a=32'd0;         op_b=32'd0;         check("OR zeros",      32'd0,          0,1,0,0);

        $display("-------- XOR --------");
        alu_op=4'b0100; op_a=32'hFFFFFFFF; op_b=32'hFFFFFFFF; check("XOR same",       32'd0,          0,1,0,0);
        alu_op=4'b0100; op_a=32'hAAAAAAAA; op_b=32'h55555555; check("XOR diff",        32'hFFFFFFFF,   1,0,0,0);

        $display("-------- NOT --------");
        alu_op=4'b0101; op_a=32'h00000000; op_b=32'd0;         check("NOT zeros",     32'hFFFFFFFF,   1,0,0,0);
        alu_op=4'b0101; op_a=32'hFFFFFFFF; op_b=32'd0;         check("NOT ones",      32'd0,          0,1,0,0);

        $display("-------- SHL --------");
        alu_op=4'b0110; op_a=32'd1;        op_b=32'd4;          check("SHL by 4",     32'd16,         0,0,0,0);
        alu_op=4'b0110; op_a=32'h80000000; op_b=32'd1;          check("SHL carry",    32'd0,          0,1,1,0);
        alu_op=4'b0110; op_a=32'hABCD1234; op_b=32'd0;          check("SHL by 0",     32'hABCD1234,   1,0,0,0);

        $display("-------- SHR --------");
        alu_op=4'b0111; op_a=32'd16;       op_b=32'd4;          check("SHR by 4",     32'd1,          0,0,0,0);
        alu_op=4'b0111; op_a=32'd1;        op_b=32'd1;          check("SHR carry",    32'd0,          0,1,1,0);
        alu_op=4'b0111; op_a=32'h80000000; op_b=32'd1;          check("SHR logical",  32'h40000000,   0,0,0,0);

        $display("-------- ASR --------");
        alu_op=4'b1000; op_a=32'd16;       op_b=32'd2;          check("ASR pos",      32'd4,          0,0,0,0);
        alu_op=4'b1000; op_a=32'h80000000; op_b=32'd1;          check("ASR neg",      32'hC0000000,   1,0,0,0);
        alu_op=4'b1000; op_a=32'hFFFFFFF0; op_b=32'd4;          check("ASR neg full", 32'hFFFFFFFF,   1,0,0,0);

        $display("-------- PASS -------");
        alu_op=4'b1001; op_a=32'hDEADBEEF; op_b=32'd0;         check("PASS value",   32'hDEADBEEF,   1,0,0,0);
        alu_op=4'b1001; op_a=32'd0;         op_b=32'hFFFFFFFF;  check("PASS zero",    32'd0,          0,1,0,0);

        $display("------ DEFAULT ------");
        alu_op=4'b1111; op_a=32'hFFFFFFFF; op_b=32'hFFFFFFFF;   check("DEFAULT",     32'd0,          0,1,0,0);

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
