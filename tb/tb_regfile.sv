// tb_regfile.sv
// Self-checking testbench for regfile.sv. Prints one line per check.

`timescale 1ns / 1ps

module tb_regfile;

    logic        clk = 0;
    logic        rst;
    always #5 clk = ~clk;              // 10 ns clock period

    logic [4:0]  ra1, ra2, wa, dba;
    logic [31:0] rd1, rd2, wd, dbd;
    logic        we;

    int errors = 0;
    int tests  = 0;

    regfile dut (
        .clk(clk), .rst(rst),
        .raddr1(ra1), .rdata1(rd1),
        .raddr2(ra2), .rdata2(rd2),
        .we(we), .waddr(wa), .wdata(wd),
        .dbg_addr(dba), .dbg_data(dbd)
    );

    task automatic check(input string what, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("%2d FAIL  %-34s got %h  expected %h", tests, what, got, expected);
        end else
            $display("%2d ok    %-34s = %h", tests, what, got);
    endtask

    // Write one register: set inputs, then let one rising edge pass
    task automatic write_reg(input logic [4:0] addr, input logic [31:0] data, input logic en);
        @(negedge clk);
        we = en; wa = addr; wd = data;
        @(negedge clk);
        we = 0;
    endtask

    initial begin
        we = 0; ra1 = 0; ra2 = 0; wa = 0; wd = 0; dba = 0;

        // Reset
        rst = 1;
        repeat (2) @(negedge clk);
        rst = 0;

        // 1-2: all registers start at zero
        ra1 = 5'd5; ra2 = 5'd31; #1;
        check("R5 is 0 after reset",              rd1, 32'd0);
        check("R31 is 0 after reset",             rd2, 32'd0);

        // 3-4: write two registers, read them on both ports
        write_reg(5'd5,  32'h1111_1111, 1);
        write_reg(5'd31, 32'hDEAD_BEEF, 1);
        ra1 = 5'd5; ra2 = 5'd31; #1;
        check("R5 written, read on port 1",       rd1, 32'h1111_1111);
        check("R31 written, read on port 2",      rd2, 32'hDEAD_BEEF);

        // 5-6: both ports can read the same register at once
        ra1 = 5'd31; ra2 = 5'd31; #1;
        check("R31 on port 1",                    rd1, 32'hDEAD_BEEF);
        check("R31 on port 2 at the same time",   rd2, 32'hDEAD_BEEF);

        // 7: writing R0 is ignored
        write_reg(5'd0, 32'hFFFF_FFFF, 1);
        ra1 = 5'd0; #1;
        check("R0 still 0 after write attempt",   rd1, 32'd0);

        // 8: with we = 0 nothing is written
        write_reg(5'd5, 32'h0BAD_0BAD, 0);
        ra1 = 5'd5; #1;
        check("R5 unchanged when we = 0",         rd1, 32'h1111_1111);

        // 9: overwrite a register
        write_reg(5'd5, 32'h2222_2222, 1);
        ra1 = 5'd5; #1;
        check("R5 overwritten",                   rd1, 32'h2222_2222);

        // 10: a write must not change other registers
        ra1 = 5'd31; #1;
        check("R31 unaffected by R5 write",       rd1, 32'hDEAD_BEEF);

        // 11: debug port reads the same storage
        dba = 5'd31; #1;
        check("debug port reads R31",             dbd, 32'hDEAD_BEEF);

        // 12-13: reset clears everything again
        rst = 1; @(negedge clk); rst = 0;
        ra1 = 5'd5; ra2 = 5'd31; #1;
        check("R5 cleared by reset",              rd1, 32'd0);
        check("R31 cleared by reset",             rd2, 32'd0);
        // 14-18: write-through bypass (pipelined register file only)
        // Inputs are set mid-cycle, before the rising edge, so the write is
        // still pending and only the bypass can produce the new value.
        @(negedge clk);
        we = 1; wa = 5'd7; wd = 32'hA5A5_A5A5;
        ra1 = 5'd7; ra2 = 5'd7; #1;
        check("bypass: R7 on port 1 during write",  rd1, 32'hA5A5_A5A5);
        check("bypass: R7 on port 2 during write",  rd2, 32'hA5A5_A5A5);
        @(negedge clk);                               // write commits

        we = 1; wa = 5'd8; wd = 32'h1234_5678;       // write a different register
        ra1 = 5'd7; #1;
        check("no bypass when addresses differ",    rd1, 32'hA5A5_A5A5);

        we = 0; wa = 5'd7; wd = 32'hFFFF_0000;       // address matches, we = 0
        #1;
        check("no bypass when we = 0",              rd1, 32'hA5A5_A5A5);

        we = 1; wa = 5'd0; wd = 32'hFFFF_FFFF;       // write to R0 while reading R0
        ra1 = 5'd0; #1;
        check("no bypass for R0",                   rd1, 32'd0);
        @(negedge clk);
        we = 0;
        
        $display("--------------------------------------------------");
        if (errors == 0)
            $display("REGFILE TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("REGFILE TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule