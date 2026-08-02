// =============================================================================
// Module  : interrupt_ctrl
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Single-channel edge-triggered interrupt controller.
//   - Detects rising edge on ext_irq input.
//   - Raises irq_pending until acknowledged by the CPU (irq_ack).
//   - Outputs irq to the processor's PC control when enabled.
//   - Saves return address when interrupt is taken; restores on RTI.
//   - Global interrupt enable controlled by irq_enable.
// =============================================================================

module interrupt_ctrl #(
    parameter ISR_VECTOR = 32'h0000_0040
) (
    input  wire        clk,
    input  wire        reset,
    // CPU interrupt handshake
    input  wire        irq_enable,   // Global interrupt enable (set by CPU)
    input  wire        irq_ack,      // CPU acknowledges the interrupt (1 cycle pulse)
    input  wire        rti,          // CPU executing RTI instruction
    input  wire [31:0] return_addr,  // PC+4 at the time of interrupt (saved by CPU)
    // External interrupt
    input  wire        ext_irq,      // External interrupt request line
    // Outputs to CPU
    output reg         irq,          // Interrupt request to CPU (causes PC jump)
    output wire [31:0] isr_addr,     // ISR base address to load into PC
    output reg  [31:0] ret_addr_out  // Saved return address (for RTI)
);

    reg ext_irq_d;      // Previous cycle value of ext_irq (edge detect)
    reg irq_pending;    // Latched pending interrupt

    assign isr_addr = ISR_VECTOR;

    always @(posedge clk) begin
        if (reset) begin
            ext_irq_d   <= 1'b0;
            irq_pending <= 1'b0;
            irq         <= 1'b0;
            ret_addr_out <= 32'b0;
        end else begin
            // ---------------------------------------------------------------
            // Edge detection: set pending on rising edge of ext_irq
            // ---------------------------------------------------------------
            ext_irq_d <= ext_irq;
            if (ext_irq && !ext_irq_d)
                irq_pending <= 1'b1;

            // ---------------------------------------------------------------
            // Issue IRQ to CPU when pending and globally enabled
            // ---------------------------------------------------------------
            if (irq_pending && irq_enable && !irq) begin
                irq          <= 1'b1;
                ret_addr_out <= return_addr; // Capture return address
            end

            // ---------------------------------------------------------------
            // CPU acknowledges: clear pending + de-assert irq
            // ---------------------------------------------------------------
            if (irq_ack) begin
                irq_pending <= 1'b0;
                irq         <= 1'b0;
            end

            // ---------------------------------------------------------------
            // RTI clears any stale irq flag (safety)
            // ---------------------------------------------------------------
            if (rti)
                irq <= 1'b0;
        end
    end

endmodule
