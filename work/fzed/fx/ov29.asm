; ---------- RH44: the sequencer engine's second part, disk sector 77, read into THT (BE00h-C1FFh; signature 404Dh at BE00h
; and C1BEh) by the first part (fx/ov28.asm): the four modes, the held notes, the scales, the mode's name.
    dw 0x404D
SQMODE:             ; the mode's step: CF=1 a rest, else al = degree of cl, QF bit 0 the flip bit
    mov al,[SQP]
    cmp al,32
    jb SQARP
    cmp al,48
    jb SQEUC
    cmp al,64
    jb SQTUR
    jmp SQWOL

SQARP:              ; -> al = the note's place i of T = notes x octaves (CF=1: none held); one note held and SCALE not
    mov cl,[QNN]            ; CHROMATIC: SCALE's notes up from it instead
    or cl,cl
    jnz .a
    stc
    ret
.a: cmp cl,1
    jnz .ch
    cmp byte [SQP+7],8
    jb .ch
    mov al,[SQL]
    mov [QRT],al
    mov byte [QNN],0
    call SQSCALE
.ch: mov al,[SQP+8]
    shr al,5
    inc al
    mul cl
    mov cl,al               ; T
    mov bl,[SQP+4]
    shr bl,4                ; order: 0 UP, 1 DOWN, 2 UP-DOWN, 3 DOWN-UP, 4 UP+DOWN (ends twice), 5 RANDOM, 6-7 AS PLAYED
    mov al,[SQAI]
    inc byte [SQAI]
    mov [QF],al             ; (REVERSE: every other note)
    cmp bl,5
    jnz .n5
    call RAND
.n5: xor ah,ah
    cmp cl,1
    jnz .t2
    xor al,al
    jmp short .z
.t2: cmp bl,2
    jb .md
    cmp bl,4
    ja .md
    mov ch,cl
    add ch,cl               ; 2T
    cmp bl,4
    jz .p
    sub ch,2                ; 2T - 2
.p: div ch
    mov al,ah
    cmp al,cl
    jb .h
    neg al
    add al,ch               ; P - p
    cmp bl,4
    jnz .h
    dec al                  ; 2T - 1 - p
.h: cmp bl,3
    jz .rv
    jmp short .z
.md: div cl
    mov al,ah
    cmp bl,1
    jnz .z
.rv: not al
    add al,cl               ; T - 1 - i
.z: clc
    ret

SQEUC:              ; EUCLID: k = SHAPE x (n + 1) / 128 hits over n = LENGTH steps, ROTATE / 8 steps on; a hit: the
    call SQLEN              ; next degree of R (cl = n)
    mov al,[SQWC]
    cmp al,cl
    jb .a
    xor al,al
.a: mov ah,al               ; s
    inc al
    cmp al,cl
    jb .b
    xor al,al
.b: mov [SQWC],al
    mov al,[SQP+4]
    mov ch,cl
    inc ch
    mov bh,ah
    mul ch
    shl ax,1
    mov dl,ah               ; k
    mov al,[SQP+6]
    shr al,3
    add al,bh
    mul dl
    div cl
    cmp ah,dl               ; ((s + r) k) mod n < k: a hit
    jb .h
    stc
    ret
.h: call SQR                ; the next degree of R
    mov al,[SQAI]
    inc byte [SQAI]
    mov [QF],al             ; (REVERSE: every other hit)
    xor ah,ah
    div cl
    mov al,ah
    clc
    ret

SQTUR:              ; TURING: the bit leaving LENGTH comes back in, flipped with a chance of SHAPE / 128; ROTATE: a rest
    call SQLEN              ; when the register's top is below it
    mov bx,[SQTR]
    mov ax,bx
    dec cl
    shr ax,cl
    and al,1
    mov dl,al
    call RAND
    shr al,1
    cmp al,[SQP+4]
    jae .k
    xor dl,1
.k: shl bx,1
    or bl,dl
    mov [SQTR],bx
    mov [QF],bh             ; (REVERSE: bit 8)
    mov al,bh
    and al,127
    cmp al,[SQP+6]
    jb .r
    call SQR
    mov al,bl
    mul cl
    mov al,ah               ; the low 8 bits x R / 256
    clc
    ret
.r: stc
    ret

SQWOL:              ; WOLFRAM: a step reads the next cell of the row (a live cell plays; the three after it are the
    call SQWW               ; degree, the one before the flip bit); after the last, the next generation
    mov bx,[SQWR]
    or bx,bx
    jnz .g
    call SQSEED
    mov bx,[SQWR]
.g: mov al,[SQWC]
    cmp al,cl
    jb .a
    xor al,al
.a: push cx
    mov cl,al
    ror bx,cl
    pop cx
    mov dx,bx
    rol bx,1
    mov [QF],bl
    inc al
    cmp al,cl
    jb .s
    push dx
    call SQGEN
    pop dx
    xor al,al
.s: mov [SQWC],al
    test dl,1
    jz .r
    shr dl,1
    and dl,7
    call SQR
    mov al,dl
    mul cl
    shr ax,3
    clc
    ret
.r: stc
    ret
SQWW: call SQLEN            ; cl = cells, at least 3
    cmp cl,3
    jae .r
    mov cl,3
.r: ret
SQGEN:              ; the next generation of the row (cl cells, round): cell i from cells i+1, i, i-1 by the rule
    mov bl,[SQP+4]
    shr bl,3
    xor bh,bh
    mov al,[cs:bx+SQRULE]
    mov [QRU],al
    mov bx,[SQWR]
    xor di,di
    mov ch,cl
.g: dec ch
    xor ah,ah
    mov al,ch
    inc al
    call .bt
    mov al,ch
    call .bt
    mov al,ch
    dec al
    call .bt
    push cx
    mov cl,ah
    mov al,[QRU]
    shr al,cl
    pop cx
    shr al,1
    rcl di,1
    or ch,ch
    jnz .g
    mov [SQWR],di
    or di,di
    jnz .r
SQSEED:             ; WOLFRAM's row: ROTATE below 8 one cell in the middle, else a pattern from ROTATE
    call SQWW
    mov al,[SQP+6]
    cmp al,8
    jae .p
    shr cl,1
    mov ax,1
    shl ax,cl
    jmp short .s
.p: mov ah,al
    rol ax,3
    xor ax,0xb4d3
    or al,1
.s: mov [SQWR],ax
SQGEN.r: ret
SQGEN.bt: cmp al,0xff       ; ah = ah x 2 + cell al (al -1 = the last, al = cl the first)
    jnz .b1
    mov al,cl
    dec al
.b1: cmp al,cl
    jb .b2
    xor al,al
.b2: push cx
    mov cl,al
    mov dx,bx
    shr dx,cl
    pop cx
    shr dl,1
    rcl ah,1
    ret
SQRULE: db 30,45,57,60,73,86,89,90,101,105,110,124,135,150,165,225

SQLIST:             ; SQL = the held notes, sorted up (ARP AS PLAYED: as played); QNN = how many; QRT = the voice's key
    call L61DB
    mov al,[si+0xb0]
    mov [QRT],al
    mov cl,[SQHN]
    mov [QNN],cl
    xor ch,ch
    jcxz .r
    mov si,SQHK
    mov di,SQL
    push ds
    pop es
    cld
    push cx
    rep movsb
    pop cx
    cmp byte [SQP],32
    jae .so
    cmp byte [SQP+4],96
    jae .r
.so: mov bx,1
.o: cmp bl,cl
    jae .r
    mov al,[bx+SQL]
    mov di,bx
.i: or di,di
    jz .p
    mov ah,[di+SQL-1]
    cmp ah,al
    jbe .p
    mov [di+SQL],ah
    dec di
    jmp short .i
.p: mov [di+SQL],al
    inc bx
    jmp short .o
.r: ret

SQSCALE:            ; dx = SCALE's 12-note mask, cl = its notes
    mov bl,[SQP+7]
    shr bl,3
    xor bh,bh
    shl bx,1
    mov dx,[cs:bx+SQSCL]
    mov bx,dx
    xor cx,cx
    mov ch,12
.c: shr bx,1
    adc cl,0
    dec ch
    jnz .c
    ret

SQPITCH:            ; al = degree -> al = the note (held notes, or SCALE from QRT)
    xor ah,ah
    mov cl,[QNN]
    or cl,cl
    jz .sc
    div cl
    mov bl,ah
    xor bh,bh
    mov bl,[bx+SQL]
    jmp short .oc
.sc: push ax
    call SQSCALE
    pop ax
    div cl                  ; al = octave, ah = which note of the scale
    mov ch,0xff
.f: inc ch
    shr dx,1
    jnc .f
    sub ah,1
    jnc .f
    mov bl,[QRT]
    xor bh,bh
    add bl,ch
.oc: mov ah,12
    mul ah
    add ax,bx
.cl: cmp ax,127
    jbe .r
    sub ax,12
    jmp short .cl
.r: ret

SQNAME:             ; line 3: 'SEQ ARP' .. 'SEQ WOLFRAM'
    mov al,[SQP]
    shr al,4
    cmp al,4
    jb .a
    mov al,4
.a: dec al
    mov ah,12
    mul ah
    add ax,S_SQMN
    xchg ax,bx
    jmp NMSG
S_SQMN: db 'SEQ ARP',0,0,0,0,0,'SEQ EUCLID',0,0,'SEQ TURING',0,0,'SEQ WOLFRAM',0
SQSCL: dw 0xfff,0xab5,0x5ad,0x6ad,0x5ab,0xad5,0x6b5,0x9ad,0x295,0x4a9,0x4e9,0x555,0x001,0x081,0x091,0x089
QRU: db 0                   ; WOLFRAM's rule

; ---------- RH44d: humanise (HUMAN VEL, HUMAN TIME: FZED 64, 65); the first part waits a step and calls these
SQHF:               ; RH44d: a step waiting (HUMAN TIME) plays now
    cmp byte [QHP],0
    jz .r
    mov byte [QHP],0
    call SQSTEP
    cmp word [QHD],0x400    ; (its gate counts MIDI clock ticks from the grid: a note 10 ms or more late gets one tick
    jb .l                   ; more, so a late note is not cut short)
    cmp word [SQOFC],0x7fff
    jae .l
    inc word [SQOFC]
.l: jmp SQLCD
.r: ret
SQHV:               ; RH44d: HUMAN VEL: cl = the velocity, moved at random by up to +/- [SQP+12] (1-127); keeps al
    cmp byte [SQP+12],0
    jz .r
    push ax
    push dx
    mov dl,cl
    call RAND
    sub al,128
    imul byte [SQP+12]      ; (-128 .. 127) x amount / 128
    sar ax,7
    xor dh,dh
    add ax,dx
    cmp ax,1
    jge .a
    mov ax,1
.a: cmp ax,127
    jle .b
    mov ax,127
.b: mov cl,al
    pop dx
    pop ax
.r: ret

%if ($-$$) > 0x3BE
%error the second part of the sequencer is too big for its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404D
    times 0x400-($-$$) db 0x5a
