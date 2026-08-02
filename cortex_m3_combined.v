// =============================================================================
// FILE    : cortex_m3_combined.v
// PROJECT : ARM Cortex-M3 Inspired Processor
// COLLEGE : CMR Institute of Technology, Bengaluru
// UNIVERSITY: Visvesvaraya Technological University, Belagavi
// TEAM    : Darshan Barma, Pragati Kumari, Sai Tejaswi P,
//           Srijan Shivakumar Kakhandaki
// GUIDE   : Dr. P Susheelkumar S
//
// DESCRIPTION:
//   All RTL modules combined into a single file for easy simulation
//   on EDA Playground or any single-file simulator.
//
//   MODULE ORDER (dependency order — do not reorder):
//     1.  alu
//     2.  register_file
//     3.  program_counter
//     4.  instr_memory
//     5.  instr_decoder
//     6.  data_memory
//     7.  gpio
//     8.  interrupt_ctrl
//     9.  if_id_reg        (part of pipeline_regs)
//     10. id_ex_reg        (part of pipeline_regs)
//     11. cortex_m3_top    (top level — instantiates all above)
//     12. tb_cortex_m3     (testbench — paste in TB pane on EDA Playground)
//
// SIMULATION:
//   EDA Playground : paste modules 1-11 in Design pane,
//                    paste module 12 in Testbench pane
//   Icarus Verilog : iverilog -g2012 cortex_m3_combined.v -o sim && vvp sim
// =============================================================================

`timescale 1ns/1ps

// =============================================================================
// 1. ALU
// =============================================================================
module alu (
    input  wire [31:0] op_a,
    input  wire [31:0] op_b,
    input  wire [ 3:0] alu_op,
    output reg  [31:0] result,
    output wire        flag_n,
    output wire        flag_z,
    output reg         flag_c,
    output reg         flag_v
);
    reg [32:0] ext_result;

    always @(*) begin
        flag_c     = 1'b0;
        flag_v     = 1'b0;
        ext_result = 33'b0;
        result     = 32'b0;

        case (alu_op)
            4'b0000: begin  // ADD
                ext_result = {1'b0, op_a} + {1'b0, op_b};
                result     = ext_result[31:0];
                flag_c     = ext_result[32];
                flag_v     = (~op_a[31] & ~op_b[31] &  result[31]) |
                             ( op_a[31] &  op_b[31] & ~result[31]);
            end
            4'b0001: begin  // SUB
                ext_result = {1'b0, op_a} + {1'b0, ~op_b} + 33'd1;
                result     = ext_result[31:0];
                flag_c     = ext_result[32];
                flag_v     = ( op_a[31] & ~op_b[31] & ~result[31]) |
                             (~op_a[31] &  op_b[31] &  result[31]);
            end
            4'b0010: result = op_a & op_b;   // AND
            4'b0011: result = op_a | op_b;   // OR
            4'b0100: result = op_a ^ op_b;   // XOR
            4'b0101: result = ~op_a;          // NOT
            4'b0110: begin  // SHL
                result = op_a << op_b[4:0];
                flag_c = (op_b[4:0] != 5'd0) ? op_a[32 - op_b[4:0]] : 1'b0;
            end
            4'b0111: begin  // SHR
                result = op_a >> op_b[4:0];
                flag_c = (op_b[4:0] != 5'd0) ? op_a[op_b[4:0] - 1] : 1'b0;
            end
            4'b1000: begin  // ASR
                result = $signed(op_a) >>> op_b[4:0];
                flag_c = (op_b[4:0] != 5'd0) ? op_a[op_b[4:0] - 1] : 1'b0;
            end
            4'b1001: result = op_a;   // PASS
            default:  result = 32'b0; // NOP / undefined
        endcase
    end

    assign flag_n = result[31];
    assign flag_z = (result == 32'b0);
endmodule


// =============================================================================
// 2. REGISTER FILE
// =============================================================================
module register_file (
    input  wire        clk,
    input  wire        reset,
    input  wire [ 3:0] rs1,
    output wire [31:0] rd_data1,
    input  wire [ 3:0] rs2,
    output wire [31:0] rd_data2,
    input  wire        we,
    input  wire [ 3:0] rd,
    input  wire [31:0] wr_data
);
    reg [31:0] regs [0:15];
    integer i;

    always @(posedge clk) begin
        if (reset)
            for (i = 0; i < 16; i = i + 1) regs[i] <= 32'b0;
        else if (we && (rd != 4'd0))
            regs[rd] <= wr_data;
    end

    assign rd_data1 = (rs1 == 4'd0) ? 32'b0 : regs[rs1];
    assign rd_data2 = (rs2 == 4'd0) ? 32'b0 : regs[rs2];
endmodule


// =============================================================================
// 3. PROGRAM COUNTER
// =============================================================================
module program_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire        stall,
    input  wire        pc_load,
    input  wire [31:0] pc_next,
    output reg  [31:0] pc,
    output wire [31:0] pc_plus4
);
    assign pc_plus4 = pc + 32'd4;

    always @(posedge clk) begin
        if      (reset)   pc <= 32'h0000_0000;
        else if (stall)   pc <= pc;
        else if (pc_load) pc <= pc_next;
        else              pc <= pc_plus4;
    end
endmodule


// =============================================================================
// 4. INSTRUCTION MEMORY
// =============================================================================
module instr_memory (
    input  wire        clk,
    input  wire [31:0] addr,
    output reg  [31:0] instr
);
    reg [31:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1) mem[i] = 32'hF000_0000; // NOP

        // --- Main program ---
        mem[0]  = {4'h0, 4'd1, 4'd0, 4'd0, 16'd10};  // LDI  R1, 10
        mem[1]  = {4'h0, 4'd2, 4'd0, 4'd0, 16'd20};  // LDI  R2, 20
        mem[2]  = {4'h1, 4'd3, 4'd1, 4'd2, 16'd0};   // ADD  R3, R1, R2 → 30
        mem[3]  = {4'h2, 4'd4, 4'd2, 4'd1, 16'd0};   // SUB  R4, R2, R1 → 10
        mem[4]  = {4'h3, 4'd5, 4'd3, 4'd4, 16'd0};   // AND  R5, R3, R4
        mem[5]  = {4'h4, 4'd6, 4'd3, 4'd4, 16'd0};   // OR   R6, R3, R4
        mem[6]  = {4'hA, 4'd0, 4'd3, 4'd0, 16'd0};   // GPIO R3
        mem[7]  = {4'h6, 4'd0, 4'd3, 4'd1, 16'd0};   // STR  R3, R1
        mem[8]  = {4'h7, 4'd7, 4'd0, 4'd1, 16'd0};   // LDR  R7, R1
        mem[9]  = {4'h8, 4'd0, 4'd0, 4'd0, 16'd9};   // JMP  9 (halt loop)

        // --- ISR at word address 16 = byte 0x40 ---
        mem[16] = {4'h0, 4'd8, 4'd0, 4'd0, 16'hFF};  // LDI  R8, 0xFF
        mem[17] = {4'hA, 4'd0, 4'd8, 4'd0, 16'd0};   // GPIO R8
        mem[18] = {4'hB, 4'd0, 4'd0, 4'd0, 16'd0};   // RTI
    end

    always @(posedge clk)
        instr <= mem[addr[31:2]];  // word-aligned read
endmodule


// =============================================================================
// 5. INSTRUCTION DECODER
// =============================================================================
module instr_decoder (
    input  wire [31:0] instr,
    output wire [ 3:0] opcode,
    output wire [ 3:0] rd,
    output wire [ 3:0] rs1,
    output wire [ 3:0] rs2,
    output wire [15:0] imm,
    output wire [31:0] imm_ext,
    output reg  [ 3:0] alu_op,
    output reg         alu_src,
    output reg         reg_write,
    output reg         mem_read,
    output reg         mem_write,
    output reg         mem_to_reg,
    output reg         branch,
    output reg         jump,
    output reg         gpio_write,
    output reg         rti,
    output reg         is_nop
);
    assign opcode  = instr[31:28];
    assign rd      = instr[27:24];
    assign rs1     = instr[23:20];
    assign rs2     = instr[19:16];
    assign imm     = instr[15:0];
    assign imm_ext = {{16{imm[15]}}, imm};

    always @(*) begin
        // Safe defaults
        alu_op    = 4'b1001; alu_src   = 0; reg_write = 0;
        mem_read  = 0;       mem_write = 0; mem_to_reg= 0;
        branch    = 0;       jump      = 0;
        gpio_write= 0;       rti       = 0; is_nop    = 0;

        case (opcode)
            4'h0: begin alu_op=4'b1001; alu_src=1; reg_write=1; end  // LDI
            4'h1: begin alu_op=4'b0000; reg_write=1; end              // ADD
            4'h2: begin alu_op=4'b0001; reg_write=1; end              // SUB
            4'h3: begin alu_op=4'b0010; reg_write=1; end              // AND
            4'h4: begin alu_op=4'b0011; reg_write=1; end              // OR
            4'h5: begin alu_op=4'b0100; reg_write=1; end              // XOR
            4'h6: begin mem_write=1; end                               // STR
            4'h7: begin mem_read=1; mem_to_reg=1; reg_write=1; end    // LDR
            4'h8: begin alu_src=1; jump=1; end                        // JMP
            4'h9: begin alu_op=4'b0001; branch=1; end                 // BEQ
            4'hA: begin gpio_write=1; end                             // GPIO
            4'hB: begin rti=1; end                                    // RTI
            4'hF: begin is_nop=1; end                                 // NOP
            default: begin is_nop=1; end
        endcase
    end
endmodule


// =============================================================================
// 6. DATA MEMORY
// =============================================================================
module data_memory (
    input  wire        clk,
    input  wire        reset,
    input  wire        we,
    input  wire        re,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata
);
    reg [31:0] mem [0:255];
    integer i;

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 256; i = i + 1) mem[i] <= 32'b0;
            rdata <= 32'b0;
        end else begin
            if (we) mem[addr[31:2]] <= wdata;
            rdata <= re ? mem[addr[31:2]] : 32'b0;
        end
    end
endmodule


// =============================================================================
// 7. GPIO
// =============================================================================
module gpio (
    input  wire        clk,
    input  wire        reset,
    input  wire        gpio_we,
    input  wire [31:0] gpio_wr_data,
    output reg  [31:0] gpio_in_data,
    input  wire [31:0] gpio_pins_in,
    output reg  [31:0] gpio_out
);
    always @(posedge clk) begin
        if (reset) begin
            gpio_out     <= 32'b0;
            gpio_in_data <= 32'b0;
        end else begin
            gpio_in_data <= gpio_pins_in;
            if (gpio_we) gpio_out <= gpio_wr_data;
        end
    end
endmodule


// =============================================================================
// 8. INTERRUPT CONTROLLER
// =============================================================================
module interrupt_ctrl (
    input  wire        clk,
    input  wire        reset,
    input  wire        irq_enable,
    input  wire        irq_ack,
    input  wire        rti,
    input  wire [31:0] return_addr,
    input  wire        ext_irq,
    output reg         irq,
    output wire [31:0] isr_addr,
    output reg  [31:0] ret_addr_out
);
    reg ext_irq_d;
    reg irq_pending;

    assign isr_addr = 32'h0000_0040;

    always @(posedge clk) begin
        if (reset) begin
            ext_irq_d    <= 1'b0;
            irq_pending  <= 1'b0;
            irq          <= 1'b0;
            ret_addr_out <= 32'b0;
        end else begin
            ext_irq_d <= ext_irq;

            // Rising edge detection
            if (ext_irq && !ext_irq_d)
                irq_pending <= 1'b1;

            // Issue IRQ when pending and enabled
            if (irq_pending && irq_enable && !irq) begin
                irq          <= 1'b1;
                ret_addr_out <= return_addr;
            end

            // Acknowledge clears pending
            if (irq_ack) begin
                irq_pending <= 1'b0;
                irq         <= 1'b0;
            end

            if (rti) irq <= 1'b0;
        end
    end
endmodule


// =============================================================================
// 9. PIPELINE REGISTERS
// =============================================================================
module if_id_reg (
    input  wire        clk, reset, flush, stall,
    input  wire [31:0] pc_in, instr_in,
    output reg  [31:0] pc_out, instr_out
);
    always @(posedge clk) begin
        if (reset || flush) begin
            pc_out    <= 32'b0;
            instr_out <= 32'hF000_0000; // NOP
        end else if (!stall) begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
        end
    end
endmodule

module id_ex_reg (
    input  wire        clk, reset, flush,
    input  wire [ 3:0] alu_op_in,
    input  wire        alu_src_in, reg_write_in, mem_read_in,
                       mem_write_in, mem_to_reg_in,
                       branch_in, jump_in, gpio_write_in, rti_in,
    input  wire [31:0] pc_in, op1_in, op2_in, imm_ext_in,
    input  wire [ 3:0] rd_in, rs1_in, rs2_in,
    output reg  [ 3:0] alu_op_out,
    output reg         alu_src_out, reg_write_out, mem_read_out,
                       mem_write_out, mem_to_reg_out,
                       branch_out, jump_out, gpio_write_out, rti_out,
    output reg  [31:0] pc_out, op1_out, op2_out, imm_ext_out,
    output reg  [ 3:0] rd_out, rs1_out, rs2_out
);
    always @(posedge clk) begin
        if (reset || flush) begin
            alu_op_out     <= 4'b1001; alu_src_out    <= 0;
            reg_write_out  <= 0;       mem_read_out   <= 0;
            mem_write_out  <= 0;       mem_to_reg_out <= 0;
            branch_out     <= 0;       jump_out       <= 0;
            gpio_write_out <= 0;       rti_out        <= 0;
            pc_out         <= 0;       op1_out        <= 0;
            op2_out        <= 0;       imm_ext_out    <= 0;
            rd_out         <= 0;       rs1_out        <= 0;
            rs2_out        <= 0;
        end else begin
            alu_op_out     <= alu_op_in;     alu_src_out    <= alu_src_in;
            reg_write_out  <= reg_write_in;  mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;  mem_to_reg_out <= mem_to_reg_in;
            branch_out     <= branch_in;     jump_out       <= jump_in;
            gpio_write_out <= gpio_write_in; rti_out        <= rti_in;
            pc_out         <= pc_in;         op1_out        <= op1_in;
            op2_out        <= op2_in;        imm_ext_out    <= imm_ext_in;
            rd_out         <= rd_in;         rs1_out        <= rs1_in;
            rs2_out        <= rs2_in;
        end
    end
endmodule


// =============================================================================
// 10. TOP LEVEL
// =============================================================================
module cortex_m3_top (
    input  wire        clk,
    input  wire        reset,
    input  wire        ext_irq,
    input  wire        irq_enable,
    input  wire [31:0] gpio_pins_in,
    output wire [31:0] gpio_out,
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_alu_result,
    output wire [31:0] dbg_reg_rd_data1
);
    // --- IF ---
    wire [31:0] pc_current, pc_plus4, pc_next_sel, if_instr;
    wire        pc_load, pc_stall;

    // --- IF/ID ---
    wire [31:0] id_pc, id_instr;

    // --- ID ---
    wire [ 3:0] id_opcode, id_rd, id_rs1, id_rs2;
    wire [15:0] id_imm;
    wire [31:0] id_imm_ext;
    wire [ 3:0] id_alu_op;
    wire        id_alu_src, id_reg_write, id_mem_read, id_mem_write;
    wire        id_mem_to_reg, id_branch, id_jump;
    wire        id_gpio_write, id_rti, id_is_nop;
    wire [31:0] rf_rd_data1, rf_rd_data2;

    // --- ID/EX ---
    wire [31:0] ex_pc, ex_op1, ex_op2, ex_imm_ext;
    wire [ 3:0] ex_rd, ex_rs1, ex_rs2, ex_alu_op;
    wire        ex_alu_src, ex_reg_write, ex_mem_read, ex_mem_write;
    wire        ex_mem_to_reg, ex_branch, ex_jump;
    wire        ex_gpio_write, ex_rti;

    // --- EX ---
    wire [31:0] alu_result, alu_op_b;
    wire        alu_flag_n, alu_flag_z, alu_flag_c, alu_flag_v;
    wire        branch_taken;
    reg  [31:0] fwd_op1, fwd_op2;

    // --- WB ---
    reg  [31:0] wb_result;
    reg  [ 3:0] wb_rd;
    reg         wb_reg_write;

    // --- MEM/GPIO/IRQ ---
    wire [31:0] dmem_rdata, gpio_in_data, isr_addr, ret_addr_out;
    wire        irq, irq_ack, rti_signal;

    // --- Hazard ---
    wire load_use_hazard, stall, if_id_flush, id_ex_flush;

    assign load_use_hazard = ex_mem_read &&
                             ((ex_rd==id_rs1)||(ex_rd==id_rs2)) &&
                             (ex_rd != 4'd0);
    assign stall       = load_use_hazard;
    assign pc_stall    = stall;
    assign if_id_flush = branch_taken || ex_jump || irq;
    assign id_ex_flush = stall;

    // PC mux (priority: IRQ > jump > branch > sequential)
    assign pc_load     = irq || ex_jump || branch_taken;
    assign pc_next_sel = irq          ? isr_addr             :
                         ex_jump      ? ex_imm_ext            :
                         branch_taken ? (ex_pc + ex_imm_ext)  :
                                        pc_plus4;

    // Submodule instantiations
    program_counter u_pc (
        .clk(clk), .reset(reset), .stall(pc_stall),
        .pc_load(pc_load), .pc_next(pc_next_sel),
        .pc(pc_current), .pc_plus4(pc_plus4)
    );

    instr_memory u_imem (
        .clk(clk), .addr(pc_current), .instr(if_instr)
    );

    if_id_reg u_if_id (
        .clk(clk), .reset(reset), .flush(if_id_flush), .stall(stall),
        .pc_in(pc_current), .instr_in(if_instr),
        .pc_out(id_pc), .instr_out(id_instr)
    );

    instr_decoder u_decoder (
        .instr(id_instr), .opcode(id_opcode), .rd(id_rd),
        .rs1(id_rs1), .rs2(id_rs2), .imm(id_imm), .imm_ext(id_imm_ext),
        .alu_op(id_alu_op), .alu_src(id_alu_src), .reg_write(id_reg_write),
        .mem_read(id_mem_read), .mem_write(id_mem_write),
        .mem_to_reg(id_mem_to_reg), .branch(id_branch), .jump(id_jump),
        .gpio_write(id_gpio_write), .rti(id_rti), .is_nop(id_is_nop)
    );

    register_file u_regfile (
        .clk(clk), .reset(reset),
        .rs1(id_rs1), .rd_data1(rf_rd_data1),
        .rs2(id_rs2), .rd_data2(rf_rd_data2),
        .we(wb_reg_write), .rd(wb_rd), .wr_data(wb_result)
    );

    id_ex_reg u_id_ex (
        .clk(clk), .reset(reset), .flush(id_ex_flush),
        .alu_op_in(id_alu_op), .alu_src_in(id_alu_src),
        .reg_write_in(id_reg_write), .mem_read_in(id_mem_read),
        .mem_write_in(id_mem_write), .mem_to_reg_in(id_mem_to_reg),
        .branch_in(id_branch), .jump_in(id_jump),
        .gpio_write_in(id_gpio_write), .rti_in(id_rti),
        .pc_in(id_pc), .op1_in(rf_rd_data1), .op2_in(rf_rd_data2),
        .imm_ext_in(id_imm_ext), .rd_in(id_rd),
        .rs1_in(id_rs1), .rs2_in(id_rs2),
        .alu_op_out(ex_alu_op), .alu_src_out(ex_alu_src),
        .reg_write_out(ex_reg_write), .mem_read_out(ex_mem_read),
        .mem_write_out(ex_mem_write), .mem_to_reg_out(ex_mem_to_reg),
        .branch_out(ex_branch), .jump_out(ex_jump),
        .gpio_write_out(ex_gpio_write), .rti_out(ex_rti),
        .pc_out(ex_pc), .op1_out(ex_op1), .op2_out(ex_op2),
        .imm_ext_out(ex_imm_ext), .rd_out(ex_rd),
        .rs1_out(ex_rs1), .rs2_out(ex_rs2)
    );

    // EX-to-EX forwarding
    always @(*) begin
        fwd_op1 = (wb_reg_write&&(wb_rd!=4'd0)&&(wb_rd==ex_rs1)) ? wb_result : ex_op1;
        fwd_op2 = (wb_reg_write&&(wb_rd!=4'd0)&&(wb_rd==ex_rs2)) ? wb_result : ex_op2;
    end

    assign alu_op_b     = ex_alu_src ? ex_imm_ext : fwd_op2;
    assign branch_taken = ex_branch && alu_flag_z;
    assign irq_ack      = irq;
    assign rti_signal   = ex_rti;

    alu u_alu (
        .op_a(fwd_op1), .op_b(alu_op_b), .alu_op(ex_alu_op),
        .result(alu_result), .flag_n(alu_flag_n), .flag_z(alu_flag_z),
        .flag_c(alu_flag_c), .flag_v(alu_flag_v)
    );

    data_memory u_dmem (
        .clk(clk), .reset(reset),
        .we(ex_mem_write), .re(ex_mem_read),
        .addr(alu_result), .wdata(fwd_op1), .rdata(dmem_rdata)
    );

    gpio u_gpio (
        .clk(clk), .reset(reset),
        .gpio_we(ex_gpio_write), .gpio_wr_data(fwd_op1),
        .gpio_in_data(gpio_in_data), .gpio_pins_in(gpio_pins_in),
        .gpio_out(gpio_out)
    );

    interrupt_ctrl u_irq (
        .clk(clk), .reset(reset),
        .irq_enable(irq_enable), .irq_ack(irq_ack),
        .rti(rti_signal), .return_addr(pc_plus4),
        .ext_irq(ext_irq), .irq(irq),
        .isr_addr(isr_addr), .ret_addr_out(ret_addr_out)
    );

    // Write back stage
    always @(posedge clk) begin
        if (reset) begin
            wb_result    <= 32'b0;
            wb_rd        <= 4'b0;
            wb_reg_write <= 1'b0;
        end else begin
            wb_rd        <= ex_rd;
            wb_reg_write <= ex_reg_write;
            wb_result    <= ex_mem_to_reg ? dmem_rdata : alu_result;
        end
    end

    assign dbg_pc            = pc_current;
    assign dbg_alu_result    = alu_result;
    assign dbg_reg_rd_data1  = rf_rd_data1;
endmodule


// =============================================================================
// 11. TESTBENCH
// =============================================================================
module testbench;

    reg         clk, reset, ext_irq, irq_enable;
    reg  [31:0] gpio_pins_in;
    wire [31:0] gpio_out, dbg_pc, dbg_alu_result, dbg_reg_rd_data1;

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

    // 10ns clock
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, testbench);

        reset=1; ext_irq=0; irq_enable=0;
        gpio_pins_in=32'hABCD1234;

        repeat(4) @(posedge clk);
        reset=0;
        $display("[%0t] Reset released", $time);

        repeat(3) @(posedge clk);
        irq_enable=1;
        $display("[%0t] Interrupts enabled", $time);

        repeat(10) @(posedge clk);

        $display("[%0t] Firing ext_irq", $time);
        ext_irq=1;
        @(posedge clk);
        ext_irq=0;

        repeat(8)  @(posedge clk);
        repeat(10) @(posedge clk);

        $display("[%0t] Simulation complete", $time);
        $finish;
    end

    always @(posedge clk) begin
        if (!reset)
            $display("t=%0t | PC=%h | ALU=%h | GPIO=%h",
                $time, dbg_pc, dbg_alu_result, gpio_out);
    end

endmodule
