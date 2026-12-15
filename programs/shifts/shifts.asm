; shifts.asm
; Step 8b: SLL, SRL and SRA. Covers shift by 0, by 1 and by 31, bits falling
; off either end, and the difference between SRL (zeros in) and SRA (sign in)
; for both negative and positive numbers. Expected results are in expected.txt.

        LI    R1, 0x80000001     ; R1  = 0x80000001 (top and bottom bit set)
        SLL   R2, R1, 1          ; R2  = 0x00000002 (top bit falls off)
        SLL   R3, R1, 0          ; R3  = 0x80000001 (shift by 0 changes nothing)
        SLL   R4, R1, 31         ; R4  = 0x80000000 (only bit 0 survives, moved to bit 31)
        SRL   R5, R1, 1          ; R5  = 0x40000000 (zero shifted in at the top)
        SRL   R6, R1, 31         ; R6  = 0x00000001
        SRA   R7, R1, 1          ; R7  = 0xC0000000 (sign bit 1 copied in)
        SRA   R8, R1, 31         ; R8  = 0xFFFFFFFF (all bits become the sign)
        MOV   R9, R0, 0x4000     ; R9  = 0x00004000 (positive)
        SRA   R10, R9, 4         ; R10 = 0x00000400 (positive: SRA acts like SRL)
        SRL   R11, R9, 4         ; R11 = 0x00000400
        MOV   R12, R0, -1        ; R12 = 0xFFFFFFFF
        SRL   R13, R12, 28       ; R13 = 0x0000000F (zeros in)
        SRA   R14, R12, 28       ; R14 = 0xFFFFFFFF (ones in)
        SLL   R15, R9, 18        ; R15 = 0x00000000 (bit 14 moved past bit 31, lost)
        SLL   R16, R9, 17        ; R16 = 0x80000000 (bit 14 moved to bit 31)
        HALT
