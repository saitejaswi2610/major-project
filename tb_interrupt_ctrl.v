`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_interrupt_ctrl
// Module    : interrupt_ctrl
// Tests     : Reset, Edge detection, IRQ with enable, IRQ without enable,
//             IRQ acknowledgement, RTI, Held-high line (no repeat trigger),
//             Return address capture, Multiple interrupts
// =============================================================================

module tb_interrupt_ctrl;

    reg         clk, reset, irq_enable, irq_ack, rti, ext_irq;
    reg  [31:0] return_addr;
    wire        irq;
    wire [31:0] isr_addr, ret_addr_out;

    // DUT
    interrupt_ctrl uut (
        .clk(clk), .reset(reset),
        .irq_enable(irq_enable), .irq_ack(irq_ack),
        .rti(rti), .return_addr(return_addr),
        .ext_irq(ext_irq),
        .irq(irq), .isr_addr(isr_addr), .ret_addr_out(ret_addr_out)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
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

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_interrupt_ctrl);
        pass_count=0; fail_count=0;

        // ---- Reset ----
        reset=1; irq_enable=0; irq_ack=0; rti=0;
        ext_irq=0; return_addr=32'h0;
        @(posedge clk); #1;
        check("Reset irq=0",           irq,  1'b0);
        check32("Reset ret_addr=0",    ret_addr_out, 32'h0);
        check32("ISR addr=0x40",       isr_addr, 32'h0000_0040);
        reset=0;

        // ---- IRQ without enable — should NOT fire ----
        $display("---- IRQ disabled ----");
        irq_enable=0; ext_irq=1;
        @(posedge clk); #1;
        ext_irq=0;
        @(posedge clk); #1;
        check("IRQ disabled — no irq", irq, 1'b0);

        // ---- Enable IRQ — pending should now fire ----
        $display("---- IRQ enabled, pending fires ----");
        irq_enable=1; return_addr=32'h0000_0008;
        @(posedge clk); #1;
        check("IRQ fires when enabled", irq, 1'b1);
        check32("Return addr saved",    ret_addr_out, 32'h0000_0008);

        // ---- Acknowledge IRQ ----
        $display("---- IRQ acknowledge ----");
        irq_ack=1;
        @(posedge clk); #1;
        irq_ack=0;
        check("IRQ cleared after ack", irq, 1'b0);

        // ---- Fire new interrupt ----
        $display("---- New interrupt ----");
        ext_irq=1; return_addr=32'h0000_0014;
        @(posedge clk); #1;
        ext_irq=0;
        @(posedge clk); #1;
        check("New IRQ fires",         irq, 1'b1);
        check32("New return addr",     ret_addr_out, 32'h0000_0014);

        // ---- RTI clears IRQ ----
        $display("---- RTI ----");
        rti=1;
        @(posedge clk); #1;
        rti=0;
        check("IRQ cleared by RTI",    irq, 1'b0);

        // ---- Held-high ext_irq should NOT re-trigger ----
        $display("---- Held-high no retrigger ----");
        ext_irq=1; // hold high for 3 cycles
        @(posedge clk); #1;
        // First rising edge detected → pending set → irq fires
        @(posedge clk); #1;
        @(posedge clk); #1;
        ext_irq=0;
        irq_ack=1; @(posedge clk); #1; irq_ack=0;
        // After ack, no more IRQ from the held-high signal
        @(posedge clk); #1;
        check("No retrigger from held-high", irq, 1'b0);

        // ---- ISR address is always 0x40 ----
        $display("---- ISR address ----");
        check32("ISR addr always 0x40", isr_addr, 32'h0000_0040);

        // ---- Reset during active IRQ ----
        $display("---- Reset during IRQ ----");
        ext_irq=1; @(posedge clk); #1; ext_irq=0;
        @(posedge clk); #1;
        reset=1; @(posedge clk); #1;
        check("Reset clears IRQ",      irq, 1'b0);
        check32("Reset clears ret",    ret_addr_out, 32'h0);
        reset=0;

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
