`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_instr_memory
// Module    : instr_memory
// Tests     : Fetch each pre-loaded instruction, word-alignment,
//             NOP at unused locations, ISR instructions
// =============================================================================

module tb_instr_memory;

    reg         clk;
    reg  [31:0] addr;
    wire [31:0] instr;

    // DUT
    instr_memory uut (
        .clk(clk), .addr(addr), .instr(instr)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task fetch_and_check;
        input [31:0]     byte_addr;
        input [31:0]     exp_instr;
        input [64*8-1:0] name;
        begin
            addr = byte_addr;
            @(posedge clk); #1;
            if (instr === exp_instr) begin
                $display("PASS | %0s | addr=%h instr=%h", name, byte_addr, instr);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | addr=%h got=%h exp=%h",
                          name, byte_addr, instr, exp_instr);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_instr_memory);
        pass_count=0; fail_count=0;
        addr=0; #10;

        $display("---- Main Program ----");
        fetch_and_check(32'h00, {4'h0,4'd1,4'd0,4'd0,16'd10}, "LDI R1,10");
        fetch_and_check(32'h04, {4'h0,4'd2,4'd0,4'd0,16'd20}, "LDI R2,20");
        fetch_and_check(32'h08, {4'h1,4'd3,4'd1,4'd2,16'd0},  "ADD R3,R1,R2");
        fetch_and_check(32'h0C, {4'h2,4'd4,4'd2,4'd1,16'd0},  "SUB R4,R2,R1");
        fetch_and_check(32'h10, {4'h3,4'd5,4'd3,4'd4,16'd0},  "AND R5,R3,R4");
        fetch_and_check(32'h14, {4'h4,4'd6,4'd3,4'd4,16'd0},  "OR  R6,R3,R4");
        fetch_and_check(32'h18, {4'hA,4'd0,4'd3,4'd0,16'd0},  "GPIO R3");
        fetch_and_check(32'h1C, {4'h6,4'd0,4'd3,4'd1,16'd0},  "STR R3,R1");
        fetch_and_check(32'h20, {4'h7,4'd7,4'd0,4'd1,16'd0},  "LDR R7,R1");
        fetch_and_check(32'h24, {4'h8,4'd0,4'd0,4'd0,16'd9},  "JMP 9");

        $display("---- ISR at 0x40 ----");
        fetch_and_check(32'h40, {4'h0,4'd8,4'd0,4'd0,16'hFF}, "LDI R8,0xFF");
        fetch_and_check(32'h44, {4'hA,4'd0,4'd8,4'd0,16'd0},  "GPIO R8");
        fetch_and_check(32'h48, {4'hB,4'd0,4'd0,4'd0,16'd0},  "RTI");

        $display("---- Unused = NOP ----");
        fetch_and_check(32'h28, 32'hF0000000, "Unused NOP at 0x28");
        fetch_and_check(32'h2C, 32'hF0000000, "Unused NOP at 0x2C");

        $display("---- Word Alignment ----");
        // Byte address 0x01,0x02,0x03 should all fetch word at address 0x00
        addr=32'h01; @(posedge clk); #1;
        if (instr === {4'h0,4'd1,4'd0,4'd0,16'd10}) begin
            $display("PASS | Word align 0x01→0x00 | instr=%h", instr);
            pass_count=pass_count+1;
        end else begin
            $display("FAIL | Word align 0x01→0x00 | got=%h", instr);
            fail_count=fail_count+1;
        end

        addr=32'h03; @(posedge clk); #1;
        if (instr === {4'h0,4'd1,4'd0,4'd0,16'd10}) begin
            $display("PASS | Word align 0x03→0x00 | instr=%h", instr);
            pass_count=pass_count+1;
        end else begin
            $display("FAIL | Word align 0x03→0x00 | got=%h", instr);
            fail_count=fail_count+1;
        end

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
