// =============================================================================
// Module  : register_file
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   16 x 32-bit general-purpose register file.
//   - Two independent asynchronous read ports (rs1, rs2)
//   - One synchronous write port (clocked on posedge clk)
//   - Register R0 hardwired to 0 (writes to R0 are silently discarded)
//   - Register R15 is the Program Counter shadow (read-only externally)
//   - Synchronous reset clears all registers to 0
// =============================================================================

module register_file (
    input  wire        clk,       // System clock
    input  wire        reset,     // Synchronous active-high reset
    // Read port A
    input  wire [ 3:0] rs1,       // Source register 1 address
    output wire [31:0] rd_data1,  // Source register 1 data
    // Read port B
    input  wire [ 3:0] rs2,       // Source register 2 address
    output wire [31:0] rd_data2,  // Source register 2 data
    // Write port
    input  wire        we,        // Write enable
    input  wire [ 3:0] rd,        // Destination register address
    input  wire [31:0] wr_data    // Write data
);

    reg [31:0] regs [0:15]; // 16 general-purpose registers
    integer i;

    // Synchronous write with synchronous reset
    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 16; i = i + 1)
                regs[i] <= 32'b0;
        end else if (we && (rd != 4'd0)) begin
            // R0 is hardwired to zero — discard writes
            regs[rd] <= wr_data;
        end
    end

    // Asynchronous read — with forwarding guard on R0
    assign rd_data1 = (rs1 == 4'd0) ? 32'b0 : regs[rs1];
    assign rd_data2 = (rs2 == 4'd0) ? 32'b0 : regs[rs2];

endmodule
