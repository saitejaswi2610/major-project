`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_program_counter
// Module    : program_counter
// Tests     : Reset, Sequential increment, Stall, Branch/Jump load, ISR jump
// =============================================================================

module tb_program_counter;

    reg         clk, reset, stall, pc_load;
    reg  [31:0] pc_next;
    wire [31:0] pc, pc_plus4;

    // DUT
    program_counter uut (
        .clk(clk), .reset(reset), .stall(stall),
        .pc_load(pc_load), .pc_next(pc_next),
        .pc(pc), .pc_plus4(pc_plus4)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
        input [64*8-1:0] name;
        input [31:0] got, exp;
        begin
            if (got === exp) begin
                $display("PASS | %0s | pc=%h", name, got);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %0s | got=%h | exp=%h", name, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_program_counter);
        pass_count=0; fail_count=0;

        // ---- Reset ----
        reset=1; stall=0; pc_load=0; pc_next=0;
        @(posedge clk); #1;
        check("Reset PC=0",      pc,      32'h0);
        check("Reset PC+4=4",    pc_plus4,32'h4);
        reset=0;

        // ---- Sequential increment ----
        @(posedge clk); #1; check("PC=0x04", pc, 32'h04);
        @(posedge clk); #1; check("PC=0x08", pc, 32'h08);
        @(posedge clk); #1; check("PC=0x0C", pc, 32'h0C);
        @(posedge clk); #1; check("PC=0x10", pc, 32'h10);

        // ---- Stall: PC should hold ----
        stall=1;
        @(posedge clk); #1; check("Stall hold 0x10", pc, 32'h10);
        @(posedge clk); #1; check("Stall hold 0x10", pc, 32'h10);
        stall=0;

        // ---- Resume after stall ----
        @(posedge clk); #1; check("Resume 0x14", pc, 32'h14);

        // ---- Branch/Jump: load new address ----
        pc_load=1; pc_next=32'h0000_0040; // ISR address
        @(posedge clk); #1;
        pc_load=0;
        check("Jump to ISR 0x40", pc, 32'h0000_0040);

        // ---- Sequential after jump ----
        @(posedge clk); #1; check("After jump 0x44", pc, 32'h44);
        @(posedge clk); #1; check("After jump 0x48", pc, 32'h48);

        // ---- Jump back to main ----
        pc_load=1; pc_next=32'h0000_0024;
        @(posedge clk); #1;
        pc_load=0;
        check("Return to main 0x24", pc, 32'h0000_0024);

        // ---- Stall during load (stall wins) ----
        stall=1; pc_load=1; pc_next=32'hDEADBEEF;
        @(posedge clk); #1;
        stall=0; pc_load=0;
        check("Stall overrides load", pc, 32'h0000_0024);

        // ---- Reset mid-execution ----
        @(posedge clk); #1;
        reset=1;
        @(posedge clk); #1;
        check("Mid-exec reset PC=0", pc, 32'h0);
        reset=0;

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
