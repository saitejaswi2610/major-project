// =============================================================================
// Module  : alu
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   32-bit Arithmetic Logic Unit supporting ADD, SUB, AND, OR, XOR, NOT,
//   shift operations, and pass-through. Sets N/Z/C/V flags on every operation.
//
// Opcodes (alu_op[3:0]):
//   4'b0000  ADD
//   4'b0001  SUB
//   4'b0010  AND
//   4'b0011  OR
//   4'b0100  XOR
//   4'b0101  NOT  (result = ~op_a, op_b ignored)
//   4'b0110  SHL  (logical shift left  by op_b[4:0])
//   4'b0111  SHR  (logical shift right by op_b[4:0])
//   4'b1000  ASR  (arithmetic shift right by op_b[4:0])
//   4'b1001  PASS (result = op_a)
//   default  result = 32'b0
// =============================================================================

module alu (
    input  wire [31:0] op_a,      // Operand A
    input  wire [31:0] op_b,      // Operand B
    input  wire [ 3:0] alu_op,    // Operation select
    output reg  [31:0] result,    // ALU result
    output wire        flag_n,    // Negative flag
    output wire        flag_z,    // Zero flag
    output reg         flag_c,    // Carry flag
    output reg         flag_v     // Overflow flag
);

    reg [32:0] ext_result; // 33-bit extended result for carry detection

    always @(*) begin
        // Default flag values
        flag_c = 1'b0;
        flag_v = 1'b0;
        ext_result = 33'b0;

        case (alu_op)
            4'b0000: begin // ADD
                ext_result = {1'b0, op_a} + {1'b0, op_b};
                result     = ext_result[31:0];
                flag_c     = ext_result[32];
                // Overflow: both inputs same sign, result different sign
                flag_v     = (~op_a[31] & ~op_b[31] &  result[31]) |
                             ( op_a[31] &  op_b[31] & ~result[31]);
            end

            4'b0001: begin // SUB
                ext_result = {1'b0, op_a} + {1'b0, ~op_b} + 33'd1;
                result     = ext_result[31:0];
                flag_c     = ext_result[32]; // borrow-out (inverted borrow)
                flag_v     = ( op_a[31] & ~op_b[31] & ~result[31]) |
                             (~op_a[31] &  op_b[31] &  result[31]);
            end

            4'b0010: begin // AND
                result = op_a & op_b;
            end

            4'b0011: begin // OR
                result = op_a | op_b;
            end

            4'b0100: begin // XOR
                result = op_a ^ op_b;
            end

            4'b0101: begin // NOT
                result = ~op_a;
            end

            4'b0110: begin // SHL (logical shift left)
                result = op_a << op_b[4:0];
                // Carry = last bit shifted out
                flag_c = (op_b[4:0] != 5'd0) ? op_a[32 - op_b[4:0]] : 1'b0;
            end

            4'b0111: begin // SHR (logical shift right)
                result = op_a >> op_b[4:0];
                flag_c = (op_b[4:0] != 5'd0) ? op_a[op_b[4:0] - 1] : 1'b0;
            end

            4'b1000: begin // ASR (arithmetic shift right)
                result = $signed(op_a) >>> op_b[4:0];
                flag_c = (op_b[4:0] != 5'd0) ? op_a[op_b[4:0] - 1] : 1'b0;
            end

            4'b1001: begin // PASS (load immediate / move)
                result = op_a;
            end

            default: begin
                result = 32'b0;
            end
        endcase
    end

    // Combinational flag outputs derived from result
    assign flag_n = result[31];          // Negative = MSB of result
    assign flag_z = (result == 32'b0);   // Zero flag

endmodule
