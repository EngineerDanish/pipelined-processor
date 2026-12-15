; pipe_nops.asm
; Pipelined step P6: first program for the bare pipeline (no forwarding, no
; stalls, no branch handling). Every instruction that reads a register is at
; least 3 instructions after the one that writes it (two NOPs in between), so
; the write-through register file alone supplies the correct value.
; Covers MOV, R-format ALU ops, MUL, a shift, LOAD, STORE and HALT.
; The two instructions after HALT must never run.

.data
        .word 7, 0, 0              ; M[0] = 7, M[1] = 0, M[2] = 0

.text
        MOV   R1, R0, 12           ; R1 = 12
        MOV   R2, R0, 5            ; R2 = 5
        LOAD  R3, 0(R0)            ; R3 = M[0] = 7
        NOP                        ; R2 is now 3 instructions back
        ADD   R4, R1, R2           ; R4 = 17
        SUB   R5, R1, R2           ; R5 = 7
        MUL   R6, R1, R3           ; R6 = 84   (R3 from LOAD, 4 back)
        AND   R7, R1, R2           ; R7 = 4
        OR    R8, R1, R2           ; R8 = 13
        XOR   R9, R1, R2           ; R9 = 9
        SLL   R10, R4, 2           ; R10 = 68  (R4 is 6 back)
        NOP
        NOP
        STORE R6, 4(R0)            ; M[1] = 84
        NOP
        NOP
        LOAD  R11, 4(R0)           ; R11 = 84  (read back the store)
        NOP
        NOP
        ADD   R12, R11, R10        ; R12 = 84 + 68 = 152
        HALT
        MOV   R20, R0, 1           ; after HALT, must never run (R20 stays 0)
        STORE R1, 8(R0)            ; after HALT, must never run (M[2] stays 0)
