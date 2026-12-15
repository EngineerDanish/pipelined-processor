// tb_if_stage.sv
// Self-checking testbench for if_stage.sv.
// The instruction memory is filled with marker words (0xA000_0000 + word index),
// so each IF/ID value shows exactly which address was fetched.
// Checks reset, normal fetch, stall, redirect, and redirect during a stall.

`timescale 1ns / 1ps

module tb_if_stage;

    logic        clk = 0;
    logic        rst, stall, redirect;
    logic [31:0] redirect_pc;
    logic [31:0] pc, if_id_instr, if_id_pc;
    logic        if_id_valid;
    int          errors = 0;
    int          tests  = 0;

    always #5 clk = ~clk;

    if_stage dut (
        .clk(clk), .rst(rst), .stall(stall),
        .redirect(redirect), .redirect_pc(redirect_pc),
        .pc(pc), .if_id_instr(if_id_instr),
        .if_id_pc(if_id_pc), .if_id_valid(if_id_valid)
    );

    task automatic check(input string name, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("FAIL: %s  got %h  expected %h", name, got, expected);
        end else
            $display("ok:   %s", name);
    endtask

    // Check the PC and the full IF/ID register in one call.
    task automatic check_state(input string name, input logic [31:0] e_pc, e_instr,
                               e_ifpc, input logic e_valid);
        check({name, ": pc"},          pc,          e_pc);
        check({name, ": if_id_instr"}, if_id_instr, e_instr);
        check({name, ": if_id_pc"},    if_id_pc,    e_ifpc);
        check({name, ": if_id_valid"}, if_id_valid, e_valid);
    endtask

    // Advance one clock; inputs change on the falling edge, checks follow it.
    task automatic step();
        @(posedge clk);
        @(negedge clk);
    endtask

    initial begin
        rst = 1; stall = 0; redirect = 0; redirect_pc = 32'd0;

        // Fill the instruction memory with markers (after its own initial block).
        #1;
        for (int i = 0; i < 256; i++)
            dut.u_imem.mem[i] = 32'hA000_0000 + i;

        step();
        check_state("reset", 32'h0, 32'h0, 32'h0, 1'b0);

        // Normal fetch: 0, 4, 8
        rst = 0;
        step(); check_state("fetch 0x00", 32'h4, 32'hA000_0000, 32'h0, 1'b1);
        step(); check_state("fetch 0x04", 32'h8, 32'hA000_0001, 32'h4, 1'b1);
        step(); check_state("fetch 0x08", 32'hC, 32'hA000_0002, 32'h8, 1'b1);

        // Stall for 2 cycles: nothing moves
        stall = 1;
        step(); check_state("stall 1", 32'hC, 32'hA000_0002, 32'h8, 1'b1);
        step(); check_state("stall 2", 32'hC, 32'hA000_0002, 32'h8, 1'b1);
        stall = 0;
        step(); check_state("after stall", 32'h10, 32'hA000_0003, 32'hC, 1'b1);

        // Redirect to 0x40: wrong-path fetch becomes a bubble
        redirect = 1; redirect_pc = 32'h40;
        step(); check_state("redirect", 32'h40, 32'h0, 32'h0, 1'b0);
        redirect = 0;
        step(); check_state("fetch 0x40", 32'h44, 32'hA000_0010, 32'h40, 1'b1);

        // Redirect while stalled: redirect wins
        stall = 1; redirect = 1; redirect_pc = 32'h80;
        step(); check_state("redirect+stall", 32'h80, 32'h0, 32'h0, 1'b0);
        stall = 0; redirect = 0;
        step(); check_state("fetch 0x80", 32'h84, 32'hA000_0020, 32'h80, 1'b1);

        // Reset in the middle of a program
        rst = 1;
        step(); check_state("reset again", 32'h0, 32'h0, 32'h0, 1'b0);

        $display("--------------------------------------");
        if (errors == 0)
            $display("IF STAGE TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("IF STAGE TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------");
        $finish;
    end

endmodule
