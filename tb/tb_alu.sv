// tb_alu.sv
// Self-checking testbench for alu.sv (pipelined version, no divider).
// Prints each failure and a final PASS/FAIL summary.

`timescale 1ns / 1ps

module tb_alu;
    import isa_pkg::*;

    logic [31:0] a, b, y;
    alu_op_t     op;
    int          errors = 0;
    int          tests  = 0;

    alu dut (.a(a), .b(b), .op(op), .y(y));

    task automatic check(input alu_op_t t_op, input logic [31:0] t_a, t_b, expected);
        op = t_op; a = t_a; b = t_b;
        #10;
        tests++;
        if (y !== expected) begin
            errors++;
            $display("FAIL: %s a=%h b=%h  got %h  expected %h", t_op.name(), t_a, t_b, y, expected);
        end
    endtask

    initial begin
        // Arithmetic
        check(ALU_ADD, 32'd5,          32'd7,          32'd12);
        check(ALU_ADD, 32'hFFFF_FFFF,  32'd1,          32'd0);          // wraps
        check(ALU_ADD, 32'h7FFF_FFFF,  32'd1,          32'h8000_0000);  // overflow wraps
        check(ALU_SUB, 32'd5,          32'd7,          32'hFFFF_FFFE);  // -2
        check(ALU_SUB, 32'h8000_0000,  32'd1,          32'h7FFF_FFFF);
        check(ALU_MUL, 32'd6,          32'd7,          32'd42);
        check(ALU_MUL, 32'hFFFF_FFFD,  32'd4,          32'hFFFF_FFF4);  // -3 * 4 = -12
        check(ALU_MUL, 32'h0001_0000,  32'h0001_0000,  32'd0);          // low 32 bits only
        check(ALU_MUL, 32'h1234_5678,  32'h0000_0010,  32'h2345_6780);
        
        // DIV is handled by divider_iter in the pipelined design (tb_divider_iter.sv)
        check(ALU_DIV, 32'd100,        32'd7,          32'd0);

        // Logic
        check(ALU_AND, 32'hF0F0_F0F0,  32'hFF00_FF00,  32'hF000_F000);
        check(ALU_OR,  32'hF0F0_F0F0,  32'h0F0F_0000,  32'hFFFF_F0F0);
        check(ALU_XOR, 32'hFFFF_0000,  32'hFF00_FF00,  32'h00FF_FF00);
        check(ALU_NOT, 32'h0000_FFFF,  32'd0,          32'hFFFF_0000);

        // Shifts (shift amount in b[4:0])
        check(ALU_SLL, 32'h0000_0001,  32'd4,          32'h0000_0010);
        check(ALU_SLL, 32'h8000_0001,  32'd1,          32'h0000_0002);
        check(ALU_SRL, 32'h8000_0000,  32'd4,          32'h0800_0000);  // zeros in
        check(ALU_SRA, 32'h8000_0000,  32'd4,          32'hF800_0000);  // sign in
        check(ALU_SRA, 32'h7000_0000,  32'd4,          32'h0700_0000);
        check(ALU_SRA, 32'hFFFF_FFF0,  32'd31,         32'hFFFF_FFFF);

        $display("--------------------------------------");
        if (errors == 0)
            $display("ALU TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("ALU TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------");
        $finish;
    end

endmodule
