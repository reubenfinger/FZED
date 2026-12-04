; ---------- RH30: ECHO / COMB with feedback. CC113 (unused by echo before) 0 = as before (one echo of the clean sound);
; 1-127 with ONE ECHO (CC114 < 64) = FEEDBACK: y = x + g' (a + d (b - a)), a = y[n - D] and b = y[n - D - 1] from what
; the echo has already written (this chunk's own output once it is D words in), so the echoes repeat and die away, or
; at short delays ring as a tuned resonator. CC116 is the feedback (g' = g x 127/128, RH32; 31/32 in RH30-RH31: never quite runs away); CC113 is
; the damping d = 0 .. 0.5 (1 bright .. 127 dark: each round trip loses more top, as a string or a pipe). Soft limit:
; above -6 dB the level is squeezed 3 : 1 instead of clipping (a full-scale echo on a full-scale sound just reaches full
; scale). Live and Render (Render runs the live engine for echo). 3 REFLECTIONS (CC114 >= 64) ignores CC113.
EGF: dw 0                   ; feedback gain (Q15)
EDMP: dw 0                  ; damping (Q15, 0 .. 16383)
FBB: dw 0                   ; b: the last a

ECFBQ:              ; ZF=0 when the echo runs with feedback (CC113 > 0, ONE ECHO)
    cmp byte [FXDF],64
    jae .n
    cmp byte [FXREZ],0
    ret
.n: cmp al,al
    ret

ECFBPAR:            ; FXPAR's end: the feedback echo's loop and settings
    call WFPAR              ; RH31
    cmp byte [FXM],12
    jnz .r
    call ECFBQ
    jz .r
    mov ax,[EG]
    mov dx,ax
    sar dx,7                ; RH32: x 127/128 (31/32 before): longer rings; the soft limit keeps it in range
    sub ax,dx
    mov [EGF],ax
    mov al,[FXREZ]
    xor ah,ah
    mov dx,129
    mul dx
    mov [EDMP],ax
    mov word [LVLP],FXLFB
.r: ret

ECPREPF:            ; TBUF = LVN + 1 words of what the echo wrote, from D + 1 words before the chunk (0 before the start)
    mov cx,[LVN]
    inc cx
    mov di,TBUF
    mov bx,[ED]
    inc bx
    mov ax,[LVPOS]
    mov dx,[LVPOS+2]
    sub ax,bx
    sbb dx,0
    jnc .rd
    neg ax                  ; words before the segment's start
    cmp ax,cx
    jbe .z
    mov ax,cx
.z: push ax
    push cx
    mov cx,ax
    push es
    push ds
    pop es
    cld
    xor ax,ax
    rep stosw
    pop es
    pop cx
    pop ax
    sub cx,ax
    jcxz .x
    xor ax,ax
    xor dx,dx
.rd: add ax,[LVSD]
    adc dx,[LVSD+2]
    call LVRDX
.x: push ds
    pop es
    ret

FXLFB:              ; echo with feedback: es:si = cx words (the chunk), TBUF from ECPREPF
    mov di,TBUF+2           ; a for the first word: TBUF[1]; b: TBUF[0]
    mov ax,[TBUF]
    mov [FBB],ax
    mov bp,[ED]             ; words until a comes from this chunk's own output
.l: or bp,bp
    jnz .a
    mov di,LVBUF
.a: dec bp
    mov ax,[di]             ; a
    add di,2
    mov bx,[FBB]
    mov [FBB],ax
    push ax
    sar bx,1
    sar ax,1
    sub bx,ax               ; (b - a) / 2
    mov ax,bx
    imul word [EDMP]
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1                ; dx = (b - a) d
    pop ax
    add ax,dx               ; fb = a + (b - a) d
    imul word [EGF]         ; dx = fb g' / 2
    mov ax,[es:si]
    mov [FXD],ax
    sar ax,1
    add ax,dx               ; h = (x + fb g') / 2
    cwd
    xor ax,dx
    sub ax,dx               ; |h|
    cmp ax,8192
    jbe .k
    sub ax,8192             ; above -6 dB: 3 : 1
    push dx
    mov bx,21846
    mul bx
    mov ax,dx
    add ax,8192
    pop dx
.k: xor ax,dx
    sub ax,dx
    shl ax,1
    cmp word [FXW],16384    ; RH32: fully wet: no call
    jz .w
    call MIXW
.w: mov [es:si],ax
    add si,2
    loop .l
    ret

; ---------- RH31: WAVEFOLDER BIAS (after Mutable Instruments' folders, which fold an offset signal: even harmonics, a
; hollower, Buchla-like tone). CC114 (unused by the wavefolder before): 0-63 off (as before); 64-127 a bias of 0 to
; about half scale added before the fold. What the bias alone folds to is taken off again, so silence stays silence
; (no DC step at the sample's start and end): out = fold(x + b) - fold(b).
WFB: dw 0                   ; bias
WFPAR:              ; ECFBPAR's start: the wavefolder with a bias gets its own loop
    cmp byte [FXM],5
    jnz .r
    mov al,[FXDF]
    sub al,64
    jb .r
    xor ah,ah
    mov dx,260
    mul dx
    mov [WFB],ax
    mov word [LVLP],FXLWB
.r: ret
FXLWB:              ; wavefolder with bias: es:si = cx words. RH32: the fold inline (as FXLT), no call per word
    push cx
    mov ax,[WFB]
    call THS                ; fold(b), this chunk (the table may have been rebuilt)
    mov [FBB],ax
    pop cx
.l: mov ax,[es:si]
    mov [FXD],ax
    add ax,[WFB]
    jno .n
    mov ax,0x7fff
.n: cwd                     ; |x + b|, sign in bp
    mov bp,dx
    xor ax,dx
    sub ax,dx
    mov bx,ax
    shr bx,5
    and bx,0xfffe
    and ax,63
    mov di,[bx+THT+2]
    sub di,[bx+THT]
    imul di
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    mov al,ah
    mov ah,dl
    add ax,[bx+THT]
    xor ax,bp
    sub ax,bp
    sub ax,[FBB]
    jno .m
    mov ax,0x7fff           ; (overflowed: the true result has the other sign)
    js .m
    mov ax,0x8000
.m: cmp word [FXW],16384
    jz .w
    call MIXW
.w: mov [es:si],ax
    add si,2
    loop .l
    ret
