; bench_sum.asm
; Benchmark 1: sum of a 32-word array (1 + 2 + ... + 32 = 528).
; Mostly LOAD, ADD and a loop branch. Each LOAD is used by the very next
; instruction, which matters later for the pipelined processor.

.data
arr:    .word  1,  2,  3,  4,  5,  6,  7,  8
        .word  9, 10, 11, 12, 13, 14, 15, 16
        .word 17, 18, 19, 20, 21, 22, 23, 24
        .word 25, 26, 27, 28, 29, 30, 31, 32
result: .word 0                  ; M[32] = 528 at the end

.text
        MOV   R1, R0, arr        ; R1 = pointer to the array
        MOV   R2, R0, 32         ; R2 = elements left
        MOV   R3, R0, 0          ; R3 = running sum
loop:   LOAD  R4, 0(R1)          ; R4 = next element
        ADD   R3, R3, R4         ; sum += element
        MOV   R1, R1, 4          ; next word
        MOV   R2, R2, -1         ; one fewer left
        BNE   R2, R0, loop
        STORE R3, result(R0)     ; M[32] = 528
        HALT
