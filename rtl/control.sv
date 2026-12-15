// control.sv
// Main decoder for the single-cycle processor.
// Turns the 6-bit opcode into the control signals that steer the datapath.
// Undefined opcodes produce all-zero controls, so they execute as NOP.

module control
    import isa_pkg::*;
(
    input  logic [5:0] opcode,

    output logic       reg_write,    // write a result to the register file
    output logic       dest_is_rd,   // 1: destination is rd [15:11], 0: rt [20:16]
    output logic       alu_src_imm,  // 1: ALU input b is the immediate, 0: register rt
    output alu_op_t    alu_op,       // operation for the ALU
    output logic       mem_write,    // STORE
    output logic       mem_to_reg,   // LOAD: write data memory output to the register
    output logic       branch_eq,    // BEQ
    output logic       branch_ne,    // BNE
    output logic       jump,         // JUMP
    output logic       halt          // HALT
);

    always_comb begin
        // Defaults: do nothing (this is also the NOP / undefined-opcode behaviour)
        reg_write   = 1'b0;
        dest_is_rd  = 1'b0;
        alu_src_imm = 1'b0;
        alu_op      = ALU_ADD;
        mem_write   = 1'b0;
        mem_to_reg  = 1'b0;
        branch_eq   = 1'b0;
        branch_ne   = 1'b0;
        jump        = 1'b0;
        halt        = 1'b0;

        case (opcode)
            // R-format: rd = rs1 op rt
            OP_ADD: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_ADD; end
            OP_SUB: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_SUB; end
            OP_MUL: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_MUL; end
            OP_DIV: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_DIV; end
            OP_AND: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_AND; end
            OP_OR:  begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_OR;  end
            OP_XOR: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_XOR; end
            OP_NOT: begin reg_write = 1; dest_is_rd = 1; alu_op = ALU_NOT; end

            // Shifts: rt = rs1 shifted by imm[4:0]
            OP_SLL: begin reg_write = 1; alu_src_imm = 1; alu_op = ALU_SLL; end
            OP_SRL: begin reg_write = 1; alu_src_imm = 1; alu_op = ALU_SRL; end
            OP_SRA: begin reg_write = 1; alu_src_imm = 1; alu_op = ALU_SRA; end

            // Memory: address = rs1 + sext(imm16)
            OP_LOAD:  begin reg_write = 1; alu_src_imm = 1; mem_to_reg = 1; end
            OP_STORE: begin alu_src_imm = 1; mem_write = 1; end

            // MOV: rt = rs1 + sext(imm16)
            OP_MOV:   begin reg_write = 1; alu_src_imm = 1; end

            // Control flow
            OP_JUMP: jump      = 1;
            OP_BEQ:  branch_eq = 1;
            OP_BNE:  branch_ne = 1;
            OP_HALT: halt      = 1;

            default: ;   // OP_NOP and undefined opcodes: all controls stay 0
        endcase
    end

endmodule