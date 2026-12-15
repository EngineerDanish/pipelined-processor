; branches.asm
; Step 8d: BEQ, BNE and JUMP. Covers taken and not-taken branches of both
; kinds, comparison with R0 and with negative numbers, a backward branch
; (loop), and forward and backward jumps.
; Every instruction that must be skipped writes 1 to one of R20 to R25. Those
; registers are not in expected.txt, so they must stay 0: if any skipped
; instruction runs by mistake, the test fails.

        MOV   R1, R0, 5          ; R1 = 5
        MOV   R2, R0, 5          ; R2 = 5
        MOV   R3, R0, -5         ; R3 = -5

; 1. BEQ taken (5 == 5)
        BEQ   R1, R2, t1
        MOV   R20, R0, 1         ; must be skipped
t1:     MOV   R4, R0, 1          ; R4 = 1

; 2. BEQ not taken (5 != -5)
        BEQ   R1, R3, bad
        MOV   R5, R0, 1          ; R5 = 1 (falls through)

; 3. BNE taken (5 != -5)
        BNE   R1, R3, t3
        MOV   R21, R0, 1         ; must be skipped
t3:     MOV   R6, R0, 1          ; R6 = 1

; 4. BNE not taken (5 == 5)
        BNE   R1, R2, bad
        MOV   R7, R0, 1          ; R7 = 1 (falls through)

; 5. Comparisons with R0
        BEQ   R3, R0, bad        ; -5 != 0, not taken
        SUB   R8, R3, R3         ; R8 = 0
        BEQ   R8, R0, t5         ; 0 == 0, taken
        MOV   R22, R0, 1         ; must be skipped

; 6. Backward branch: loop 4 times, R9 = 4 + 3 + 2 + 1 = 10
t5:     MOV   R10, R0, 4
        MOV   R9, R0, 0
loop:   ADD   R9, R9, R10
        MOV   R10, R10, -1
        BNE   R10, R0, loop      ; branches back 3 times, falls through once

; 7. Forward and backward jumps
        JUMP  fwd                ; forward jump
        MOV   R23, R0, 1         ; must be skipped
back:   MOV   R12, R0, 1         ; R12 = 1 (reached by the backward jump)
        JUMP  done
fwd:    MOV   R11, R0, 1         ; R11 = 1
        JUMP  back               ; backward jump
        MOV   R24, R0, 1         ; must be skipped
bad:    MOV   R25, R0, 1         ; never reached
done:   HALT
