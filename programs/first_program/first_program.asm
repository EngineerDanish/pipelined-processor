; first_program.asm
; Smallest useful program: load two constants, add them, stop.
; Expected: R1 = 5, R2 = 7, R3 = 12, 4 instructions in 4 cycles.

        MOV   R1, R0, 5         ; PC 0x00: R1 = 0 + 5  = 5
        MOV   R2, R0, 7         ; PC 0x04: R2 = 0 + 7  = 7
        ADD   R3, R1, R2        ; PC 0x08: R3 = 5 + 7  = 12
        HALT                    ; PC 0x0C: stop
