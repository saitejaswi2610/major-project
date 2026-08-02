// =============================================================================
// Testbench : tb_cortex_m3
// Project   : ARM Cortex-M3 Inspired Processor
// Description:
//   Drives the full processor through:
//     1. Power-on reset
//     2. Normal instruction execution (LDI, ADD, SUB, GPIO, STR, LDR)
//     3. External interrupt injection and ISR execution
//     4. RTI and return to main program
// =============================================================================

`timescale 1ns/1ps

module tb_cortex_m3;

    // -------------------------------------------------------------------------
    // DUT ports
    // -------------------------------------------------------------------------
    reg         clk;
    reg         reset;
    reg         ext_irq;
    reg         irq_enable;
    reg  [31:0] gpio_pins_in;

    wire [31:0] gpio_out;
    wire [31:0] dbg_pc;
    wire [31:0] dbg_alu_result;
    wire [31:0] dbg_reg_rd_data1;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    cortex_m3_top dut (
        .clk             (clk),
        .reset           (reset),
        .ext_irq         (ext_irq),
        .irq_enable      (irq_enable),
        .gpio_pins_in    (gpio_pins_in),
        .gpio_out        (gpio_out),
        .dbg_pc          (dbg_pc),
        .dbg_alu_result  (dbg_alu_result),
        .dbg_reg_rd_data1(dbg_reg_rd_data1)
    );

    // -------------------------------------------------------------------------
    // Clock generation — 10 ns period (100 MHz)
    // -------------------------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // -------------------------------------------------------------------------
    // Stimulus
    // -------------------------------------------------------------------------
    integer cycle;

    initial begin
        // Dump waveforms
        $dumpfile("tb_cortex_m3.vcd");
        $dumpvars(0, tb_cortex_m3);

        // ---- Initial state ----
        reset        = 1;
        ext_irq      = 0;
        irq_enable   = 0;
        gpio_pins_in = 32'hABCD_1234;
        cycle        = 0;

        // ---- Reset for 4 clock cycles ----
        repeat(4) @(posedge clk);
        reset = 0;
        $display("[%0t] Reset de-asserted. PC should start at 0x00.", $time);

        // ---- Enable interrupts after a few cycles ----
        repeat(3) @(posedge clk);
        irq_enable = 1;
        $display("[%0t] Global interrupt enable asserted.", $time);

        // ---- Let processor run main program for 10 cycles ----
        repeat(10) @(posedge clk);

        // ---- Inject external interrupt ----
        $display("[%0t] Asserting ext_irq (rising edge).", $time);
        ext_irq = 1;
        @(posedge clk);
        ext_irq = 0;    // Pulse one cycle — edge-triggered controller latches it

        // ---- Let ISR run ----
        repeat(8) @(posedge clk);

        // ---- Continue main program after RTI ----
        repeat(10) @(posedge clk);

        $display("[%0t] Simulation complete.", $time);
        $finish;
    end

    // -------------------------------------------------------------------------
    // Monitor — print key signals every cycle
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (!reset) begin
            $display("[%0t] PC=%h | ALU=%h | GPIO_OUT=%h | irq_en=%b | ext_irq=%b",
                $time,
                dbg_pc,
                dbg_alu_result,
                gpio_out,
                irq_enable,
                ext_irq
            );
            cycle = cycle + 1;
        end
    end

    // -------------------------------------------------------------------------
    // Assertions
    // -------------------------------------------------------------------------

    // After reset is released, PC should start at 0
    always @(negedge reset) begin
        #1; // Small delay to let combinational settle
        if (dbg_pc !== 32'h0)
            $display("WARN: PC not 0 immediately after reset de-assert (got %h)", dbg_pc);
    end

    // GPIO output should never be X after reset is released and a GPIO instr ran
    // (checked after a few cycles have elapsed)
    initial begin
        @(negedge reset);
        repeat(20) @(posedge clk);
        if (^gpio_out === 1'bx)
            $display("FAIL: GPIO output contains X bits at cycle %0d", cycle);
        else
            $display("PASS: GPIO output is defined (%h) at cycle %0d", gpio_out, cycle);
    end

endmodule
