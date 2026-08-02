`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_register_file
// Module    : register_file
// Tests     : Reset, Write, Read port A, Read port B,
//             R0 hardwired zero, simultaneous read/write
// =============================================================================

module tb_register_file;

    reg         clk, reset, we;
    reg  [ 3:0] rs1, rs2, rd;
    reg  [31:0] wr_data;
    wire [31:0] rd_data1, rd_data2;

    // DUT
    register_file uut (
        .clk(clk), .reset(reset),
        .rs1(rs1), .rd_data1(rd_data1),
        .rs2(rs2), .rd_data2(rd_data2),
        .we(we), .rd(rd), .wr_data(wr_data)
    );

    integer pass_count, fail_count;

    // Clock: 10ns period
    initial clk = 0;
    always #5 clk = ~clk;

    task check;
        input [64*8-1:0] name;
        input [31:0] got, exp;
        begin
            if (got === exp) begin
                $display("PASS | %0s | got=%h", name, got);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%h | exp=%h", name, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_register_file);
        pass_count=0; fail_count=0;

        // ---- Reset ----
        reset=1; we=0; rs1=0; rs2=0; rd=0; wr_data=0;
        @(posedge clk); #1;
        check("Reset R1=0",  rd_data1, 32'h0);
        check("Reset R2=0",  rd_data2, 32'h0);
        reset=0;

        // ---- Write R1 = 0xAABBCCDD ----
        we=1; rd=4'd1; wr_data=32'hAABBCCDD;
        @(posedge clk); #1;
        we=0;

        // ---- Read R1 via port A ----
        rs1=4'd1;
        #1;
        check("Read R1 portA", rd_data1, 32'hAABBCCDD);

        // ---- Write R2 = 0x12345678 ----
        we=1; rd=4'd2; wr_data=32'h12345678;
        @(posedge clk); #1;
        we=0;

        // ---- Read R2 via port B ----
        rs2=4'd2;
        #1;
        check("Read R2 portB", rd_data2, 32'h12345678);

        // ---- Read both ports simultaneously ----
        rs1=4'd1; rs2=4'd2; #1;
        check("Dual read R1", rd_data1, 32'hAABBCCDD);
        check("Dual read R2", rd_data2, 32'h12345678);

        // ---- Write R0 should be ignored (R0 hardwired to 0) ----
        we=1; rd=4'd0; wr_data=32'hDEADBEEF;
        @(posedge clk); #1;
        we=0;
        rs1=4'd0; rs2=4'd0; #1;
        check("R0 hardwired 0 portA", rd_data1, 32'h0);
        check("R0 hardwired 0 portB", rd_data2, 32'h0);

        // ---- Write multiple registers R3–R5 ----
        we=1;
        rd=4'd3; wr_data=32'd100; @(posedge clk); #1;
        rd=4'd4; wr_data=32'd200; @(posedge clk); #1;
        rd=4'd5; wr_data=32'd300; @(posedge clk); #1;
        we=0;

        rs1=4'd3; rs2=4'd4; #1;
        check("R3=100", rd_data1, 32'd100);
        check("R4=200", rd_data2, 32'd200);
        rs1=4'd5; #1;
        check("R5=300", rd_data1, 32'd300);

        // ---- Overwrite R1 ----
        we=1; rd=4'd1; wr_data=32'hFFFFFFFF;
        @(posedge clk); #1;
        we=0;
        rs1=4'd1; #1;
        check("R1 overwrite", rd_data1, 32'hFFFFFFFF);

        // ---- Reset clears all registers ----
        reset=1;
        @(posedge clk); #1;
        rs1=4'd1; rs2=4'd2; #1;
        check("After reset R1=0", rd_data1, 32'h0);
        check("After reset R2=0", rd_data2, 32'h0);
        reset=0;

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
