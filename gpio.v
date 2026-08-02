// =============================================================================
// Module  : gpio
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   32-bit General-Purpose I/O interface.
//   - Output register: latched on posedge clk when gpio_we=1.
//   - Input register:  sampled on posedge clk every cycle.
//   - gpio_in_data exposes the captured pin state to the CPU data bus.
//   - gpio_out drives external output pins.
// =============================================================================

module gpio (
    input  wire        clk,
    input  wire        reset,
    // CPU interface
    input  wire        gpio_we,        // Write enable from processor
    input  wire [31:0] gpio_wr_data,   // Data from processor to drive on pins
    output reg  [31:0] gpio_in_data,   // Captured pin state readable by CPU
    // Physical pin interface
    input  wire [31:0] gpio_pins_in,   // External input pins (from testbench / board)
    output reg  [31:0] gpio_out        // Output register driving external pins
);

    always @(posedge clk) begin
        if (reset) begin
            gpio_out     <= 32'b0;
            gpio_in_data <= 32'b0;
        end else begin
            // Sample input pins every cycle
            gpio_in_data <= gpio_pins_in;

            // Latch output when CPU writes
            if (gpio_we)
                gpio_out <= gpio_wr_data;
        end
    end

endmodule
