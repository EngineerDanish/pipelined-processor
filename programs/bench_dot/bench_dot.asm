; bench_dot.asm
; Benchmark 3: dot product of two 16-element vectors.
;   a = 1, 2, ..., 16      b = 16, 15, ..., 1
;   a . b = 1*16 + 2*15 + ... + 16*1 = 816
; Mostly LOAD, MUL and ADD.

.data
va:     .word  1,  2,  3,  4,  5,  6,  7,  8,  9, 10, 11, 12, 13, 14, 15, 16
vb:     .word 16, 15, 14, 13, 12, 11, 10,  9,  8,  7,  6,  5,  4,  3,  2,  1
res:    .word 0                  ; M[32] = 816 at the end

.text
        MOV   R1, R0, va         ; R1 = pointer into a
        MOV   R2, R0, vb         ; R2 = pointer into b
        MOV   R3, R0, 16         ; R3 = elements left
        MOV   R4, R0, 0          ; R4 = running sum
loop:   LOAD  R5, 0(R1)          ; R5 = a[i]
        LOAD  R6, 0(R2)          ; R6 = b[i]
        MUL   R7, R5, R6         ; R7 = a[i] * b[i]
        ADD   R4, R4, R7         ; sum += product
        MOV   R1, R1, 4
        MOV   R2, R2, 4
        MOV   R3, R3, -1
        BNE   R3, R0, loop
        STORE R4, res(R0)        ; M[32] = 816
        HALT
