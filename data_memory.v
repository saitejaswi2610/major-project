// =============================================================================
// Module  : data_memory
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Synchronous write / synchronous read data memory.
//   - 256 x 32-bit words (1 KB).
//   - Word-aligned accesses only; byte address bits [1:0] are ignored.
//   - Write occurs on rising clock edge when we=1.
//   - Read occurs on rising clock edge when re=1.
//   - Outputs 0 when re=0.
// =============================================================================

module data_memory #(
    parameter MEM_DEPTH = 256
) (
    input  wire        clk,
    input  wire        reset,
    input  wire        we,          // Write enable
    input  wire        re,          // Read enable
    input  wire [31:0] addr,        // Byte address (word-aligned)
    input  wire [31:0] wdata,       // Write data
    output reg  [31:0] rdata        // Read data
);

    reg [31:0] mem [0:MEM_DEPTH-1];
    integer i;

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < MEM_DEPTH; i = i + 1)
                mem[i] <= 32'b0;
            rdata <= 32'b0;
        end else begin
            if (we)
                mem[addr[31:2]] <= wdata;

            if (re)
                rdata <= mem[addr[31:2]];
            else
                rdata <= 32'b0;
        end
    end

endmodule
