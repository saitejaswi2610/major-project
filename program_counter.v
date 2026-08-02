// =============================================================================
// Module  : program_counter
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   32-bit Program Counter.
//   - Resets to RESET_VECTOR on synchronous reset.
//   - Supports absolute branch / ISR jump via pc_load.
//   - Stalls (holds value) when stall is asserted.
//   - Otherwise increments by 4 each clock (word-aligned instruction fetch).
// =============================================================================

module program_counter #(
    parameter RESET_VECTOR = 32'h0000_0000,
    parameter ISR_VECTOR   = 32'h0000_0040  // Interrupt service routine base
) (
    input  wire        clk,         // System clock
    input  wire        reset,       // Synchronous active-high reset
    input  wire        stall,       // Stall the PC (hold current value)
    input  wire        pc_load,     // Load pc_next directly (branch/ISR)
    input  wire [31:0] pc_next,     // Branch / ISR target address
    output reg  [31:0] pc,          // Current program counter value
    output wire [31:0] pc_plus4     // PC+4 (next sequential address)
);

    assign pc_plus4 = pc + 32'd4;

    always @(posedge clk) begin
        if (reset) begin
            pc <= RESET_VECTOR;
        end else if (stall) begin
            pc <= pc;           // Freeze — do nothing
        end else if (pc_load) begin
            pc <= pc_next;      // Jump to branch or ISR target
        end else begin
            pc <= pc_plus4;     // Sequential fetch
        end
    end

endmodule
