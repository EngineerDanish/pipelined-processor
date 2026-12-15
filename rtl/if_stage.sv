// if_stage.sv
// Instruction fetch stage and IF/ID pipeline register of the pipelined processor.
//
// Each cycle the PC addresses the instruction memory (asynchronous read), and on
// the rising edge the instruction and its PC are captured in the IF/ID register.
//
// Control inputs, highest priority first:
//   rst      : PC = 0, IF/ID holds a bubble.
//   redirect : a taken branch or jump resolved in EX. PC = redirect_pc and the
//              instruction fetched this cycle (the wrong path) is replaced by a
//              bubble in IF/ID.
//   stall    : PC and IF/ID keep their values (load-use, divider busy, HALT).
//   otherwise: PC = PC + 4, IF/ID = fetched instruction.
// A bubble is a NOP (32'h0000_0000) with if_id_valid = 0.

module if_stage #(
    parameter IMEM_FILE = ""
) (
    input  logic        clk,
    input  logic        rst,            // synchronous, active high
    input  logic        stall,
    input  logic        redirect,
    input  logic [31:0] redirect_pc,

    output logic [31:0] pc,             // PC of the instruction being fetched
    output logic [31:0] if_id_instr,
    output logic [31:0] if_id_pc,
    output logic        if_id_valid
);

    logic [31:0] instr;

    instr_mem #(.INIT_FILE(IMEM_FILE)) u_imem (
        .addr  (pc),
        .instr (instr)
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            pc          <= 32'd0;
            if_id_instr <= 32'd0;
            if_id_pc    <= 32'd0;
            if_id_valid <= 1'b0;
        end else if (redirect) begin
            pc          <= redirect_pc;
            if_id_instr <= 32'd0;           // squash the wrong-path instruction
            if_id_pc    <= 32'd0;
            if_id_valid <= 1'b0;
        end else if (!stall) begin
            pc          <= pc + 32'd4;
            if_id_instr <= instr;
            if_id_pc    <= pc;
            if_id_valid <= 1'b1;
        end
        // stall: hold everything
    end

endmodule
