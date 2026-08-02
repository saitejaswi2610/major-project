// =============================================================================
// Module  : cortex_m3_top
// Project : ARM Cortex-M3 Inspired Processor
// Description:
//   Top-level integration of all processor sub-modules.
//
//   Pipeline stages:
//     IF  — Instruction Fetch   (program counter + instruction memory)
//     ID  — Instruction Decode  (decoder + register file read)
//     EX  — Execute             (ALU + branch resolution)
//     MEM — Memory Access       (data memory + GPIO write)
//     WB  — Write Back          (result written to register file)
//
//   The design is a 2-stage pipeline (IF/ID → EX/MEM/WB in one stage) to keep
//   the implementation approachable while still showing pipelining concepts via
//   the IF/ID and ID/EX pipeline registers.
//
//   Hazard handling:
//     - Load-use hazard: one bubble inserted when EX stage is a load and
//       the immediately following instruction reads the same register.
//     - Branch / jump / IRQ: the IF/ID register is flushed to NOP.
//
//   Forwarding:
//     - EX-to-EX forwarding for ALU-to-ALU dependency (no stall needed).
// =============================================================================


module cortex_m3_top (
    input  wire        clk,
    input  wire        reset,
    // External interrupt
    input  wire        ext_irq,
    input  wire        irq_enable,    // Global IE bit (could be a CSR in full impl)
    // GPIO pins
    input  wire [31:0] gpio_pins_in,
    output wire [31:0] gpio_out,
    // Debug / observation ports
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_alu_result,
    output wire [31:0] dbg_reg_rd_data1
);

    // =========================================================================
    // Internal wires / registers
    // =========================================================================

    // ---- PC / IF stage ----
    wire [31:0] pc_current;
    wire [31:0] pc_plus4;
    wire [31:0] pc_next_sel;    // Muxed PC next
    wire        pc_load;
    wire        pc_stall;
    wire [31:0] if_instr;       // Instruction from memory

    // ---- IF/ID pipeline register outputs ----
    wire [31:0] id_pc;
    wire [31:0] id_instr;

    // ---- ID stage (decode) ----
    wire [ 3:0] id_opcode;
    wire [ 3:0] id_rd, id_rs1, id_rs2;
    wire [15:0] id_imm;
    wire [31:0] id_imm_ext;
    wire [ 3:0] id_alu_op;
    wire        id_alu_src;
    wire        id_reg_write;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire        id_jump;
    wire        id_gpio_write;
    wire        id_rti;
    wire        id_is_nop;

    wire [31:0] rf_rd_data1;    // Register file read data
    wire [31:0] rf_rd_data2;

    // ---- ID/EX pipeline register outputs ----
    wire [31:0] ex_pc;
    wire [31:0] ex_op1, ex_op2;
    wire [31:0] ex_imm_ext;
    wire [ 3:0] ex_rd, ex_rs1, ex_rs2;
    wire [ 3:0] ex_alu_op;
    wire        ex_alu_src;
    wire        ex_reg_write;
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_mem_to_reg;
    wire        ex_branch;
    wire        ex_jump;
    wire        ex_gpio_write;
    wire        ex_rti;

    // ---- EX stage ----
    wire [31:0] alu_op_b;           // ALU operand B (reg or imm)
    wire [31:0] alu_result;
    wire        alu_flag_n, alu_flag_z, alu_flag_c, alu_flag_v;
    wire        branch_taken;

    // ---- Forwarding ----
    reg  [31:0] fwd_op1, fwd_op2;  // Forwarded operands

    // ---- WB stage (previous cycle result for forwarding) ----
    reg  [31:0] wb_result;
    reg  [ 3:0] wb_rd;
    reg         wb_reg_write;

    // ---- MEM stage ----
    wire [31:0] dmem_rdata;

    // ---- GPIO ----
    wire [31:0] gpio_in_data;

    // ---- Interrupt controller ----
    wire        irq;
    wire [31:0] isr_addr;
    wire [31:0] ret_addr_out;
    wire        irq_ack;
    wire        rti_signal;

    // ---- Hazard / flush / stall ----
    wire        load_use_hazard;
    wire        if_id_flush;
    wire        id_ex_flush;
    wire        stall;

    // =========================================================================
    // Hazard Detection
    // =========================================================================
    // Load-use: EX stage is a LOAD and the next instruction reads that register
    assign load_use_hazard = ex_mem_read &&
                             ((ex_rd == id_rs1) || (ex_rd == id_rs2)) &&
                             (ex_rd != 4'd0);

    assign stall       = load_use_hazard;
    assign pc_stall    = stall;

    // Flush IF/ID on branch taken, jump, or IRQ
    assign if_id_flush = branch_taken || ex_jump || irq;
    // Flush ID/EX on load-use stall (insert bubble)
    assign id_ex_flush = stall;

    // =========================================================================
    // IF Stage — Program Counter & Instruction Memory
    // =========================================================================

    // PC next address mux priority: IRQ > jump > branch > sequential
    assign pc_load    = irq || ex_jump || branch_taken;

    assign pc_next_sel = irq         ? isr_addr :
                         ex_jump     ? ex_imm_ext :
                         branch_taken ? (ex_pc + ex_imm_ext) :
                                        pc_plus4;

    program_counter #(
        .RESET_VECTOR(32'h0000_0000),
        .ISR_VECTOR  (32'h0000_0040)
    ) u_pc (
        .clk     (clk),
        .reset   (reset),
        .stall   (pc_stall),
        .pc_load (pc_load),
        .pc_next (pc_next_sel),
        .pc      (pc_current),
        .pc_plus4(pc_plus4)
    );

    instr_memory u_imem (
        .clk  (clk),
        .addr (pc_current),
        .instr(if_instr)
    );

    // =========================================================================
    // IF/ID Pipeline Register
    // =========================================================================
    if_id_reg u_if_id (
        .clk      (clk),
        .reset    (reset),
        .flush    (if_id_flush),
        .stall    (stall),
        .pc_in    (pc_current),
        .instr_in (if_instr),
        .pc_out   (id_pc),
        .instr_out(id_instr)
    );

    // =========================================================================
    // ID Stage — Decode & Register File Read
    // =========================================================================
    instr_decoder u_decoder (
        .instr      (id_instr),
        .opcode     (id_opcode),
        .rd         (id_rd),
        .rs1        (id_rs1),
        .rs2        (id_rs2),
        .imm        (id_imm),
        .imm_ext    (id_imm_ext),
        .alu_op     (id_alu_op),
        .alu_src    (id_alu_src),
        .reg_write  (id_reg_write),
        .mem_read   (id_mem_read),
        .mem_write  (id_mem_write),
        .mem_to_reg (id_mem_to_reg),
        .branch     (id_branch),
        .jump       (id_jump),
        .gpio_write (id_gpio_write),
        .rti        (id_rti),
        .is_nop     (id_is_nop)
    );

    // WB writes back to register file
    register_file u_regfile (
        .clk      (clk),
        .reset    (reset),
        .rs1      (id_rs1),
        .rd_data1 (rf_rd_data1),
        .rs2      (id_rs2),
        .rd_data2 (rf_rd_data2),
        .we       (wb_reg_write),
        .rd       (wb_rd),
        .wr_data  (wb_result)
    );

    // =========================================================================
    // ID/EX Pipeline Register
    // =========================================================================
    id_ex_reg u_id_ex (
        .clk           (clk),
        .reset         (reset),
        .flush         (id_ex_flush),
        // Control inputs
        .alu_op_in     (id_alu_op),
        .alu_src_in    (id_alu_src),
        .reg_write_in  (id_reg_write),
        .mem_read_in   (id_mem_read),
        .mem_write_in  (id_mem_write),
        .mem_to_reg_in (id_mem_to_reg),
        .branch_in     (id_branch),
        .jump_in       (id_jump),
        .gpio_write_in (id_gpio_write),
        .rti_in        (id_rti),
        // Data inputs
        .pc_in         (id_pc),
        .op1_in        (rf_rd_data1),
        .op2_in        (rf_rd_data2),
        .imm_ext_in    (id_imm_ext),
        .rd_in         (id_rd),
        .rs1_in        (id_rs1),
        .rs2_in        (id_rs2),
        // Control outputs
        .alu_op_out    (ex_alu_op),
        .alu_src_out   (ex_alu_src),
        .reg_write_out (ex_reg_write),
        .mem_read_out  (ex_mem_read),
        .mem_write_out (ex_mem_write),
        .mem_to_reg_out(ex_mem_to_reg),
        .branch_out    (ex_branch),
        .jump_out      (ex_jump),
        .gpio_write_out(ex_gpio_write),
        .rti_out       (ex_rti),
        // Data outputs
        .pc_out        (ex_pc),
        .op1_out       (ex_op1),
        .op2_out       (ex_op2),
        .imm_ext_out   (ex_imm_ext),
        .rd_out        (ex_rd),
        .rs1_out       (ex_rs1),
        .rs2_out       (ex_rs2)
    );

    // =========================================================================
    // EX Stage — Forwarding + ALU
    // =========================================================================

    // EX-to-EX forwarding: if previous WB writes to a register this instr reads
    always @(*) begin
        // Forward op1
        if (wb_reg_write && (wb_rd != 4'd0) && (wb_rd == ex_rs1))
            fwd_op1 = wb_result;
        else
            fwd_op1 = ex_op1;

        // Forward op2
        if (wb_reg_write && (wb_rd != 4'd0) && (wb_rd == ex_rs2))
            fwd_op2 = wb_result;
        else
            fwd_op2 = ex_op2;
    end

    // ALU operand B: register value or sign-extended immediate
    assign alu_op_b = ex_alu_src ? ex_imm_ext : fwd_op2;

    alu u_alu (
        .op_a    (fwd_op1),
        .op_b    (alu_op_b),
        .alu_op  (ex_alu_op),
        .result  (alu_result),
        .flag_n  (alu_flag_n),
        .flag_z  (alu_flag_z),
        .flag_c  (alu_flag_c),
        .flag_v  (alu_flag_v)
    );

    // Branch taken when BEQ and zero flag set (rs1 == rs2 after SUB)
    assign branch_taken = ex_branch && alu_flag_z;

    // IRQ acknowledgement: CPU sees irq on this cycle
    assign irq_ack   = irq;
    assign rti_signal = ex_rti;

    // =========================================================================
    // MEM Stage — Data Memory & GPIO
    // =========================================================================
    data_memory u_dmem (
        .clk   (clk),
        .reset (reset),
        .we    (ex_mem_write),
        .re    (ex_mem_read),
        .addr  (alu_result),
        .wdata (fwd_op1),       // STR: rs1 data is the write data
        .rdata (dmem_rdata)
    );

    gpio u_gpio (
        .clk         (clk),
        .reset       (reset),
        .gpio_we     (ex_gpio_write),
        .gpio_wr_data(fwd_op1),
        .gpio_in_data(gpio_in_data),
        .gpio_pins_in(gpio_pins_in),
        .gpio_out    (gpio_out)
    );

    // =========================================================================
    // Interrupt Controller
    // =========================================================================
    interrupt_ctrl #(
        .ISR_VECTOR(32'h0000_0040)
    ) u_irq_ctrl (
        .clk         (clk),
        .reset       (reset),
        .irq_enable  (irq_enable),
        .irq_ack     (irq_ack),
        .rti         (rti_signal),
        .return_addr (pc_plus4),   // Save PC+4 as the return address
        .ext_irq     (ext_irq),
        .irq         (irq),
        .isr_addr    (isr_addr),
        .ret_addr_out(ret_addr_out)
    );

    // =========================================================================
    // WB Stage — Write Back (registered for next cycle forwarding)
    // =========================================================================
    always @(posedge clk) begin
        if (reset) begin
            wb_result    <= 32'b0;
            wb_rd        <= 4'b0;
            wb_reg_write <= 1'b0;
        end else begin
            wb_rd        <= ex_rd;
            wb_reg_write <= ex_reg_write;
            // Choose between ALU result and memory data
            wb_result    <= ex_mem_to_reg ? dmem_rdata : alu_result;
        end
    end

    // =========================================================================
    // Debug outputs
    // =========================================================================
    assign dbg_pc          = pc_current;
    assign dbg_alu_result  = alu_result;
    assign dbg_reg_rd_data1 = rf_rd_data1;

endmodule
