; load_store.asm
; Step 8c: LOAD and STORE. Covers loading initial data, base + offset
; addressing (positive, negative and label offsets), storing and reading back,
; overwriting a word, storing R0, the last memory word, a misaligned address
; and an address that wraps past 1 KB. Expected results are in expected.txt.

.data
arr:    .word 10, 20, 30, 40     ; M[0..3]
neg:    .word -5                 ; M[4]

.text
        LOAD  R1, arr(R0)        ; R1  = M[0] = 10
        LOAD  R2, arr+4(R0)      ; R2  = M[1] = 20
        MOV   R3, R0, arr+8      ; R3  = 8 (byte address of M[2], used as a base)
        LOAD  R4, 0(R3)          ; R4  = M[2] = 30
        LOAD  R5, 4(R3)          ; R5  = M[3] = 40   (base + positive offset)
        LOAD  R6, -8(R3)         ; R6  = M[0] = 10   (base + negative offset)
        LOAD  R7, neg(R0)        ; R7  = M[4] = -5
        ADD   R8, R1, R2         ; R8  = 30
        STORE R8, 40(R0)         ; M[10] = 30
        LOAD  R9, 40(R0)         ; R9  = 30          (read back what was stored)
        MOV   R10, R0, 400       ; R10 = 400 (byte address of M[100])
        STORE R7, 0(R10)         ; M[100] = -5
        STORE R2, 4(R10)         ; M[101] = 20
        LOAD  R11, 4(R10)        ; R11 = 20
        STORE R0, 0(R0)          ; M[0] = 0          (store the zero register, overwrite)
        LOAD  R12, 0(R0)         ; R12 = 0
        MOV   R13, R0, 0x3FC     ; R13 = 0x3FC (byte address of M[255], the last word)
        STORE R1, 0(R13)         ; M[255] = 10
        LOAD  R14, 0(R13)        ; R14 = 10
        STORE R5, 0x3FE(R0)      ; misaligned 0x3FE: low 2 bits ignored, M[255] = 40
        LOAD  R15, 0x404(R0)     ; 0x404 wraps past 1 KB to M[1]: R15 = 20
        LOAD  R16, 0x3FC(R0)     ; R16 = M[255] = 40
        HALT
