; imem_test.asm
; Not meant to be executed. Holds one instruction of each kind so the
; instruction memory test can check that every word loads correctly.
; Expected machine code is listed in docs/isa_spec.md section 4.3.

        NOP                     ; word 0  = 00000000
        ADD   R3, R1, R2        ; word 1  = 04221800
        SUB   R4, R3, R1        ; word 2  = 08612000
        MUL   R5, R1, R2        ; word 3  = 0C222800
        DIV   R6, R5, R2        ; word 4  = 10A23000
        AND   R7, R1, R2        ; word 5  = 20223800
        OR    R8, R1, R2        ; word 6  = 24224000
        XOR   R9, R1, R2        ; word 7  = 28224800
        NOT   R10, R1           ; word 8  = 2C205000
        SLL   R11, R1, 4        ; word 9  = 402B0004
        SRL   R12, R1, 4        ; word 10 = 442C0004
        SRA   R13, R1, 31       ; word 11 = 482D001F
        LOAD  R14, 8(R1)        ; word 12 = 602E0008
        STORE R14, -4(R2)       ; word 13 = 644EFFFC
        MOV   R15, R0, -1       ; word 14 = 680FFFFF
        MOV   R16, R16, 100     ; word 15 = 6A100064
        JUMP  0x040             ; word 16 = 80000010
        BEQ   R1, R2, -3        ; word 17 = 8422FFFD
        BNE   R1, R0, +5        ; word 18 = 88200005
        HALT                    ; word 19 = FC000000
