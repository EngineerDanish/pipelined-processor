#!/usr/bin/env python3
"""
Assembler for the 19-instruction 32-bit ISA (see docs/isa_spec.md).

Usage:
    python3 tools/assembler.py programs/sum/sum.asm
    python3 tools/assembler.py programs/sum/sum.asm -o build/sum

Outputs (written next to the .asm file unless -o is given):
    program.mem   256 lines, instruction memory image, unused words = HALT
    data.mem      256 lines, data memory image, unused words = 0
    listing.lst   address, machine code and source line, for debugging

Source format:
    ; comment
    .text                       instructions (default section)
    .data                       data words
    label:                      labels in .text are instruction addresses,
                                labels in .data are byte addresses in data memory
    .word 1, -2, 0x10           data words (only in .data)

Operands:
    Registers R0 to R31. Immediates are decimal or 0x hex, optionally negative.
    An immediate may be a label, or label+N / label-N.
    Branch targets: a label (converted to a word offset) or a number (raw word offset).
    JUMP targets: a label or a byte address.

Pseudo-instructions and aliases:
    LI rt, K          load any 32-bit constant (1 to 3 instructions)
    MOV rt, imm       = MOV rt, R0, imm
    MOV rt, rs        = MOV rt, rs, 0
"""

import argparse
import os
import re
import sys

MEM_WORDS = 256
HALT_WORD = 0xFC000000

OPCODES = {
    "NOP": 0x00,
    "ADD": 0x01, "SUB": 0x02, "MUL": 0x03, "DIV": 0x04,
    "AND": 0x08, "OR": 0x09, "XOR": 0x0A, "NOT": 0x0B,
    "SLL": 0x10, "SRL": 0x11, "SRA": 0x12,
    "LOAD": 0x18, "STORE": 0x19, "MOV": 0x1A,
    "JUMP": 0x20, "BEQ": 0x21, "BNE": 0x22,
    "HALT": 0x3F,
}
R_TYPE = {"ADD", "SUB", "MUL", "DIV", "AND", "OR", "XOR"}
SHIFTS = {"SLL", "SRL", "SRA"}
BRANCHES = {"BEQ", "BNE"}


class AsmError(Exception):
    pass


# ---------------------------------------------------------------- helpers

def enc_r(op, rs1, rt, rd):
    return (op << 26) | (rs1 << 21) | (rt << 16) | (rd << 11)


def enc_i(op, rs1, rt, imm):
    return (op << 26) | (rs1 << 21) | (rt << 16) | (imm & 0xFFFF)


def enc_j(op, imm26):
    return (op << 26) | (imm26 & 0x3FFFFFF)


def sext16(x):
    x &= 0xFFFF
    return x - 0x10000 if x & 0x8000 else x


def parse_reg(tok):
    m = re.fullmatch(r"[Rr](\d+)", tok.strip())
    if not m or int(m.group(1)) > 31:
        raise AsmError(f"invalid register '{tok}'")
    return int(m.group(1))


def is_reg(tok):
    return re.fullmatch(r"[Rr]\d+", tok.strip()) is not None


def parse_number(tok):
    tok = tok.strip()
    try:
        return int(tok, 0)
    except ValueError:
        raise AsmError(f"invalid number '{tok}'")


def eval_expr(tok, labels):
    """Number, label, or label+N / label-N."""
    tok = tok.strip()
    m = re.fullmatch(r"([A-Za-z_]\w*)\s*([+-]\s*\S+)?", tok)
    if m and m.group(1).upper() not in OPCODES and not is_reg(m.group(1)):
        name = m.group(1)
        if name not in labels:
            raise AsmError(f"undefined label '{name}'")
        value = labels[name]
        if m.group(2):
            value += parse_number(m.group(2).replace(" ", ""))
        return value
    return parse_number(tok)


def is_label_expr(tok):
    m = re.match(r"\s*([A-Za-z_]\w*)", tok)
    return bool(m) and not is_reg(m.group(1))


def check_range(value, lo, hi, what):
    if not lo <= value <= hi:
        raise AsmError(f"{what} {value} out of range ({lo} to {hi})")
    return value


def split_operands(text):
    return [t.strip() for t in text.split(",")] if text.strip() else []


def li_sequence(rt, k):
    """Return list of (mnemonic, operands) for LI rt, k. k is a 32-bit value."""
    k &= 0xFFFFFFFF
    signed = k - (1 << 32) if k & 0x80000000 else k
    if -32768 <= signed <= 32767:
        return [("MOV", (rt, 0, signed))]
    lo = k & 0xFFFF
    hi = ((k + 0x8000) >> 16) & 0xFFFF
    seq = [("MOV", (rt, 0, sext16(hi))), ("SLL", (rt, rt, 16))]
    if lo != 0:
        seq.append(("MOV", (rt, rt, sext16(lo))))
    return seq


def li_size(operand):
    if is_label_expr(operand):
        return 1  # every label value is below 1024, so it fits in one MOV
    return len(li_sequence(0, parse_number(operand)))


# ---------------------------------------------------------------- assembler

def read_source(path):
    lines = []
    with open(path) as f:
        for n, raw in enumerate(f, 1):
            text = raw.split(";", 1)[0].strip()
            lines.append((n, raw.rstrip("\n"), text))
    return lines


def first_pass(lines):
    """Collect labels, data words and the list of text statements."""
    labels, data, text_stmts = {}, [], []
    section, pc = "text", 0
    for n, raw, text in lines:
        try:
            while True:
                m = re.match(r"([A-Za-z_]\w*)\s*:\s*(.*)$", text)
                if not m:
                    break
                name = m.group(1)
                if name in labels:
                    raise AsmError(f"duplicate label '{name}'")
                labels[name] = pc * 4 if section == "text" else len(data) * 4
                text = m.group(2).strip()
            if not text:
                continue
            if text.lower() == ".text":
                section = "text"
                continue
            if text.lower() == ".data":
                section = "data"
                continue
            if section == "data":
                m = re.match(r"\.word\s+(.*)$", text, re.IGNORECASE)
                if not m:
                    raise AsmError("only .word is allowed in .data")
                for tok in split_operands(m.group(1)):
                    data.append((n, tok))
                continue
            mnem, _, rest = text.partition(" ")
            mnem = mnem.upper()
            ops = split_operands(rest)
            if mnem == "LI":
                if len(ops) != 2:
                    raise AsmError("LI expects: LI rt, constant")
                size = li_size(ops[1])
            elif mnem in OPCODES:
                size = 1
            else:
                raise AsmError(f"unknown instruction '{mnem}'")
            text_stmts.append((n, raw, mnem, ops, pc, size))
            pc += size
        except AsmError as e:
            raise AsmError(f"line {n}: {e}")
    if pc > MEM_WORDS:
        raise AsmError(f"program uses {pc} words; instruction memory holds {MEM_WORDS}")
    if len(data) > MEM_WORDS:
        raise AsmError(f"data uses {len(data)} words; data memory holds {MEM_WORDS}")
    return labels, data, text_stmts


def encode(mnem, ops, addr, labels):
    """Return list of machine words for one statement at byte address addr."""
    def need(count, form):
        if len(ops) != count:
            raise AsmError(f"{mnem} expects: {form}")

    op = OPCODES.get(mnem)

    if mnem in ("NOP", "HALT"):
        need(0, mnem)
        return [enc_j(op, 0)]

    if mnem in R_TYPE:
        need(3, f"{mnem} rd, rs1, rt")
        rd, rs1, rt = (parse_reg(x) for x in ops)
        return [enc_r(op, rs1, rt, rd)]

    if mnem == "NOT":
        need(2, "NOT rd, rs1")
        rd, rs1 = parse_reg(ops[0]), parse_reg(ops[1])
        return [enc_r(op, rs1, 0, rd)]

    if mnem in SHIFTS:
        need(3, f"{mnem} rt, rs1, shamt")
        rt, rs1 = parse_reg(ops[0]), parse_reg(ops[1])
        shamt = check_range(eval_expr(ops[2], labels), 0, 31, "shift amount")
        return [enc_i(op, rs1, rt, shamt)]

    if mnem in ("LOAD", "STORE"):
        need(2, f"{mnem} rt, offset(rs1)")
        rt = parse_reg(ops[0])
        m = re.fullmatch(r"(.*)\(\s*([Rr]\d+)\s*\)", ops[1])
        if not m:
            raise AsmError(f"{mnem} address must be offset(rs1)")
        offset = eval_expr(m.group(1), labels) if m.group(1).strip() else 0
        check_range(offset, -32768, 32767, "offset")
        return [enc_i(op, parse_reg(m.group(2)), rt, offset)]

    if mnem == "MOV":
        if len(ops) == 3:
            rt, rs1 = parse_reg(ops[0]), parse_reg(ops[1])
            imm = eval_expr(ops[2], labels)
        elif len(ops) == 2 and is_reg(ops[1]):
            rt, rs1, imm = parse_reg(ops[0]), parse_reg(ops[1]), 0
        elif len(ops) == 2:
            rt, rs1, imm = parse_reg(ops[0]), 0, eval_expr(ops[1], labels)
        else:
            raise AsmError("MOV expects: MOV rt, rs1, imm | MOV rt, imm | MOV rt, rs")
        check_range(imm, -32768, 32767, "immediate")
        return [enc_i(op, rs1, rt, imm)]

    if mnem == "LI":
        rt = parse_reg(ops[0])
        k = eval_expr(ops[1], labels)
        check_range(k, -(1 << 31), (1 << 32) - 1, "constant")
        words = []
        for sub, (a, b, c) in li_sequence(rt, k):
            words.append(enc_i(OPCODES[sub], b, a, c))
        return words

    if mnem == "JUMP":
        need(1, "JUMP target")
        target = eval_expr(ops[0], labels)
        if target % 4:
            raise AsmError(f"jump target {target} is not word-aligned")
        check_range(target, 0, (MEM_WORDS - 1) * 4, "jump target")
        return [enc_j(op, target >> 2)]

    if mnem in BRANCHES:
        need(3, f"{mnem} rs1, rt, target")
        rs1, rt = parse_reg(ops[0]), parse_reg(ops[1])
        if is_label_expr(ops[2]):
            target = eval_expr(ops[2], labels)
            offset = (target - addr) // 4
        else:
            offset = parse_number(ops[2])
        check_range(offset, -32768, 32767, "branch offset")
        return [enc_i(op, rs1, rt, offset)]

    raise AsmError(f"unknown instruction '{mnem}'")


def assemble(path):
    lines = read_source(path)
    labels, data, text_stmts = first_pass(lines)

    program, listing = [], []
    for n, raw, mnem, ops, pc, size in text_stmts:
        try:
            words = encode(mnem, ops, pc * 4, labels)
        except AsmError as e:
            raise AsmError(f"line {n}: {e}")
        assert len(words) == size, f"line {n}: size mismatch"
        for i, w in enumerate(words):
            src = raw.strip() if i == 0 else "    (continued)"
            listing.append(f"{(pc + i) * 4:04X}  {w:08X}  {src}")
        program.extend(words)

    data_words = []
    for n, tok in data:
        try:
            v = eval_expr(tok, labels)
            check_range(v, -(1 << 31), (1 << 32) - 1, "data word")
        except AsmError as e:
            raise AsmError(f"line {n}: {e}")
        data_words.append(v & 0xFFFFFFFF)

    program += [HALT_WORD] * (MEM_WORDS - len(program))
    data_words += [0] * (MEM_WORDS - len(data_words))
    return program, data_words, listing, labels


def write_mem(path, words):
    with open(path, "w") as f:
        for w in words:
            f.write(f"{w:08X}\n")


def main():
    ap = argparse.ArgumentParser(description="Assemble a program into program.mem and data.mem")
    ap.add_argument("source", help=".asm source file")
    ap.add_argument("-o", "--outdir", help="output folder (default: folder of the source file)")
    args = ap.parse_args()

    outdir = args.outdir or os.path.dirname(os.path.abspath(args.source))
    os.makedirs(outdir, exist_ok=True)

    try:
        program, data, listing, labels = assemble(args.source)
    except (AsmError, OSError) as e:
        print(f"error: {e}", file=sys.stderr)
        sys.exit(1)

    write_mem(os.path.join(outdir, "program.mem"), program)
    write_mem(os.path.join(outdir, "data.mem"), data)
    with open(os.path.join(outdir, "listing.lst"), "w") as f:
        f.write("\n".join(listing) + "\n")

    used = len(listing)
    print(f"{args.source}: {used} instruction words, written to {outdir}")


if __name__ == "__main__":
    main()
