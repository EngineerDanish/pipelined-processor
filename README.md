# Five-Stage Pipelined 32-bit Processor

A five-stage (IF, ID, EX, MEM, WB) pipelined 32-bit processor in SystemVerilog, targeting the Basys 3 FPGA. Data and control hazards are handled in hardware with forwarding, stalling and flushing, and DIV uses an iterative multi-cycle divider.

This is one of two independent processor designs built for an MS Computer Engineering semester project. Both run the same 19-instruction, 32-bit ISA and the same program binaries, so their cycle counts, CPI, clock frequency and execution time can be compared directly. The companion design is [single-cycle-processor](https://github.com/EngineerDanish/single-cycle-processor).

## Status

Requirements and architecture are frozen. RTL design is in progress.

## Specification summary

- 32-bit data, instructions and addresses; 32 registers with R0 fixed at zero
- 19 instructions: ADD, SUB, MUL, DIV, AND, OR, XOR, NOT, SLL, SRL, SRA, LOAD, STORE, MOV, JUMP, BEQ, BNE, NOP, HALT
- Byte-addressed memory, word accesses; 256 x 32 instruction memory and 256 x 32 data memory in distributed RAM
- Target board: Digilent Basys 3 (Artix-7 XC7A35T-1CPG236C)
- HDL: SystemVerilog; tools: Vivado 2018.2

## Repository layout

| Folder | Contents |
|---|---|
| docs/ | ISA specification, encoding table, architecture notes |
| rtl/ | Synthesizable SystemVerilog |
| tb/ | Testbenches |
| programs/ | Assembly sources, generated .mem files, expected results |
| tools/ | Assembler |
| constraints/ | Basys 3 pin and clock constraints |
| scripts/ | Project creation and launch scripts |
| build/ | Vivado project and all generated output (not tracked) |

## Building

```bash
./scripts/open_vivado.sh
```

The first run creates the Vivado project under build/vivado from the files in this repo. Later runs open the existing project. Vivado logs and journals are written to build/logs, so nothing lands in the repo root. Deleting build/ is always safe.
