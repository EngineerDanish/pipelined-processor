; bench_sort.asm
; Benchmark 2: bubble sort of 16 signed words into ascending order.
; Mostly LOAD, STORE, compare and branch. The ISA has no "less than"
; instruction, so b < a is tested by computing b - a and taking its sign bit.

.data
arr:    .word  23, -5, 17,  8, 42,   0, -12, 31
        .word   7, 19, -1, 56,  3,  11, -30, 25

.text
        MOV   R1, R0, 15         ; R1 = passes left (n - 1)
outer:  MOV   R2, R0, arr        ; R2 = pointer to the start
        MOV   R3, R1, 0          ; R3 = comparisons in this pass
inner:  LOAD  R4, 0(R2)          ; R4 = a = arr[i]
        LOAD  R5, 4(R2)          ; R5 = b = arr[i+1]
        SUB   R6, R5, R4         ; R6 = b - a
        SRL   R6, R6, 31         ; R6 = 1 if b < a (sign bit), else 0
        BEQ   R6, R0, noswap     ; already in order
        STORE R5, 0(R2)          ; swap: arr[i]   = b
        STORE R4, 4(R2)          ;       arr[i+1] = a
noswap: MOV   R2, R2, 4          ; next pair
        MOV   R3, R3, -1
        BNE   R3, R0, inner
        MOV   R1, R1, -1
        BNE   R1, R0, outer
        HALT
