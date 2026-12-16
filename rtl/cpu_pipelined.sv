// cpu_pipelined.sv
// Top level of the 5-stage pipelined 32-bit processor: IF, ID, EX, MEM, WB.
//
// Hazard handling:
//   - forwarding from EX/MEM and MEM/WB to EX (P7),
//   - one-cycle load-use stall (P8),
//   - iterative divider: a DIV stays in EX for 34 extra cycles (P8),
//   - BEQ, BNE and JUMP resolve in EX, predicted not taken: when taken, the two
//     younger instructions in IF and ID are flushed (2-cycle penalty) (P9).
// HALT: when HALT reaches EX, fetch is redirected back to the HALT address and
// stopped, and the instructions behind HALT are squashed. The processor reports
// halted when HALT leaves WB, so every older instruction has completed.

module cpu_pipelined
    import isa_pkg::*;
#(
    parameter IMEM_FILE = "",
    parameter DMEM_FILE = ""
) (
    input  logic        clk,
    input  logic        rst,            // synchronous, active high

    // Status and performance counters
    output logic        halted,
    output logic [31:0] pc_out,         // after HALT this is the HALT address
    output logic [31:0] cycle_count,
    output logic [31:0] instr_count,    // instructions completed (reached WB)

    // Debug port: read any register (used by the board display)
    input  logic [4:0]  dbg_reg_addr,
    output logic [31:0] dbg_reg_data
);

    // Pipeline control (driven in the EX section)
    logic        stall_if;              // hold PC and IF/ID
    logic        flush_id_ex;           // put a bubble into ID/EX
    logic        redirect;              // change the PC to redirect_pc
    logic [31:0] redirect_pc;
    logic        halting;               // HALT has passed EX: fetch stays stopped
    logic        load_use;              // LOAD in EX, its result needed in ID
    logic        div_stall;             // DIV in EX, divider not finished

    // ================================================================ IF
    logic [31:0] pc, if_id_instr, if_id_pc;
    logic        if_id_valid;

    if_stage #(.IMEM_FILE(IMEM_FILE)) u_if (
        .clk         (clk),
        .rst         (rst),
        .stall       (stall_if),
        .redirect    (redirect),
        .redirect_pc (redirect_pc),
        .pc          (pc),
        .if_id_instr (if_id_instr),
        .if_id_pc    (if_id_pc),
        .if_id_valid (if_id_valid)
    );

    // ================================================================ ID
    logic [5:0]  opcode;
    logic [4:0]  id_rs1, id_rt, id_rd, id_waddr;
    logic [31:0] id_imm, id_jump_target, id_rdata1, id_rdata2;

    assign opcode         = if_id_instr[31:26];
    assign id_rs1         = if_id_instr[25:21];
    assign id_rt          = if_id_instr[20:16];
    assign id_rd          = if_id_instr[15:11];
    assign id_imm         = {{16{if_id_instr[15]}}, if_id_instr[15:0]};
    assign id_jump_target = {4'b0000, if_id_instr[25:0], 2'b00};

    logic    c_reg_write, c_dest_is_rd, c_alu_src_imm, c_mem_write, c_mem_to_reg;
    logic    c_branch_eq, c_branch_ne, c_jump, c_halt;
    alu_op_t c_alu_op;

    control u_ctrl (
        .opcode      (opcode),
        .reg_write   (c_reg_write),
        .dest_is_rd  (c_dest_is_rd),
        .alu_src_imm (c_alu_src_imm),
        .alu_op      (c_alu_op),
        .mem_write   (c_mem_write),
        .mem_to_reg  (c_mem_to_reg),
        .branch_eq   (c_branch_eq),
        .branch_ne   (c_branch_ne),
        .jump        (c_jump),
        .halt        (c_halt)
    );

    assign id_waddr = c_dest_is_rd ? id_rd : id_rt;

    // rt is a source for R-format, STORE and branches; for the other formats it
    // is the destination, so it must not trigger a load-use stall.
    logic id_uses_rt;
    assign id_uses_rt = c_dest_is_rd | c_mem_write | c_branch_eq | c_branch_ne;

    // Write port signals come from the MEM/WB register (WB stage)
    logic        mem_wb_valid, mem_wb_reg_write, mem_wb_halt;
    logic [4:0]  mem_wb_waddr;
    logic [31:0] mem_wb_wdata;

    regfile u_rf (
        .clk      (clk),
        .rst      (rst),
        .raddr1   (id_rs1),
        .rdata1   (id_rdata1),
        .raddr2   (id_rt),
        .rdata2   (id_rdata2),
        .we       (mem_wb_valid & mem_wb_reg_write),
        .waddr    (mem_wb_waddr),
        .wdata    (mem_wb_wdata),
        .dbg_addr (dbg_reg_addr),
        .dbg_data (dbg_reg_data)
    );

    // ================================================================ ID/EX register
    logic        id_ex_valid, id_ex_reg_write, id_ex_alu_src_imm;
    logic        id_ex_mem_write, id_ex_mem_to_reg;
    logic        id_ex_branch_eq, id_ex_branch_ne, id_ex_jump, id_ex_halt;
    alu_op_t     id_ex_alu_op;
    logic [4:0]  id_ex_rs1, id_ex_rt, id_ex_waddr;
    logic [31:0] id_ex_pc, id_ex_rdata1, id_ex_rdata2, id_ex_imm, id_ex_jump_target;

    // Load-use hazard (P8): the LOAD now in EX has its data only at the end of MEM,
    // one cycle too late for forwarding to the instruction now in ID. Stall that
    // instruction for one cycle; then the data is forwarded from MEM/WB.
    assign load_use = id_ex_valid && id_ex_mem_to_reg && (id_ex_waddr != 5'd0) &&
                      if_id_valid &&
                      ((id_ex_waddr == id_rs1) || (id_uses_rt && (id_ex_waddr == id_rt)));

    always_ff @(posedge clk) begin
        if (rst || flush_id_ex) begin
            // bubble: invalid, and every control signal that changes state is 0
            id_ex_valid       <= 1'b0;
            id_ex_reg_write   <= 1'b0;
            id_ex_mem_write   <= 1'b0;
            id_ex_mem_to_reg  <= 1'b0;
            id_ex_branch_eq   <= 1'b0;
            id_ex_branch_ne   <= 1'b0;
            id_ex_jump        <= 1'b0;
            id_ex_halt        <= 1'b0;
            id_ex_alu_src_imm <= 1'b0;
            id_ex_alu_op      <= ALU_ADD;
            id_ex_rs1         <= 5'd0;
            id_ex_rt          <= 5'd0;
            id_ex_waddr       <= 5'd0;
            id_ex_pc          <= 32'd0;
            id_ex_rdata1      <= 32'd0;
            id_ex_rdata2      <= 32'd0;
            id_ex_imm         <= 32'd0;
            id_ex_jump_target <= 32'd0;
        end else if (!div_stall) begin
            // controls are gated with valid so a bubble in IF/ID stays a bubble
            id_ex_valid       <= if_id_valid;
            id_ex_reg_write   <= c_reg_write  & if_id_valid;
            id_ex_mem_write   <= c_mem_write  & if_id_valid;
            id_ex_mem_to_reg  <= c_mem_to_reg & if_id_valid;
            id_ex_branch_eq   <= c_branch_eq  & if_id_valid;
            id_ex_branch_ne   <= c_branch_ne  & if_id_valid;
            id_ex_jump        <= c_jump       & if_id_valid;
            id_ex_halt        <= c_halt       & if_id_valid;
            id_ex_alu_src_imm <= c_alu_src_imm;
            id_ex_alu_op      <= c_alu_op;
            id_ex_rs1         <= id_rs1;
            id_ex_rt          <= id_rt;
            id_ex_waddr       <= id_waddr;
            id_ex_pc          <= if_id_pc;
            id_ex_rdata1      <= id_rdata1;
            id_ex_rdata2      <= id_rdata2;
            id_ex_imm         <= id_imm;
            id_ex_jump_target <= id_jump_target;
        end
    end

    // ================================================================ EX
    // EX/MEM outputs are declared here because forwarding reads them
    logic        ex_mem_valid, ex_mem_reg_write, ex_mem_mem_write, ex_mem_mem_to_reg, ex_mem_halt;
    logic [4:0]  ex_mem_waddr;
    logic [31:0] ex_mem_result, ex_mem_store_data;

    logic [31:0] ex_a, ex_rt_val, ex_b, ex_alu_y, ex_result;

    // Forwarding (P7). A source register written by an older instruction that has
    // not reached the register file yet is taken from the pipeline instead:
    //   EX/MEM (1 instruction ahead) has priority, because it is the newest value,
    //   then MEM/WB (2 ahead). 3 ahead is covered by the register file write-through.
    // R0 is never forwarded. A LOAD in EX/MEM is never forwarded from here: its data
    // only exists in MEM, and P8 stalls the reader for one cycle so it uses MEM/WB.
    logic fwd_a_mem, fwd_a_wb, fwd_b_mem, fwd_b_wb;

    assign fwd_a_mem = ex_mem_valid && ex_mem_reg_write && (ex_mem_waddr != 5'd0) &&
                       (ex_mem_waddr == id_ex_rs1);
    assign fwd_a_wb  = mem_wb_valid && mem_wb_reg_write && (mem_wb_waddr != 5'd0) &&
                       (mem_wb_waddr == id_ex_rs1);
    assign fwd_b_mem = ex_mem_valid && ex_mem_reg_write && (ex_mem_waddr != 5'd0) &&
                       (ex_mem_waddr == id_ex_rt);
    assign fwd_b_wb  = mem_wb_valid && mem_wb_reg_write && (mem_wb_waddr != 5'd0) &&
                       (mem_wb_waddr == id_ex_rt);

    assign ex_a      = fwd_a_mem ? ex_mem_result :
                       fwd_a_wb  ? mem_wb_wdata  : id_ex_rdata1;
    assign ex_rt_val = fwd_b_mem ? ex_mem_result :
                       fwd_b_wb  ? mem_wb_wdata  : id_ex_rdata2;

    assign ex_b = id_ex_alu_src_imm ? id_ex_imm : ex_rt_val;

    alu u_alu (
        .a  (ex_a),
        .b  (ex_b),
        .op (id_ex_alu_op),
        .y  (ex_alu_y)
    );

    // Iterative divider (P8). A DIV starts the divider when it enters EX and stays
    // in EX until done (34 cycles); the stages behind it are held and a bubble
    // goes into EX/MEM each cycle. The operands are latched at start, so the
    // forwarded values only need to be right in the first cycle.
    logic        ex_is_div, div_start, div_busy, div_done;
    logic [31:0] div_quotient;

    assign ex_is_div = id_ex_valid && (id_ex_alu_op == ALU_DIV);
    assign div_start = ex_is_div && !div_busy && !div_done;
    assign div_stall = ex_is_div && !div_done;

    divider_iter u_div (
        .clk      (clk),
        .rst      (rst),
        .start    (div_start),
        .dividend (ex_a),
        .divisor  (ex_b),
        .busy     (div_busy),
        .done     (div_done),
        .quotient (div_quotient)
    );

    assign ex_result = ex_is_div ? div_quotient : ex_alu_y;

    // Branches and jumps (P9). Resolved in EX with the forwarded operands.
    // Fetch is predicted not taken (PC + 4); on a taken branch, a jump or HALT the
    // PC is redirected, IF/ID is squashed (inside if_stage) and ID/EX gets a bubble.
    // Branch target = address of the branch + offset * 4 (ISA spec).
    logic ex_taken;
    assign ex_taken = (id_ex_branch_eq && (ex_a == ex_rt_val)) ||
                      (id_ex_branch_ne && (ex_a != ex_rt_val));

    assign redirect = ex_taken || id_ex_jump || id_ex_halt;

    always_comb begin
        if (id_ex_halt)
            redirect_pc = id_ex_pc;                            // stay on HALT
        else if (id_ex_jump)
            redirect_pc = id_ex_jump_target;
        else
            redirect_pc = id_ex_pc + {id_ex_imm[29:0], 2'b00};  // taken branch
    end

    // Stalls and flushes
    //   load-use : hold PC and IF/ID, bubble into ID/EX
    //   div_stall: hold PC, IF/ID and ID/EX, bubble into EX/MEM
    assign stall_if    = halting || load_use || div_stall;
    assign flush_id_ex = (redirect || halting || load_use) && !div_stall;

    always_ff @(posedge clk) begin
        if (rst)
            halting <= 1'b0;
        else if (id_ex_halt)
            halting <= 1'b1;
    end

    // ================================================================ EX/MEM register
    always_ff @(posedge clk) begin
        if (rst || div_stall) begin
            ex_mem_valid      <= 1'b0;
            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
            ex_mem_mem_to_reg <= 1'b0;
            ex_mem_halt       <= 1'b0;
            ex_mem_waddr      <= 5'd0;
            ex_mem_result     <= 32'd0;
            ex_mem_store_data <= 32'd0;
        end else begin
            ex_mem_valid      <= id_ex_valid;
            ex_mem_reg_write  <= id_ex_reg_write;
            ex_mem_mem_write  <= id_ex_mem_write;
            ex_mem_mem_to_reg <= id_ex_mem_to_reg;
            ex_mem_halt       <= id_ex_halt;
            ex_mem_waddr      <= id_ex_waddr;
            ex_mem_result     <= ex_result;
            ex_mem_store_data <= ex_rt_val;
        end
    end

    // ================================================================ MEM
    logic [31:0] dmem_rdata;

    data_mem #(.INIT_FILE(DMEM_FILE)) u_dmem (
        .clk   (clk),
        .we    (ex_mem_valid & ex_mem_mem_write),
        .addr  (ex_mem_result),
        .wdata (ex_mem_store_data),
        .rdata (dmem_rdata)
    );

    // ================================================================ MEM/WB register
    always_ff @(posedge clk) begin
        if (rst) begin
            mem_wb_valid     <= 1'b0;
            mem_wb_reg_write <= 1'b0;
            mem_wb_halt      <= 1'b0;
            mem_wb_waddr     <= 5'd0;
            mem_wb_wdata     <= 32'd0;
        end else begin
            mem_wb_valid     <= ex_mem_valid;
            mem_wb_reg_write <= ex_mem_reg_write;
            mem_wb_halt      <= ex_mem_halt;
            mem_wb_waddr     <= ex_mem_waddr;
            mem_wb_wdata     <= ex_mem_mem_to_reg ? dmem_rdata : ex_mem_result;
        end
    end

    // ================================================================ WB and counters
    always_ff @(posedge clk) begin
        if (rst) begin
            halted      <= 1'b0;
            cycle_count <= 32'd0;
            instr_count <= 32'd0;
        end else if (!halted) begin
            cycle_count <= cycle_count + 32'd1;
            if (mem_wb_valid)
                instr_count <= instr_count + 32'd1;
            if (mem_wb_valid && mem_wb_halt)
                halted <= 1'b1;
        end
    end

    assign pc_out = pc;

endmodule