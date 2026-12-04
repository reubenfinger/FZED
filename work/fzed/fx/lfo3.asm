; ---------- RH29: LFO 3. A second LFO 2: the same code (LFO2, fzed.asm) run with LFO 3's own block (rate, depth, shape,
; destination, mode, phase ...: 1Eh bytes, as LRATE 81A0h ... LACC 81BDh) swapped in, after every voice record's LFO 2
; (LFOALL, fx/multi.asm). One LFO 3 for FZED, on the voice being edited (the active record): FZED 39 RATE, 40 DEPTH,
; 41 SHAPE, 42 DESTINATION, 43 MODE take the same values as CC89-93 (LFO 2's). Matrix sources 14 LFO 3 and 15 LFO 3
; UNIPOLAR (before its depth, as LFO 2's). No delay / fade-in (LFO 2's are per voice record). On the same destination
; as the active LFO 2, LFO 3 only feeds the matrix (two LFOs writing one place would fight). MIDI clock timing is
; LFO 2's (shared, as between voice records).
LF3B: times 0x0a db 0       ; LFO 3's block (rate 0: still); its LOUT (+0Ah) 8000h = nothing applied yet
    dw 0x8000
    times 0x1e-0x0c db 0
LF2T: times 0x1e db 0       ; LFO 2's live block while LFO 3's is in
LF3RAW: dw 0                ; LFO 3 before its depth (matrix source)
MXL3: db 0                  ; a matrix slot uses LFO 3 (this pass)
MXL3N: db 0                 ; (being found this pass)
DISEN: db 0                 ; RH32: DISINTEGRATE on (FZED 44 >= 64); off at FZED's start
DISCAPG:            ; RH32: capture's DISCP0: the take through disintegration only when it is on
    cmp byte [DISEN],0
    jz .r
    jmp DISCAP
.r: ret

LF3IN:              ; LFO 2's block out to LF2T, LFO 3's in (MIDI clock timing kept)
    pusha
    push es
    push ds
    pop es
    cld
    mov si,0x81a0
    mov di,LF2T
    mov cx,0x1e
    rep movsb
    mov si,LF3B
    mov di,0x81a0
    mov cx,0x1e
    rep movsb
    mov si,LF2T+0x0e
    mov di,0x81ae
    mov cx,6
    rep movsb
    pop es
    popa
    ret
LF3OUT:             ; LFO 3's block back to LF3B, LFO 2's back in
    pusha
    push es
    push ds
    pop es
    cld
    mov si,0x81a0
    mov di,LF3B
    mov cx,0x1e
    rep movsb
    mov si,LF2T
    mov di,0x81a0
    mov cx,0x1e
    rep movsb
    pop es
    popa
    ret

LF3CC:              ; STRP: FZED 39-43 (bl = 89-93, the LFO 2 CC it stands for), al = value
    mov ah,[cs:LASTCC]
    push ax
    mov [cs:LASTCC],bl
    call LF3IN
    call LFOCC
    call LF3OUT
    pop ax
    mov [cs:LASTCC],ah
    mov word [LOUT],0x8000  ; (LFOOFF cleared the controller bytes LFO 2 may be using: it writes them again)
    ret

LF3OFF:             ; leaving FZED: LFO 3's effect off (as LFO 2's)
    call LF3IN
    call LFOOFF
    jmp LF3OUT

LFO3RUN:            ; LFOALL's end: LFO 3 on the active voice record, if it has a destination or the matrix uses it
    mov al,[MXL3N]
    mov [MXL3],al
    mov byte [MXL3N],0
    cmp byte [LF3B+3],0
    jnz .go
    or al,al
    jnz .go
    ret
.go: mov bl,[ACTIVE]
    xor bh,bh
    mov [LREC],bl
    mov al,[bx+LFDLY]       ; no delay / fade-in for LFO 3
    mov ah,[bx+LFFAD]
    push ax
    mov byte [bx+LFDLY],0
    mov byte [bx+LFFAD],0
    mov al,[bx+MXLU]        ; LFO2 runs with no destination only for the matrix (MXLU): so does LFO 3
    push ax
    mov byte [bx+MXLU],1
    shl bx,1
    push word [bx+LFRAW]
    push bx
    call LF3IN
    mov al,[LDEST]
    push ax
    or al,al
    jz .r
    cmp al,[LF2T+3]         ; LFO 2's destination: LFO 3 feeds the matrix only
    jnz .r
    mov byte [LDEST],0
.r: call LFO2
    pop ax
    mov [LDEST],al
    call LF3OUT
    pop bx
    mov ax,[bx+LFRAW]
    mov [LF3RAW],ax
    pop word [bx+LFRAW]
    shr bx,1
    pop ax
    mov [bx+MXLU],al
    pop ax
    mov [bx+LFDLY],al
    mov [bx+LFFAD],ah
    ret
