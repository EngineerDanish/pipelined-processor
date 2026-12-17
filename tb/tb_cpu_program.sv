// tb_cpu_program.sv
// Reusable full-processor testbench for the pipelined processor.
//
// To test a program, set TEST to its folder name under programs/. The folder must
// contain program.mem and data.mem (made by the assembler) and expected.txt.
//
// The testbench:
//   1. loads program.mem and data.mem into the processor,
//   2. resets and runs the processor until HALT,
//   3. prints every register write and memory write, cycle by cycle,
//   4. compares the final state with expected.txt:
//        - every register listed must match; every register NOT listed must be 0,
//        - every memory word listed must match; every word NOT listed must be unchanged,
//        - HALT address and instruction count must match,
//   5. prints cycles, instructions and CPI (CPI > 1 in the pipeline: fill,
//      stalls and flushes).

`timescale 1ns / 1ps

module tb_cpu_program;

    // ---- change these two lines to select the program --------------------------
    string PROG_ROOT = "/home/danish/Projects/Main_Projects/Processor_Design/pipelined-processor/programs/";
    //string TEST      = "arith_logic";
    //string TEST      = "shifts";
    //string TEST      = "load_store";
    //string TEST      = "branches";
    //string TEST      = "mul_div";
    //string TEST      = "r0_nop_halt";
    //string TEST      = "basic_test";
    //string TEST      = "bench_sum";
    //string TEST      = "bench_sort";
    //string TEST      = "bench_dot";
    string TEST      = "bench_digits";
    //string TEST      = "pipe_nops";
    //string TEST      = "pipe_hazards";

    // ------------------------------------------------------------------------------

    localparam int MAX_CYCLES = 10000;    // safety limit in case HALT is never reached

    logic        clk = 0;
    logic        rst;
    logic        halted;
    logic [31:0] pc_out, cycle_count, instr_count, dbg_reg_data;

    always #5 clk = ~clk;                 // 10 ns clock period

    cpu_pipelined dut (
        .clk          (clk),
        .rst          (rst),
        .halted       (halted),
        .pc_out       (pc_out),
        .cycle_count  (cycle_count),
        .instr_count  (instr_count),
        .dbg_reg_addr (5'd0),
        .dbg_reg_data (dbg_reg_data)
    );

    // Expected final state, filled from expected.txt
    logic [31:0] exp_reg [0:31];
    logic [31:0] exp_mem [0:255];
    logic [31:0] init_mem[0:255];         // data memory before the program runs
    logic        mem_listed [0:255];
    logic [31:0] exp_pc;
    int          exp_instr;

    int errors = 0;
    int tests  = 0;

    task automatic check(input string what, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("FAIL  %-22s got %h (%0d)  expected %h (%0d)",
                     what, got, $signed(got), expected, $signed(expected));
        end else
            $display("ok    %-22s = %h (%0d)", what, got, $signed(got));
    endtask

    // Read expected.txt. Lines starting with '#' are comments.
    task automatic load_expected(input logic [8*256-1:0] path);
        int             fd, n, c, code;
        logic [63:0]    tag;              // up to 8 characters, e.g. "INSTR"
        logic [31:0]    value;

        for (int i = 0; i < 32; i++)  exp_reg[i] = 32'd0;
        for (int i = 0; i < 256; i++) begin
            exp_mem[i]    = init_mem[i];
            mem_listed[i] = 1'b0;
        end
        exp_pc    = 32'hxxxx_xxxx;
        exp_instr = -1;

        fd = $fopen(path, "r");
        if (fd == 0) begin
            $display("FAIL  cannot open %s", path);
            $finish;
        end
        c = $fgetc(fd);
        while (c != -1) begin
            if (c == "#") begin
                // comment: skip to the end of the line
                while (c != "\n" && c != -1) c = $fgetc(fd);
            end else if (c == "R" || c == "M" || c == "P" || c == "I") begin
                code = $ungetc(c, fd);
                code = $fscanf(fd, "%s", tag);
                if (tag == "R") begin
                    code = $fscanf(fd, "%d %h", n, value);
                    exp_reg[n] = value;
                end else if (tag == "M") begin
                    code = $fscanf(fd, "%d %h", n, value);
                    exp_mem[n]    = value;
                    mem_listed[n] = 1'b1;
                end else if (tag == "PC") begin
                    code = $fscanf(fd, "%h", value);
                    exp_pc = value;
                end else if (tag == "INSTR") begin
                    code = $fscanf(fd, "%d", n);
                    exp_instr = n;
                end
            end
            c = $fgetc(fd);
        end
        $fclose(fd);
    endtask

    // Cycle trace: print every register write (WB stage) and memory write (MEM stage).
    // Sampled mid-cycle; the writes happen at the next rising edge.
    always @(negedge clk) begin
        if (!rst && !halted) begin
            if (dut.mem_wb_valid && dut.mem_wb_reg_write && dut.mem_wb_waddr != 5'd0)
                $display("cycle %4d  WB   R%0d <= %h (%0d)", cycle_count + 1,
                         dut.mem_wb_waddr, dut.mem_wb_wdata, $signed(dut.mem_wb_wdata));
            if (dut.ex_mem_valid && dut.ex_mem_mem_write)
                $display("cycle %4d  MEM  M[%0d] <= %h (%0d)", cycle_count + 1,
                         dut.ex_mem_result[9:2], dut.ex_mem_store_data, $signed(dut.ex_mem_store_data));
        end
    end

    // File names, built with $sformat into plain bit vectors (8 bits per character).
    // This form works in every simulator, including Vivado 2018.2.
    logic [8*256-1:0] prog_file, data_file, exp_file;

    initial begin
        $sformat(prog_file, "%s%s/program.mem",  PROG_ROOT, TEST);
        $sformat(data_file, "%s%s/data.mem",     PROG_ROOT, TEST);
        $sformat(exp_file,  "%s%s/expected.txt", PROG_ROOT, TEST);

        rst = 1;

        // Load the program and data after the memories' own initialisation (time 0)
        #1;
        $readmemh(prog_file, dut.u_if.u_imem.mem);
        $readmemh(data_file, dut.u_dmem.mem);
        $readmemh(data_file, init_mem);
        load_expected(exp_file);

        $display("========================================================");
        $display("Program: %s", TEST);
        $display("========================================================");

        // Reset for two cycles, then run until HALT
        repeat (2) @(posedge clk);
        #1 rst = 0;

        for (int c = 0; c < MAX_CYCLES && !halted; c++)
            @(posedge clk);
        if (!halted) begin
            $display("FAIL  processor did not halt within %0d cycles", MAX_CYCLES);
            $finish;
        end
        #1;

        $display("--------------------------------------------------------");

        // Registers: all 31, listed or not
        for (int i = 1; i < 32; i++)
            check($sformatf("R%0d", i), dut.u_rf.regs[i], exp_reg[i]);

        // Data memory: print listed words, silently check all others are unchanged
        for (int i = 0; i < 256; i++) begin
            if (mem_listed[i])
                check($sformatf("M[%0d]", i), dut.u_dmem.mem[i], exp_mem[i]);
            else if (dut.u_dmem.mem[i] !== exp_mem[i])
                check($sformatf("M[%0d] (unlisted)", i), dut.u_dmem.mem[i], exp_mem[i]);
        end

        // Completion
        check("HALT address",           pc_out,      exp_pc);
        check("instructions completed", instr_count, exp_instr);
        $display("cycles = %0d, instructions = %0d, CPI = %0.3f",
                 cycle_count, instr_count, real'(cycle_count) / real'(instr_count));

        $display("--------------------------------------------------------");
        if (errors == 0)
            $display("PROGRAM %s PASSED: %0d of %0d checks", TEST, tests, tests);
        else
            $display("PROGRAM %s FAILED: %0d of %0d checks failed", TEST, errors, tests);
        $display("--------------------------------------------------------");
        $finish;
    end

endmodule
