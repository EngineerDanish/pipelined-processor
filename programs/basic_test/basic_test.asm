; basic_test.asm
; Uses every instruction at least once. The testbench checks the final
; register and data memory values listed in the comments.

.data
vals:   .word 100, 7, -3, 0          ; DM[0..3]

.text
        MOV   R1, R0, 100            ; R1  = 100
        MOV   R2, R0, 7              ; R2  = 7
        ADD   R3, R1, R2             ; R3  = 107
        SUB   R4, R1, R2             ; R4  = 93
        MUL   R5, R1, R2             ; R5  = 700
        DIV   R6, R1, R2             ; R6  = 14
        AND   R7, R1, R2             ; R7  = 4
        OR    R8, R1, R2             ; R8  = 103
        XOR   R9, R1, R2             ; R9  = 99
        NOT   R10, R1                ; R10 = -101
        SLL   R11, R2, 4             ; R11 = 112
        MOV   R12, R0, -64           ; R12 = -64 (0xFFFFFFC0)
        SRL   R13, R12, 28           ; R13 = 15
        SRA   R14, R12, 4            ; R14 = -4
        LI    R15, 0x12348765        ; R15 = 0x12348765 (3 instructions)
        LOAD  R16, vals+8(R0)        ; R16 = -3
        MUL   R17, R16, R2           ; R17 = -21
        STORE R17, 12(R0)            ; DM[3] = -21
        LOAD  R18, 12(R0)            ; R18 = -21

        ; Loop: R19 = 10 + 9 + ... + 1 = 55
        MOV   R19, R0, 0
        MOV   R20, R0, 10
loop:   ADD   R19, R19, R20
        MOV   R20, R20, -1
        BNE   R20, R0, loop          ; R20 ends at 0

        BEQ   R1, R1, skip           ; taken
        MOV   R21, R0, 999           ; skipped, R21 stays 0
skip:   BEQ   R1, R2, bad            ; not taken
        MOV   R22, R0, 1             ; R22 = 1
        JUMP  done
        MOV   R23, R0, 999           ; skipped, R23 stays 0
bad:    MOV   R24, R0, 999           ; never reached, R24 stays 0

done:   STORE R19, 16(R0)            ; DM[4] = 55
        ADD   R0, R1, R2             ; write to R0 is ignored
        MOV   R25, R0, 5             ; R25 = 5 only if R0 is still 0
        NOP
        HALT
