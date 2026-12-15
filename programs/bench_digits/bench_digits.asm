; bench_digits.asm
; Benchmark 4: split 1234567890 into its decimal digits, using DIV.
; Each pass: q = n / 10, digit = n - q * 10, n = q.
; Digits are stored least significant first: M[0..9] = 0,9,8,7,6,5,4,3,2,1
; and the number of digits (10) goes to M[10].

.data
digits: .word 0, 0, 0, 0, 0, 0, 0, 0, 0, 0   ; M[0..9]
count:  .word 0                              ; M[10]

.text
        LI    R1, 1234567890     ; R1 = n
        MOV   R2, R0, 10         ; R2 = 10
        MOV   R3, R0, digits     ; R3 = pointer for the next digit
        MOV   R6, R0, 0          ; R6 = digit count
loop:   DIV   R4, R1, R2         ; R4 = q = n / 10
        MUL   R5, R4, R2         ; R5 = q * 10
        SUB   R5, R1, R5         ; R5 = digit = n - q * 10
        STORE R5, 0(R3)          ; store the digit
        MOV   R3, R3, 4
        MOV   R6, R6, 1          ; one more digit
        MOV   R1, R4, 0          ; n = q
        BNE   R1, R0, loop       ; repeat until n = 0
        STORE R6, count(R0)      ; M[10] = 10
        HALT
