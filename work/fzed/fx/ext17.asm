; ---------- RH45d: EXT module 10: SATURATE, disk sector 80, render effect. Three saturation characters, worked out per
; word (the live FX curve engine has no room left for more shapes). FZED 19 = 80-87 picks it; Render (CC118) runs it.
;   CC113 SHAPE: 0-42 TUBE (asymmetric: the negative half saturates sooner, for even harmonics), 43-85 TAPE (soft, its
;         highs rolled off), 86-127 CONSOLE (gentle: a little odd-harmonic warmth, never hard).
;   CC114 DRIVE: x 1 .. x 8 into it.   CC115 CHARACTER: TUBE how much sooner the negative half saturates (0 none: the
;         same as positive); TAPE how much of the highs go (0 none); CONSOLE unused.   CC116 OUTPUT: as EQ's.
; Each word: x = word / 2 (Q14) x DRIVE, then the shape (SAT: held at +-1.5, c - c^3 / 6.75; CONSOLE: held at +-1.41,
; c - c^3 / 6), x 2, x OUTPUT, held at full scale. TAPE's low-pass starts at 0 from the first word rendered.
    dw 0x4050
    db 1, 1                 ; ABI 1, render effect
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT SATURATE',0
    times 0x20-($-$$) db 0
    jmp near SAINIT         ; +20h
    jmp near SARUN          ; +23h
SAS: db 0                   ; shape: 0 TUBE, 1 TAPE, 2 CONSOLE
SADV: dw 0                  ; DRIVE (Q12)
SAK: dw 0                   ; TUBE: 4096 + 32 CHARACTER (Q12); TAPE: the low-pass step 32767 - 240 CHARACTER (Q15)
SAO: dw 0                   ; OUTPUT (Q12)
SALP: dw 0                  ; TAPE's low-pass
SAINIT:
    mov al,[FXREZ]
    and ax,0x7f
    mov cl,43
    div cl
    mov [SAS],al
    mov al,[FXDF]           ; DRIVE = 4096 + 224 x CC114 (x 1 .. x 7.9)
    and ax,0x7f
    mov dx,224
    mul dx
    add ax,4096
    mov [SADV],ax
    mov al,[FXIN]
    and ax,0x7f
    cmp byte [SAS],1
    jz .tp
    shl ax,5                ; TUBE: 4096 + 32 c
    add ax,4096
    jmp short .k
.tp: mov dx,240             ; TAPE: 32767 - 240 c
    mul dx
    neg ax
    add ax,0x7fff
.k: mov [SAK],ax
    mov al,[FXOUT]          ; OUTPUT: as EQ's
    and ax,0x7f
    cmp al,64
    jae .u
    shl ax,6
    jmp short .o
.u: sub al,64
    mov dl,192
    mul dl
    add ax,4096
.o: mov [SAO],ax
    xor ax,ax
    mov [SALP],ax
    clc
    ret
SAQ12:              ; ax x bx / 4096, held at +-32767
    imul bx
    mov cx,12
.l: sar dx,1
    rcr ax,1
    loop .l
SAS16:              ; dx:ax -> ax held at +-32767
    mov bx,ax
    sar bx,15
    cmp bx,dx
    jz .r
    mov ax,0x7fff
    or dx,dx
    jns .r
    inc ax
.r: ret
SACUB:              ; ax = c, held at +-bx -> c - c^3 x k (k Q15 in di): c^2 / 2 = c c >> 15, c^3 / 2 = c (c^2 / 2) >> 14
    cmp ax,bx
    jle .a
    mov ax,bx
.a: neg bx
    cmp ax,bx
    jge .b
    mov ax,bx
.b: push ax
    mov bx,ax
    imul bx
    shl ax,1
    rcl dx,1
    mov ax,dx
    pop bx
    push bx
    imul bx
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    mov ax,dx
    imul di
    shl ax,1
    rcl dx,1
    pop ax
    sub ax,dx
    cmp ax,16383            ; (at most +-16383)
    jle .c
    mov ax,16383
.c: cmp ax,-16383
    jge .d
    mov ax,-16383
.d: ret
SARUN:              ; cx words at es:si
.w: push cx
    mov ax,[es:si]
    sar ax,1
    mov bx,[SADV]
    call SAQ12              ; x (Q14) x DRIVE
    cmp byte [SAS],2
    jz .cn
    or ax,ax                ; TUBE's negative half: SAT(x k) / k
    jns .p
    cmp byte [SAS],0
    jnz .p
    mov bx,[SAK]
    call SAQ12
    mov bx,24576
    mov di,9710
    call SACUB
    mov cx,12               ; / k: x 4096 / k
    cwd
.m: shl ax,1
    rcl dx,1
    loop .m
    idiv word [SAK]
    jmp short .out
.p: mov bx,24576            ; SAT
    mov di,9710
    call SACUB
    cmp byte [SAS],1
    jnz .out
    sub ax,[SALP]           ; TAPE: lp += (y - lp) k
    imul word [SAK]
    shl ax,1
    rcl dx,1
    add [SALP],dx
    mov ax,[SALP]
    jmp short .out
.cn: mov bx,23170           ; CONSOLE: c held at +-1.41, c - c^3 / 6
    mov di,10923
    call SACUB
.out: cwd                   ; x 2, x OUTPUT
    shl ax,1
    rcl dx,1
    call SAS16
    mov bx,[SAO]
    call SAQ12
    mov [es:si],ax
    add si,2
    pop cx
    dec cx
    jz .x
    jmp .w
.x:
    ret

%if ($-$$) > 0x3A0
%error EXT module 10 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4050
    times 0x400-($-$$) db 0x5a
