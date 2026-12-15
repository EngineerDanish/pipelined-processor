; mul_div.asm
; Step 8e: MUL and DIV inside the full processor. Covers all sign combinations,
; results that need only the low 32 bits of the product, rounding toward zero,
; and the two special cases from the ISA spec (divide by zero, INT_MIN / -1).
; Expected results are in expected.txt.

        MOV   R1, R0, 6          ; R1  = 6
        MOV   R2, R0, 7          ; R2  = 7
        MUL   R3, R1, R2         ; R3  = 6 * 7 = 42
        MOV   R4, R0, -3         ; R4  = -3
        MUL   R5, R4, R2         ; R5  = -3 * 7 = -21
        MUL   R6, R4, R4         ; R6  = -3 * -3 = 9
        LI    R7, 0x10000        ; R7  = 65536 (2 instructions)
        MUL   R8, R7, R7         ; R8  = 2^32, only low 32 bits kept = 0
        LI    R9, 0x12345678     ; R9  = 0x12345678 (3 instructions)
        MOV   R10, R0, 16        ; R10 = 16
        MUL   R11, R9, R10       ; R11 = 0x123456780, low 32 bits = 0x23456780
        MOV   R12, R0, 100       ; R12 = 100
        DIV   R13, R12, R2       ; R13 = 100 / 7 = 14
        MOV   R14, R0, -100      ; R14 = -100
        DIV   R15, R14, R2       ; R15 = -100 / 7 = -14 (rounded toward zero)
        DIV   R16, R12, R4       ; R16 = 100 / -3 = -33
        DIV   R17, R14, R4       ; R17 = -100 / -3 = 33
        DIV   R18, R2, R12       ; R18 = 7 / 100 = 0
        DIV   R19, R12, R0       ; R19 = 100 / 0  = 0xFFFFFFFF (ISA rule)
        DIV   R20, R14, R0       ; R20 = -100 / 0 = 0xFFFFFFFF (ISA rule)
        LI    R21, 0x80000000    ; R21 = INT_MIN (2 instructions)
        MOV   R22, R0, -1        ; R22 = -1
        DIV   R23, R21, R22      ; R23 = INT_MIN / -1 = 0x80000000 (ISA rule)
        MUL   R24, R21, R22      ; R24 = INT_MIN * -1 = 0x80000000 (wraps)
        DIV   R25, R12, R12      ; R25 = 100 / 100 = 1
        MUL   R26, R13, R2       ; R26 = 14 * 7 = 98 (remainder 2 was discarded)
        HALT
