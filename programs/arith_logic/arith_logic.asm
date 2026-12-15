; arith_logic.asm
; Step 8a: ADD, SUB, AND, OR, XOR, NOT, MOV and LI, including negative
; numbers, overflow, a zero result and a register used as both source and
; destination. Expected results are in expected.txt.

        MOV   R1, R0, 100        ; R1  = 100        (0x00000064)
        MOV   R2, R0, -7         ; R2  = -7         (0xFFFFFFF9)
        ADD   R3, R1, R2         ; R3  = 100 + -7   = 93
        SUB   R4, R2, R1         ; R4  = -7 - 100   = -107
        SUB   R5, R1, R1         ; R5  = 0
        AND   R6, R1, R2         ; R6  = 0x64 & 0xFFFFFFF9 = 0x60 (96)
        OR    R7, R1, R2         ; R7  = 0x64 | 0xFFFFFFF9 = 0xFFFFFFFD (-3)
        XOR   R8, R1, R2         ; R8  = 0x64 ^ 0xFFFFFFF9 = 0xFFFFFF9D (-99)
        NOT   R9, R2             ; R9  = ~0xFFFFFFF9 = 6
        LI    R10, 0x7FFFFFFF    ; R10 = largest positive number (3 instructions)
        MOV   R11, R0, 1         ; R11 = 1
        ADD   R12, R10, R11      ; R12 = 0x7FFFFFFF + 1 = 0x80000000 (wraps)
        ADD   R13, R3, R3        ; R13 = 93 + 93 = 186 (same register on both ports)
        ADD   R3, R3, R1         ; R3  = 93 + 100 = 193 (source and destination are the same)
        HALT
