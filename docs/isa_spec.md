# ISA Specification

Version 1.0 (frozen). This document defines the instruction set shared by the single-cycle and the five-stage pipelined processor. Both implementations must follow it exactly, so that the same program binary produces the same architectural results on both.

Microarchitecture details (datapath, pipeline hazards, forwarding) are not part of this document. They are described in each repository's architecture notes.

## 1. Overview

| Property | Value |
|---|---|
| Data width | 32 bits |
| Instruction width | 32 bits, fixed |
| Address width | 32 bits |
| General-purpose registers | 32 (R0 to R31), 32 bits each |
| R0 | Always reads 0; writes to R0 are discarded |
| Instruction memory | 256 words x 32 bits (1 KB), read-only at run time |
| Data memory | 256 words x 32 bits (1 KB) |
| Memory organization | Separate instruction and data memories |
| Number representation | 32-bit two's complement |
| Condition flags | None |
| Exceptions and interrupts | Not supported |
| Instructions | 19 |

## 2. Memory model

| Item | Rule |
|---|---|
| Addressing | Byte-addressed. Only 32-bit word accesses exist. |
| Program counter | 32-bit register. Reset value 0x00000000. Advances by 4 after each instruction unless a branch or jump is taken. PC[1:0] is always 0. |
| Instruction fetch index | PC[9:2] |
| Effective address (LOAD, STORE) | EA = R[rs1] + sext(imm16), computed modulo 2^32 |
| Data memory index | EA[9:2] |
| Misaligned address | EA[1:0] is ignored. The aligned word containing the address is accessed. No error is raised. |
| Out-of-range address | Bits [31:10] are ignored for both instruction and data memory. Addresses wrap within 1 KB. |
| Endianness | Not applicable (no byte or halfword accesses). |

## 3. Instruction formats

| Format | [31:26] | [25:21] | [20:16] | [15:11] | [10:0] |
|---|---|---|---|---|---|
| R | opcode | rs1 | rt | rd | 0 |
| I | opcode | rs1 | rt | imm16 [15:0] | |
| J | opcode | imm26 [25:0] | | | |

- Every instruction has its own 6-bit opcode. There is no function field.
- Register sources are always read from [25:21] (rs1) and [20:16] (rt).
- The destination is rd [15:11] for R-format instructions and rt [20:16] for I-format instructions that write a register.
- Fields marked as zero must be emitted as zero by the assembler. Hardware ignores them.

## 4. Instruction set

### 4.1 Encoding table

| Instr | Opcode | Format | Sources | Dest | Immediate and extension | Zero / ignored fields |
|---|---|---|---|---|---|---|
| NOP | 0x00 | none | none | none | none | Entire word is 0x00000000; [25:0] ignored |
| ADD | 0x01 | R | rs1, rt | rd | none | [10:0] |
| SUB | 0x02 | R | rs1, rt | rd | none | [10:0] |
| MUL | 0x03 | R | rs1, rt | rd | none | [10:0] |
| DIV | 0x04 | R | rs1, rt | rd | none | [10:0] |
| AND | 0x08 | R | rs1, rt | rd | none | [10:0] |
| OR | 0x09 | R | rs1, rt | rd | none | [10:0] |
| XOR | 0x0A | R | rs1, rt | rd | none | [10:0] |
| NOT | 0x0B | R | rs1 | rd | none | rt [20:16], [10:0] |
| SLL | 0x10 | I | rs1 | rt | imm[4:0] shift amount, unsigned | imm[15:5] |
| SRL | 0x11 | I | rs1 | rt | imm[4:0] shift amount, unsigned | imm[15:5] |
| SRA | 0x12 | I | rs1 | rt | imm[4:0] shift amount, unsigned | imm[15:5] |
| LOAD | 0x18 | I | rs1 (base) | rt | imm16 byte offset, sign-extended | none |
| STORE | 0x19 | I | rs1 (base), rt (data) | none | imm16 byte offset, sign-extended | none |
| MOV | 0x1A | I | rs1 | rt | imm16, sign-extended | none |
| JUMP | 0x20 | J | none | none | imm26 word address, zero-extended | Assembler rejects imm26 > 255 |
| BEQ | 0x21 | I | rs1, rt | none | imm16 word offset, sign-extended | none |
| BNE | 0x22 | I | rs1, rt | none | imm16 word offset, sign-extended | none |
| HALT | 0x3F | J | none | none | none | [25:0] |

All other opcodes (45 values) are undefined. An undefined opcode executes as NOP.

### 4.2 Semantics

In the table below, `sext(x)` is sign extension to 32 bits, `R[n]` is register n, `M[a]` is the data memory word at index a[9:2], and all arithmetic is modulo 2^32.

| Instr | Operation |
|---|---|
| NOP | No operation. PC = PC + 4 |
| ADD | R[rd] = R[rs1] + R[rt] |
| SUB | R[rd] = R[rs1] - R[rt] |
| MUL | R[rd] = low 32 bits of (R[rs1] x R[rt]) |
| DIV | R[rd] = R[rs1] / R[rt], signed, rounded toward zero (see 5.2) |
| AND | R[rd] = R[rs1] & R[rt] |
| OR | R[rd] = R[rs1] \| R[rt] |
| XOR | R[rd] = R[rs1] ^ R[rt] |
| NOT | R[rd] = ~R[rs1] |
| SLL | R[rt] = R[rs1] << imm[4:0] |
| SRL | R[rt] = R[rs1] >> imm[4:0], zeros shifted in |
| SRA | R[rt] = R[rs1] >> imm[4:0], sign bit shifted in |
| LOAD | R[rt] = M[R[rs1] + sext(imm16)] |
| STORE | M[R[rs1] + sext(imm16)] = R[rt] |
| MOV | R[rt] = R[rs1] + sext(imm16) |
| JUMP | PC = imm26 << 2 |
| BEQ | if R[rs1] == R[rt]: PC = PC_branch + (sext(imm16) << 2), else PC = PC + 4 |
| BNE | if R[rs1] != R[rt]: PC = PC_branch + (sext(imm16) << 2), else PC = PC + 4 |
| HALT | Execution stops. PC is not advanced. |

`PC_branch` is the address of the branch instruction itself. An offset of 0 branches to the branch itself.

There are no branch delay slots. The instruction after a taken branch or jump is never executed.

### 4.3 Example encodings

| Assembly | Machine code |
|---|---|
| NOP | 0x00000000 |
| ADD R3, R1, R2 | 0x04221800 |
| SUB R4, R3, R1 | 0x08612000 |
| MUL R5, R1, R2 | 0x0C222800 |
| DIV R6, R5, R2 | 0x10A23000 |
| AND R7, R1, R2 | 0x20223800 |
| OR R8, R1, R2 | 0x24224000 |
| XOR R9, R1, R2 | 0x28224800 |
| NOT R10, R1 | 0x2C205000 |
| SLL R11, R1, 4 | 0x402B0004 |
| SRL R12, R1, 4 | 0x442C0004 |
| SRA R13, R1, 31 | 0x482D001F |
| LOAD R14, 8(R1) | 0x602E0008 |
| STORE R14, -4(R2) | 0x644EFFFC |
| MOV R15, R0, -1 | 0x680FFFFF |
| MOV R16, R16, 100 | 0x6A100064 |
| JUMP 0x040 | 0x80000010 |
| BEQ R1, R2, -3 | 0x8422FFFD |
| BNE R1, R0, +5 | 0x88200005 |
| HALT | 0xFC000000 |

## 5. Arithmetic rules

### 5.1 General

- ADD, SUB and MUL wrap around on overflow. No flag is set and no trap occurs.
- MUL returns the low 32 bits of the product. The result is the same for signed and unsigned operands.
- BEQ and BNE compare raw 32-bit values.
- SLL and SRL shift in zeros. SRA shifts in copies of bit 31.

### 5.2 Division

DIV treats both operands as signed and rounds the quotient toward zero. The remainder is discarded. Two cases are defined explicitly and must be detected directly in hardware, not left to the division algorithm:

| Case | Result |
|---|---|
| Divisor is 0 (any dividend) | 0xFFFFFFFF |
| 0x80000000 / 0xFFFFFFFF (INT_MIN / -1) | 0x80000000 |

## 6. Constants

MOV computes `R[rs1] + sext(imm16)`, so one opcode covers three uses:

| Use | Assembly | Meaning |
|---|---|---|
| Load a 16-bit constant | MOV rt, R0, imm | rt = sext(imm) |
| Copy a register | MOV rt, rs, 0 | rt = rs |
| Add a constant | MOV rt, rt, k | rt = rt + k |

Any 32-bit constant K is loaded with at most three instructions, using the `LI` pseudo-instruction:

| Case | Expansion |
|---|---|
| -32,768 <= K <= 32,767 | MOV rt, R0, K |
| K[15:0] == 0 | MOV rt, R0, hi ; SLL rt, rt, 16 |
| Otherwise | MOV rt, R0, hi ; SLL rt, rt, 16 ; MOV rt, rt, lo |

where `lo = K[15:0]` and `hi = ((K + 0x8000) >> 16) mod 2^16`. The `+ 0x8000` corrects for `lo` being sign-extended.

Example: `LI R5, 0x12348765` expands to `MOV R5, R0, 0x1235`, `SLL R5, R5, 16`, `MOV R5, R5, -30875`.

## 7. Assembly conventions

- Registers are written R0 to R31.
- Comments start with `;`.
- Labels end with `:` and may be used as branch and jump targets. The assembler converts them to word offsets (branches) or word addresses (jumps).
- LOAD and STORE use the form `LOAD rt, offset(rs1)`.
- Accepted aliases: `MOV rt, imm` for `MOV rt, R0, imm`, and `MOV rt, rs` for `MOV rt, rs, 0`.
- The assembler rejects immediates that do not fit their field, shift amounts outside 0 to 31, and jump targets beyond the 256-word instruction memory.

## 8. Program and data files

| File | Content |
|---|---|
| program.mem | Instruction memory image: exactly 256 lines, one 32-bit hex word per line (8 hex digits, no prefix). Unused words are filled with HALT (FC000000). |
| data.mem | Data memory image: exactly 256 lines in the same format. Unused words are 00000000. |

Both files are loaded with `$readmemh` and must always contain all 256 words. A partial file leaves words undefined in simulation while the hardware reads zero, which makes simulation and hardware disagree.

## 9. Requirements common to both implementations

### 9.1 Reset

| Item | State after reset |
|---|---|
| PC | 0x00000000 |
| R1 to R31 | 0 |
| Performance counters | 0 |
| Halted status | Cleared |
| Pipeline (pipelined core only) | All stages empty |
| Instruction memory | Unchanged |
| Data memory | Unchanged |

Data memory is not restored by reset. To run a benchmark again from its initial data, the FPGA must be reconfigured (or, in simulation, the simulation restarted).

### 9.2 HALT

- HALT takes effect only after every older instruction has completed.
- No instruction after HALT may change registers or memory.
- Once halted, the processor stays halted until reset.
- HALT counts as a completed instruction.

### 9.3 Instruction completion and counters

An instruction is complete when its results are committed: at the end of its cycle in the single-cycle core, and when it leaves the WB stage in the pipelined core. Bubbles and flushed instructions never count as completed.

| Counter | Definition |
|---|---|
| Total cycles | Clock cycles from the first cycle after reset up to and including the cycle in which HALT completes |
| Completed instructions | Instructions completed, including NOP and HALT |
| Stall cycles | Cycles lost to pipeline stalls (always 0 in the single-cycle core) |
| Flush cycles | Instruction slots discarded by taken branches and jumps (always 0 in the single-cycle core) |

All counters stop when HALT completes. CPI is computed as total cycles divided by completed instructions.

### 9.4 Comparison criteria

For the same program and data files, both implementations must finish with identical values for:

- R1 to R31
- All 256 data memory words
- Completed instruction count
- Address of the HALT instruction that completed

Total cycles, stall cycles and flush cycles are expected to differ. They are the subject of the performance comparison.
