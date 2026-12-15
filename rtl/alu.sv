// alu.sv
// 32-bit ALU for the pipelined processor. Fully combinational.
// For shifts, the shift amount is b[4:0] (the datapath feeds the immediate into b).
// MUL returns the low 32 bits of the product.
// DIV is not computed here: the EX stage takes the quotient from divider_iter,
// which needs 34 cycles. The ALU returns 0 for ALU_DIV.

module alu
    import isa_pkg::*;
(
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  alu_op_t     op,
    output logic [31:0] y
);

    always_comb begin
        case (op)
            ALU_ADD: y = a + b;
            ALU_SUB: y = a - b;
            ALU_MUL: y = a * b;                       // low 32 bits
            ALU_AND: y = a & b;
            ALU_OR:  y = a | b;
            ALU_XOR: y = a ^ b;
            ALU_NOT: y = ~a;
            ALU_SLL: y = a << b[4:0];
            ALU_SRL: y = a >> b[4:0];
            ALU_SRA: y = $signed(a) >>> b[4:0];
            default: y = 32'd0;                       // includes ALU_DIV
        endcase
    end

endmodule
