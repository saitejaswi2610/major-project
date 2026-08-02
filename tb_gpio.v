`timescale 1ns/1ps
// =============================================================================
// Testbench : tb_gpio
// Module    : gpio
// Tests     : Reset, Output write, Input sampling, Hold output when we=0,
//             Multiple writes, Input pin changes
// =============================================================================

module tb_gpio;

    reg         clk, reset, gpio_we;
    reg  [31:0] gpio_wr_data, gpio_pins_in;
    wire [31:0] gpio_in_data, gpio_out;

    // DUT
    gpio uut (
        .clk(clk), .reset(reset),
        .gpio_we(gpio_we),
        .gpio_wr_data(gpio_wr_data),
        .gpio_in_data(gpio_in_data),
        .gpio_pins_in(gpio_pins_in),
        .gpio_out(gpio_out)
    );

    integer pass_count, fail_count;

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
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
        $dumpvars(0, tb_gpio);
        pass_count=0; fail_count=0;

        // ---- Reset ----
        reset=1; gpio_we=0; gpio_wr_data=0; gpio_pins_in=0;
        @(posedge clk); #1;
        check("Reset gpio_out=0",     gpio_out,     32'h0);
        check("Reset gpio_in_data=0", gpio_in_data, 32'h0);
        reset=0;

        // ---- Write to GPIO output ----
        gpio_we=1; gpio_wr_data=32'hAABBCCDD;
        @(posedge clk); #1;
        gpio_we=0;
        check("GPIO out write", gpio_out, 32'hAABBCCDD);

        // ---- Output holds when we=0 ----
        gpio_wr_data=32'hFFFFFFFF; // change data but we is still 0
        @(posedge clk); #1;
        check("GPIO out hold", gpio_out, 32'hAABBCCDD);

        // ---- Input pin sampling ----
        gpio_pins_in=32'h12345678;
        @(posedge clk); #1;
        check("GPIO in sample", gpio_in_data, 32'h12345678);

        // ---- Input pin changes ----
        gpio_pins_in=32'hDEADBEEF;
        @(posedge clk); #1;
        check("GPIO in update", gpio_in_data, 32'hDEADBEEF);

        // ---- Multiple output writes ----
        gpio_we=1; gpio_wr_data=32'h0000001E; // value 30
        @(posedge clk); #1;
        check("GPIO out=30", gpio_out, 32'h0000001E);

        gpio_wr_data=32'h000000FF; // ISR value
        @(posedge clk); #1;
        check("GPIO out=0xFF", gpio_out, 32'h000000FF);

        gpio_wr_data=32'h00000000;
        @(posedge clk); #1;
        check("GPIO out=0", gpio_out, 32'h0);
        gpio_we=0;

        // ---- Input and output independent ----
        gpio_pins_in=32'hCAFEBABE;
        gpio_we=1; gpio_wr_data=32'h55AA55AA;
        @(posedge clk); #1;
        gpio_we=0;
        check("GPIO out independent", gpio_out,     32'h55AA55AA);
        check("GPIO in independent",  gpio_in_data, 32'hCAFEBABE);

        // ---- Reset clears output ----
        reset=1;
        @(posedge clk); #1;
        check("Reset clears out",  gpio_out,     32'h0);
        check("Reset clears in",   gpio_in_data, 32'h0);
        reset=0;

        $display("========================");
        $display("PASSED: %0d  FAILED: %0d", pass_count, fail_count);
        $display("========================");
        $finish;
    end

endmodule
