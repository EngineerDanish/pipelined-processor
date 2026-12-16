; pipe_hazards.asm
; Pipelined step P8: load-use and divider stalls (no branches).
;   - LOAD followed immediately by a reader on rs1, on rt, and by a STORE of
;     the loaded value (load-use, one-cycle stall each),
;   - LOAD whose destination is NOT read next (no stall needed),
;   - DIV followed immediately by a reader (result forwarded after the stall),
;   - two DIVs back to back, and a DIV whose operand comes from a LOAD.

.data
        .word 100, 7, -3, 0, 0     ; M[0..4]

.text
        LOAD  R1, 0(R0)            ; R1 = 100
        ADD   R2, R1, R1           ; load-use on rs1: R2 = 200
        LOAD  R3, 4(R0)            ; R3 = 7
        SUB   R4, R0, R3           ; load-use on rt:  R4 = -7
        LOAD  R5, 8(R0)            ; R5 = -3
        STORE R5, 12(R0)           ; load-use on store data: M[3] = -3
        LOAD  R6, 4(R0)            ; R6 = 7
        MOV   R7, R0, 9            ; independent: no stall, R7 = 9
        ADD   R8, R6, R7           ; R6 is 2 back, forwarded from MEM/WB: R8 = 16
        DIV   R9, R1, R3           ; R9 = 100 / 7 = 14
        ADD   R10, R9, R0          ; reads DIV result right away: R10 = 14
        DIV   R11, R2, R4          ; back-to-back DIVs: R11 = 200 / -7 = -28
        DIV   R12, R11, R5         ; R12 = -28 / -3 = 9
        LOAD  R13, 0(R0)           ; R13 = 100
        DIV   R14, R13, R7         ; load-use into DIV: R14 = 100 / 9 = 11
        STORE R14, 16(R0)          ; M[4] = 11
        HALT
