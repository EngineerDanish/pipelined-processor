# Five-Stage Pipelined 32-bit Processor

A five-stage (IF, ID, EX, MEM, WB) pipelined 32-bit processor in SystemVerilog, targeting the Basys 3 FPGA. Data and control hazards are handled in hardware with forwarding, stalling and flushing, and DIV uses an iterative multi-cycle divider.

This is one of two independent processor designs built for an MS Computer Engineering semester project. Both run the same 19-instruction, 32-bit ISA and the same program binaries, so their cycle counts, CPI, clock frequency and execution time can be compared directly. The companion design is [single-cycle-processor](https://github.com/EngineerDanish/single-cycle-processor).

## Report

The full design and verification report is [docs/Pipelined_Processor_Report.pdf](docs/Pipelined_Processor_Report.pdf).

## Status

| Step | Status |
|---|---|
| Unit blocks: register file, iterative divider, ALU, IF stage (P1 to P4) | Done |
| Pipeline top and hazard handling (P5 to P9) | Done |
| Simulation: all programs and benchmarks (P10) | Done, 655 checks, 0 errors |
| Synthesis and timing, out of context (P11) | Done, Fmax 51.43 MHz |
| Basys 3 board run | Deferred, board not available |

## Specification summary

- 32-bit data, instructions and addresses; 32 registers with R0 fixed at zero
- 19 instructions: ADD, SUB, MUL, DIV, AND, OR, XOR, NOT, SLL, SRL, SRA, LOAD, STORE, MOV, JUMP, BEQ, BNE, NOP, HALT
- Byte-addressed memory, word accesses; 256 x 32 instruction memory and 256 x 32 data memory in distributed RAM
- Target board: Digilent Basys 3 (Artix-7 XC7A35T-1CPG236C)
- HDL: SystemVerilog; tools: Vivado 2018.2

## Microarchitecture

| Stage | Work done |
|---|---|
| IF | PC register, instruction memory read, PC + 4 |
| ID | Decode, control signals, register file read, sign extension |
| EX | Forwarding muxes, ALU, single-cycle MUL (DSP48E1), iterative DIV, branch and jump resolution |
| MEM | Data memory read or write |
| WB | Register file write |

Hazard handling:

- **Forwarding**: EX/MEM and MEM/WB results are forwarded to both EX operands. The register file writes through, so a WB write is visible to the ID read in the same cycle.
- **Load-use stall**: one bubble when an instruction in ID needs the result of a LOAD in EX.
- **Divider stall**: DIV holds IF, ID and EX for 34 cycles while the radix-2 divider runs, then writes its quotient like any other result.
- **Control hazards**: branches, jumps and HALT resolve in EX with predict-not-taken. A taken branch or jump flushes the two younger instructions, costing two cycles.
- **HALT**: when HALT reaches EX, fetch stops and the older instructions drain. The `halted` flag rises when HALT leaves WB.

## Repository layout

| Folder | Contents |
|---|---|
| docs/ | ISA specification, implementation and timing reports (`results/`), figures (`figures/`) |
| rtl/ | Synthesizable SystemVerilog |
| tb/ | Testbenches |
| programs/ | Assembly sources, generated .mem files, expected results |
| tools/ | Assembler |
| constraints/ | Clock constraint (`timing.xdc`); no pin constraints while the board step is deferred |
| scripts/ | Project creation and launch scripts |
| build/ | Vivado project and all generated output (not tracked) |

## Building

```bash
./scripts/open_vivado.sh
```

The first run creates the Vivado project under build/vivado from the files in this repo. Later runs open the existing project. Vivado logs and journals are written to build/logs, so nothing lands in the repo root. Deleting build/ is always safe.

## Verification

All tests are run by hand in the Vivado simulator. `tb/tb_cpu_program.sv` runs one program at a time (selected by the `TEST` string), checks all 31 registers, every data memory word, the HALT address and the number of completed instructions, and prints the cycle count and CPI.

Unit testbenches:

| Block | Checks |
|---|---|
| Register file (with write-through bypass) | 18 |
| Iterative divider | 23 |
| ALU | 20 |
| IF stage | 48 |

Programs. The two `pipe_` programs were written for this design to exercise back-to-back dependencies, load-use cases and DIV stalls. The rest are shared with the single-cycle design, and every one completes the same number of instructions on both.

| Program | Checks | Cycles | Instructions | CPI |
|---|---|---|---|---|
| pipe_nops | 36 | 25 | 21 | 1.190 |
| pipe_hazards | 38 | 161 | 17 | 9.471 |
| arith_logic | 33 | 21 | 17 | 1.235 |
| shifts | 33 | 23 | 19 | 1.211 |
| load_store | 42 | 27 | 23 | 1.174 |
| branches | 33 | 56 | 34 | 1.647 |
| mul_div | 33 | 341 | 31 | 11.000 |
| r0_nop_halt | 35 | 15 | 11 | 1.364 |
| basic_test | 38 | 123 | 62 | 1.984 |
| bench_sum | 66 | 263 | 165 | 1.594 |
| bench_sort | 49 | 1,624 | 1,146 | 1.417 |
| bench_dot | 66 | 184 | 134 | 1.373 |
| bench_digits | 44 | 450 | 88 | 5.114 |

Total: 655 checks, 0 errors. Cycle counts include the four cycles needed to fill the pipeline. Programs with DIV have the highest CPI, because each DIV stalls the pipeline for 34 cycles.

## Synthesis and timing results

Vivado 2018.2, XC7A35T-1CPG236C. The flow matches the single-cycle design: out-of-context synthesis, a 100 ns clock in `constraints/timing.xdc`, and Fmax = 1 / (T - WNS). Memories are loaded with `bench_digits` through unquoted generics:

```tcl
set_property generic {IMEM_FILE=/abs/path/program.mem DMEM_FILE=/abs/path/data.mem} [current_fileset]
```

### Utilization (post-placement)

| Resource | Used | Available | Util % |
|---|---|---|---|
| Slice LUTs | 1,597 | 20,800 | 7.68 |
| of which LUT as distributed RAM | 128 | 9,600 | 1.33 |
| Flip-flops | 1,563 | 41,600 | 3.76 |
| F7 muxes | 192 | 16,300 | 1.18 |
| F8 muxes | 32 | 8,150 | 0.39 |
| DSP48E1 | 3 | 90 | 3.33 |
| Block RAM | 0 | 50 | 0.00 |

As in the single-cycle design, the instruction ROM is fixed at synthesis, so these figures are specific to `bench_digits`.

### Timing (post-route)

| Metric | Value |
|---|---|
| WNS at 100 ns | +80.557 ns |
| Minimum clock period | 19.443 ns |
| Fmax | 51.43 MHz |
| WHS | +0.031 ns (hold met) |
| Critical path logic levels | 12 (2 DSP48E1, 3 CARRY4, 7 LUT) |
| Critical path delay | 19.390 ns (39.9% logic, 60.1% routing) |

The critical path lies entirely inside EX. It starts at the ID/EX `rt` register, passes through the EX/MEM forwarding mux into the ALU B input, then through the 32 x 32 multiplier (two cascaded DSP48E1 blocks and a CARRY4 adder), and ends at the EX/MEM result register.

### Benchmark execution time

| Benchmark | Cycles | CPI | Execution time at 19.443 ns |
|---|---|---|---|
| bench_digits | 450 | 5.114 | 8.75 us |
| bench_dot | 184 | 1.373 | 3.58 us |
| bench_sum | 263 | 1.594 | 5.11 us |
| bench_sort | 1,624 | 1.417 | 31.58 us |

## Comparison with the single-cycle design

| Metric | Single-cycle | Pipelined | Change |
|---|---|---|---|
| Slice LUTs | 3,432 (post-synthesis) | 1,597 (post-placement) | 0.47x |
| Flip-flops | 288 | 1,563 | 5.4x |
| DSP48E1 | 3 | 3 | Same |
| Minimum clock period | 163.43 ns | 19.443 ns | 8.4x shorter |
| Fmax | 6.12 MHz | 51.43 MHz | 8.4x |
| Critical path | PC, IMEM, register file, 32-stage combinational divider, register file | ID/EX register, forwarding mux, multiplier, EX/MEM register | |

| Benchmark | Single-cycle | Pipelined | Speedup |
|---|---|---|---|
| bench_dot | 21.90 us | 3.58 us | 6.12x |
| bench_sort | 187.29 us | 31.58 us | 5.93x |
| bench_sum | 26.97 us | 5.11 us | 5.27x |
| bench_digits | 14.38 us | 8.75 us | 1.64x |

The pipelined design uses less than half the LUTs, mainly because the combinational divider (2,549 cells in the single-cycle design) is replaced by a small iterative one. It uses more flip-flops for the pipeline registers, the divider state and the register file. The clock is 8.4 times faster, but CPI rises above 1 because of load-use stalls, branch flushes and divider stalls. Benchmarks without DIV gain 5 to 6 times. bench_digits gains only 1.64 times, because its DIV instructions each cost 34 cycles.

### Figures

Elaborated design, top-level blocks grouped by pipeline stage:

![RTL schematic](docs/figures/rtl_schematic.png)

Post-route critical path on the device:

![Critical path on device](docs/figures/critical_path_device.png)

Critical path properties:

![Critical path properties](docs/figures/critical_path_properties.png)

Post-route timing summary:

![Timing summary](docs/figures/timing_summary.png)

The full reports are in `docs/results/`.
