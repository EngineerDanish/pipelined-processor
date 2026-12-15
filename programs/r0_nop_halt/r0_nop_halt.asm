; r0_nop_halt.asm
; Step 8f: special cases.
;   - Writes to R0 are ignored (R-format, MOV and LOAD), and R0 always reads 0.
;   - Undefined opcodes execute as NOP. The assembler cannot produce them, so
;     words 5 and 6 are NOP placeholders that are replaced in program.mem after
;     assembling (see the step instructions):
;       word 5 -> 14000000  opcode 0x05, all other fields 0
;       word 6 -> F8224800  opcode 0x3E, fields rs1=R1, rt=R2, rd=R9 filled in
;     If an undefined opcode were wrongly executed, R2 or R9 would change.
;   - NOP changes nothing.
;   - HALT stops the processor: the two instructions after it must never run.

.data
        .word 0x55, 0, 0           ; M[0] = 0x55, M[1] = 0, M[2] = 0

.text
        MOV   R1, R0, 11           ; word 0:  R1 = 11
        ADD   R0, R1, R1           ; word 1:  write to R0 ignored (R-format)
        MOV   R0, R0, 99           ; word 2:  write to R0 ignored (MOV)
        LOAD  R0, 0(R0)            ; word 3:  load into R0 ignored (M[0] = 0x55)
        ADD   R2, R0, R1           ; word 4:  R2 = 0 + 11 = 11 (R0 still reads 0)
        NOP                        ; word 5:  placeholder -> undefined opcode 0x05
        NOP                        ; word 6:  placeholder -> undefined opcode 0x3E
        NOP                        ; word 7:  real NOP
        MOV   R3, R0, 22           ; word 8:  R3 = 22 (execution continued normally)
        STORE R1, 4(R0)            ; word 9:  M[1] = 11
        HALT                       ; word 10: stop here (address 0x28)
        MOV   R4, R0, 33           ; word 11: after HALT, must never run (R4 stays 0)
        STORE R1, 8(R0)            ; word 12: after HALT, must never run (M[2] stays 0)
