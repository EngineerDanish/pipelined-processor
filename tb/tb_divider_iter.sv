// tb_divider_iter.sv
// Self-checking testbench for divider_iter.sv.
// Uses the same 11 DIV vectors as tb_alu.sv (7 normal, 4 special cases),
// checks the latency of every division (done 34 clock edges after start),
// and checks that busy is high while dividing and low when idle.

`timescale 1ns / 1ps

module tb_divider_iter;

    logic        clk = 0;
    logic        rst, start;
    logic [31:0] dividend, divisor, quotient;
    logic        busy, done;
    int          errors = 0;
    int          tests  = 0;

    localparam int LATENCY = 34;   // clock edges from the edge that sees start to done = 1

    always #5 clk = ~clk;

    divider_iter dut (
        .clk(clk), .rst(rst), .start(start),
        .dividend(dividend), .divisor(divisor),
        .busy(busy), .done(done), .quotient(quotient)
    );

    task automatic check(input string name, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("FAIL: %s  got %h  expected %h", name, got, expected);
        end else
            $display("ok:   %s", name);
    endtask

    // Start one division, wait for done, check the quotient and the latency.
    task automatic divide(input logic [31:0] a, b, expected);
        int cycles;
        @(negedge clk);
        dividend = a; divisor = b; start = 1;
        @(posedge clk);                    // edge that accepts start (cycle 1)
        cycles = 1;
        @(negedge clk);
        start = 0;
        dividend = 32'hDEAD_BEEF;          // operands may change after start
        divisor  = 32'hDEAD_BEEF;
        if (!busy) begin
            errors++;
            $display("FAIL: busy not high after start");
        end
        while (!done && cycles <= 50) begin
            @(posedge clk);
            cycles++;
            #1;
        end
        if (!done) begin
            errors++;
            $display("FAIL: no done after 50 cycles (%h / %h)", a, b);
        end
        check($sformatf("%h / %h", a, b), quotient, expected);
        tests++;                           // latency and busy check
        if (cycles != LATENCY) begin
            errors++;
            $display("FAIL: latency %0d cycles, expected %0d", cycles, LATENCY);
        end
        if (busy) begin
            errors++;
            $display("FAIL: busy still high when done");
        end
    endtask

    initial begin
        rst = 1; start = 0; dividend = 0; divisor = 0;
        repeat (2) @(posedge clk);
        #1;
        rst = 0;
        tests++;
        if (busy || done) begin
            errors++;
            $display("FAIL: busy or done high after reset");
        end

        // Normal cases (rounded toward zero), same as tb_alu.sv
        divide(32'd100,        32'd7,          32'd14);
        divide(32'hFFFF_FF9C,  32'd7,          32'hFFFF_FFF2);  // -100 / 7 = -14
        divide(32'd100,        32'hFFFF_FFF9,  32'hFFFF_FFF2);  // 100 / -7 = -14
        divide(32'hFFFF_FF9C,  32'hFFFF_FFF9,  32'd14);         // -100 / -7 = 14
        divide(32'd5,          32'd10,         32'd0);
        divide(32'h7FFF_FFFF,  32'd1,          32'h7FFF_FFFF);
        divide(32'h8000_0000,  32'd2,          32'hC000_0000);  // INT_MIN / 2

        // Special cases from the ISA spec
        divide(32'd123,        32'd0,          32'hFFFF_FFFF);  // x / 0
        divide(32'hFFFF_FF85,  32'd0,          32'hFFFF_FFFF);  // negative / 0
        divide(32'd0,          32'd0,          32'hFFFF_FFFF);  // 0 / 0
        divide(32'h8000_0000,  32'hFFFF_FFFF,  32'h8000_0000);  // INT_MIN / -1

        $display("--------------------------------------");
        if (errors == 0)
            $display("DIVIDER TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("DIVIDER TEST FAILED: %0d errors in %0d checks", errors, tests);
        $display("--------------------------------------");
        $finish;
    end

endmodule
