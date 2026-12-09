; ---------- RH43: LOOP XFADE, the overlay, disk sector 75 (signature 404Bh at D400h and D7BEh), reached through OVCALL by
; FZED 51 (fx/tools40.asm) after the undo copy (as Normalise: A/B gets the sound back). The loop's end is blended into
; the words just before its start, so the jump from the loop's end back to its start is smooth: the last X words of the
; loop become, little by little, the X words that lead into the start (straight-line weights). X = the longest that
; fits (half the loop, and no more than there is before the loop's start) x FZED 51's amount: 64-127 = 1/64 .. 64/64.
; The loop: the sustain loop, or else the end loop. 'XFADE 01234 W' (the words blended); 'XFADE: NO LOOP', 'XFADE: SHORT'.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
XFB equ THT                 ; the words before the loop's start, a chunk at a time (LVBUF holds the loop's end)

    dw 0x404B
XFGO:
    call LVOFF              ; (live FX: their clean copy back first, as Normalise)
    call L61DB
    mov bx,S_XFL
    mov al,[si+0x12]        ; the sustain loop, else the end loop
    cmp al,8
    jb .lp
    mov al,[si+0x13]
    cmp al,8
    jae .m
.lp: xor ah,ah
    shl ax,2
    mov bx,ax
    mov ax,[si+bx+0x14]     ; the loop's start and end
    mov dx,[si+bx+0x16]
    and dx,0x1f
    mov [XFS],ax
    mov [XFS+2],dx
    mov cx,[si+bx+0x34]
    mov bx,[si+bx+0x36]
    and bx,0x1f
    mov [XFE],cx
    mov [XFE+2],bx
    sub cx,ax               ; half the loop (its words: end - start + 1)
    sbb bx,dx
    add cx,1
    adc bx,0
    shr bx,1
    rcr cx,1
    or bx,bx
    jz .h
    mov cx,0x7fff
.h: cmp cx,0x7fff
    jbe .h2
    mov cx,0x7fff
.h2: mov bx,[si+2]          ; and no more than there is before the start
    and bx,0x1f
    sub ax,[si]
    sbb dx,bx
    jnc .pr
    xor cx,cx               ; (a loop starting before its area: nothing to take)
    jmp short .k
.pr: or dx,dx
    jnz .k
    cmp ax,cx
    jae .k
    mov cx,ax
.k: mov al,[XFV]            ; x the amount (1 .. 64) / 64
    sub al,63
    xor ah,ah
    mul cx
    mov cl,6
.d6: shr dx,1
    rcr ax,1
    dec cl
    jnz .d6
    mov bx,S_XFS
    cmp ax,16
    jb .m
    mov [XFX],ax
    mov [XFN],ax
    inc ax                  ; the weight's step: 2^31 / (X + 1), as 16.16 (two divisions: no overflow)
    mov cx,ax
    mov ax,0x8000
    xor dx,dx
    div cx
    mov [XFI+2],ax
    xor ax,ax
    div cx
    mov [XFI],ax
    xor ax,ax
    mov [XFW],ax
    mov [XFW+2],ax
    mov ax,[XFE]            ; the first word changed: end - X + 1; the first word taken: start - X
    mov dx,[XFE+2]
    sub ax,[XFX]
    sbb dx,0
    add ax,1
    adc dx,0
    mov [XFE],ax
    mov [XFE+2],dx
    mov ax,[XFS]
    mov dx,[XFS+2]
    sub ax,[XFX]
    sbb dx,0
    mov [XFS],ax
    mov [XFS+2],dx
.ch: mov cx,[XFN]           ; a chunk of up to 128
    or cx,cx
    jnz .c0
    jmp .dn
.c0:
    cmp cx,128
    jbe .c1
    mov cx,128
.c1: mov [XFC],cx
    mov ax,[XFS]
    mov dx,[XFS+2]
    mov di,XFB
    call LVRDX
    mov cx,[XFC]
    mov ax,[XFE]
    mov dx,[XFE+2]
    call LVRD
    push ds
    pop es
    mov cx,[XFC]
    xor si,si
.w: mov ax,[XFI]            ; the weight, 0 .. 32767
    add [XFW],ax
    mov ax,[XFI+2]
    adc [XFW+2],ax
    mov bx,[XFW+2]
    mov ax,0x8000
    sub ax,bx
    imul word [si+LVBUF]    ; end word x (1 - w) + start's word x w
    mov di,ax
    mov bp,dx
    mov ax,bx
    imul word [si+XFB]
    add ax,di
    adc dx,bp
    shl ax,1
    rcl dx,1
    mov [si+LVBUF],dx
    add si,2
    loop .w
    mov cx,[XFC]
    mov ax,[XFE]
    mov dx,[XFE+2]
    call LVWR
    push ds
    pop es
    mov cx,[XFC]
    add [XFE],cx
    adc word [XFE+2],0
    add [XFS],cx
    adc word [XFS+2],0
    sub [XFN],cx
    jmp .ch
.dn: mov ax,[XFX]           ; 'XFADE 01234 W'
    xor dx,dx
    mov di,S_XFD+10
    mov cx,5
    call DECN
    mov bx,S_XFD
.m: jmp NMSG

XFS: dd 0                   ; loop start, then the next word taken (before it)
XFE: dd 0                   ; loop end, then the next word changed
XFX: dw 0                   ; X
XFN: dw 0                   ; words still to change
XFC: dw 0                   ; this chunk
XFI: dd 0                   ; the weight's step (16.16)
XFW: dd 0                   ; the weight (high word: 0 .. 32767)
S_XFL: db 'XFADE: NO LOOP',0
S_XFS: db 'XFADE: SHORT',0
S_XFD: db 'XFADE 00000 W',0

%if ($-$$) > 0x3A0
%error the LOOP XFADE overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404B
    times 0x400-($-$$) db 0x5a
