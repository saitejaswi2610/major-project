`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_data_memory
// Module    : data_memory
// Tests     : Reset, Write, Read, Word alignment, No read when re=0,
//             Overwrite, Multiple locations
// =============================================================================

module tb_data_memory;

    reg         clk, reset, we, re;
    reg  [31:0] addr, wdata;
    wire [31:0] rdata;

    // DUT
    data_memory uut (
        .clk(clk), .reset(reset),
        .we(we), .re(re),
        .addr(addr), .wdata(wdata),
        .rdata(rdata)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
        input [64*8-1:0] name;
        input [31:0] got, exp;
        begin
            if (got === exp) begin
                $display("PASS | %0s | rdata=%h", name, got);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%h | exp=%h", name, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_data_memory);
        pass_count=0; fail_count=0;

        // ---- Reset ----
        reset=1; we=0; re=0; addr=0; wdata=0;
        @(posedge clk); #1;
        check("Reset rdata=0", rdata, 32'h0);
        reset=0;

        // ---- Write to address 0 ----
        we=1; re=0; addr=32'h00; wdata=32'hAABBCCDD;
        @(posedge clk); #1;
        we=0;

        // ---- Read from address 0 ----
        re=1; addr=32'h00;
        @(posedge clk); #1;
        re=0;
        check("Read addr 0x00", rdata, 32'hAABBCCDD);

        // ---- Write to address 4 ----
        we=1; addr=32'h04; wdata=32'h12345678;
        @(posedge clk); #1;
        we=0;

        // ---- Read from address 4 ----
        re=1; addr=32'h04;
        @(posedge clk); #1;
        re=0;
        check("Read addr 0x04", rdata, 32'h12345678);

        // ---- Read with re=0 should return 0 ----
        re=0; addr=32'h00;
        @(posedge clk); #1;
        check("re=0 returns 0", rdata, 32'h0);

        // ---- Word alignment: addr 0x01 maps to word 0 ----
        re=1; addr=32'h01;
        @(posedge clk); #1;
        re=0;
        check("Word align 0x01→0x00", rdata, 32'hAABBCCDD);

        // ---- Word alignment: addr 0x07 maps to word 1 (0x04) ----
        re=1; addr=32'h07;
        @(posedge clk); #1;
        re=0;
        check("Word align 0x07→0x04", rdata, 32'h12345678);

        // ---- Write multiple locations ----
        we=1;
        addr=32'h08; wdata=32'hDEADBEEF; @(posedge clk); #1;
        addr=32'h0C; wdata=32'hCAFEBABE; @(posedge clk); #1;
        addr=32'h10; wdata=32'h11223344; @(posedge clk); #1;
        we=0;

        re=1;
        addr=32'h08; @(posedge clk); #1; check("Read 0x08", rdata, 32'hDEADBEEF);
        addr=32'h0C; @(posedge clk); #1; check("Read 0x0C", rdata, 32'hCAFEBABE);
        addr=32'h10; @(posedge clk); #1; check("Read 0x10", rdata, 32'h11223344);
        re=0;

        // ---- Overwrite existing location ----
        we=1; addr=32'h00; wdata=32'hFFFFFFFF;
        @(posedge clk); #1;
        we=0;
        re=1; addr=32'h00;
        @(posedge clk); #1;
        re=0;
        check("Overwrite 0x00", rdata, 32'hFFFFFFFF);

        // ---- Simultaneous write and read different addresses ----
        we=1; re=1; addr=32'h04; wdata=32'hBEEFCAFE;
        @(posedge clk); #1;
        we=0; re=0;
        // Read back the written value
        re=1; addr=32'h04;
        @(posedge clk); #1;
        re=0;
        check("Simultaneous WR", rdata, 32'hBEEFCAFE);

        // ---- Reset clears memory ----
        reset=1;
        @(posedge clk); #1;
        check("Reset clears rdata", rdata, 32'h0);
        reset=0;
        re=1; addr=32'h00;
        @(posedge clk); #1;
        re=0;
        check("Reset clears mem[0]", rdata, 32'h0);

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
