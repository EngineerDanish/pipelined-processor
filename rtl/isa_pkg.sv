// isa_pkg.sv
// Shared definitions for the single-cycle processor: opcodes and ALU operations.
// Encodings follow docs/isa_spec.md.
package isa_pkg;

    // Opcodes, instruction bits [31:26]
    localparam logic [5:0] OP_NOP   = 6'h00;
    localparam logic [5:0] OP_ADD   = 6'h01;
    localparam logic [5:0] OP_SUB   = 6'h02;
    localparam logic [5:0] OP_MUL   = 6'h03;
    localparam logic [5:0] OP_DIV   = 6'h04;
    localparam logic [5:0] OP_AND   = 6'h08;
    localparam logic [5:0] OP_OR    = 6'h09;
    localparam logic [5:0] OP_XOR   = 6'h0A;
    localparam logic [5:0] OP_NOT   = 6'h0B;
    localparam logic [5:0] OP_SLL   = 6'h10;
    localparam logic [5:0] OP_SRL   = 6'h11;
    localparam logic [5:0] OP_SRA   = 6'h12;
    localparam logic [5:0] OP_LOAD  = 6'h18;
    localparam logic [5:0] OP_STORE = 6'h19;
    localparam logic [5:0] OP_MOV   = 6'h1A;
    localparam logic [5:0] OP_JUMP  = 6'h20;
    localparam logic [5:0] OP_BEQ   = 6'h21;
    localparam logic [5:0] OP_BNE   = 6'h22;
    localparam logic [5:0] OP_HALT  = 6'h3F;

    // Operations the ALU can perform
    typedef enum logic [3:0] {
        ALU_ADD,
        ALU_SUB,
        ALU_MUL,
        ALU_DIV,
        ALU_AND,
        ALU_OR,
        ALU_XOR,
        ALU_NOT,
        ALU_SLL,
        ALU_SRL,
        ALU_SRA
    } alu_op_t;

endpackage