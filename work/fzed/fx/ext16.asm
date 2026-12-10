; ---------- RH45d: EXT module 9: REGION, disk sector 79, render effect. Something done to part of the sound only.
; FZED 19 = 72-79 picks it; Render (CC118) runs it (with undo, as every render).
;   CC113 FROM, CC114 TO: where the part starts and ends, value / 128 of the voice's start .. end (TO: (value + 1) / 128,
;         so 0 .. 127 is the whole). TO at or before FROM: nothing changes.
;   CC115 ACTION: 0-31 SILENCE, 32-63 GAIN, 64-95 FADE IN, 96-127 FADE OUT.
;   CC116 GAIN (for GAIN): 0 silent, 64 unchanged, 127 about +12 dB (as EQ).
; SILENCE and GAIN reach their level over the part's first 32 words and leave it over its last 32 (no clicks); FADE IN
; rises from silence at FROM to the sound at TO, FADE OUT falls from the sound at FROM to silence at TO. Words outside
; the part are left as they are. Places count from the first word rendered (the voice's start; with chop slices,
; through them in order).
    dw 0x404F
    db 1, 1                 ; ABI 1, render effect
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT REGION',0
    times 0x20-($-$$) db 0
    jmp near RGINIT         ; +20h
    jmp near RGRUN          ; +23h
RGA: dd 0                   ; the part: A .. B - 1; its length
RGB: dd 0
RGL: dd 0
RGP: dd 0                   ; the place of the next word
RGT: dw 0                   ; GAIN's target (Q12); SILENCE 0
RGM: db 0                   ; ACTION: 0 SILENCE, 1 GAIN, 2 FADE IN, 3 FADE OUT
RGS: db 0                   ; the length's shift (so it fits 15 bits), for the fades
RGINIT:
    call L61DB              ; the voice: words start .. end
    mov ax,[si+0xc]
    mov dx,[si+0xe]
    and dx,0x1f
    mov cx,[si+0xa]
    and cx,0x1f
    sub ax,[si+8]
    sbb dx,cx
    jnc .n
    xor ax,ax
    xor dx,dx
.n: mov bl,[FXREZ]          ; A = N FROM / 128
    and bl,0x7f
    call RGFR
    mov [RGA],bx
    mov [RGA+2],cx
    mov bl,[FXDF]           ; B = N (TO + 1) / 128
    and bl,0x7f
    inc bl
    call RGFR
    mov [RGB],bx
    mov [RGB+2],cx
    sub bx,[RGA]
    sbb cx,[RGA+2]
    jnc .l
    xor bx,bx
    xor cx,cx
.l: mov [RGL],bx
    mov [RGL+2],cx
    xor ax,ax               ; (the shift: L >> s < 32768)
.s: or cx,cx
    jnz .s1
    test bh,0x80
    jz .s2
.s1: shr cx,1
    rcr bx,1
    inc ax
    jmp short .s
.s2: mov [RGS],al
    mov al,[FXIN]
    and al,0x7f
    mov cl,5
    shr al,cl
    mov [RGM],al
    mov al,[FXOUT]          ; GAIN: as EQ's
    and ax,0x7f
    cmp al,64
    jae .u
    shl ax,6
    jmp short .o
.u: sub al,64
    mov dl,192
    mul dl
    add ax,4096
.o: cmp byte [RGM],0
    jnz .t
    xor ax,ax
.t: mov [RGT],ax
    xor ax,ax
    mov [RGP],ax
    mov [RGP+2],ax
    clc
    ret
RGFR:               ; cx:bx = dx:ax x bl / 128 (keeps dx:ax)
    push ax
    push dx
    mov cl,bl
    xor ch,ch
    push cx
    mul cx                  ; low x f
    mov bx,ax
    mov di,dx
    pop cx
    pop ax                  ; (N's high word)
    push ax
    mul cx                  ; high x f (fits a word)
    add di,ax
    mov cx,7
.r: shr di,1
    rcr bx,1
    loop .r
    mov cx,di
    pop dx
    pop ax
    ret
RGRUN:              ; cx words at es:si
.w: push cx
    mov ax,[RGP]            ; d = P - A (outside the part: as it is)
    mov dx,[RGP+2]
    sub ax,[RGA]
    sbb dx,[RGA+2]
    jc .nx
    cmp dx,[RGL+2]
    jb .in
    ja .nx
    cmp ax,[RGL]
    jae .nx
.in: call RGGAIN            ; bx = the gain here (Q12)
    mov ax,[es:si]
    imul bx
    mov cx,12
.sh: sar dx,1
    rcr ax,1
    loop .sh
    mov bx,ax               ; held at full scale
    sar bx,15
    cmp bx,dx
    jz .st
    mov ax,0x7fff
    or dx,dx
    jns .st
    inc ax
.st: mov [es:si],ax
.nx: add word [RGP],1
    adc word [RGP+2],0
    add si,2
    pop cx
    loop .w
    ret
RGGAIN:             ; dx:ax = d (place in the part) -> bx = the gain (Q12)
    cmp byte [RGM],2
    jae .f
    push ax                 ; SILENCE / GAIN: e = min(d, L - 1 - d, 32); g = 4096 + (T - 4096) e / 32
    push dx
    mov bx,[RGL]
    mov cx,[RGL+2]
    sub bx,1
    sbb cx,0
    sub bx,ax
    sbb cx,dx               ; L - 1 - d
    pop dx
    pop ax
    or dx,dx
    jnz .a1
    cmp ax,32
    jb .a2
.a1: mov ax,32
.a2: or cx,cx
    jnz .b1
    cmp bx,ax
    jae .b1
    mov ax,bx
.b1: mov bx,[RGT]           ; ax = e
    sub bx,4096
    xchg ax,bx
    imul bx
    mov cx,5
.d: sar dx,1
    rcr ax,1
    loop .d
    add ax,4096
    mov bx,ax
    ret
.f: mov cl,[RGS]            ; FADE: r = d / L (Q12), both shifted to fit; FADE OUT 4096 - r
    xor ch,ch
    mov bx,[RGL]
    push word [RGL+2]
    pop di
    jcxz .g
.fs: shr dx,1
    rcr ax,1
    shr di,1
    rcr bx,1
    loop .fs
.g: mov cx,12               ; (d << 12) / L: d < L < 32768
.g2: shl ax,1
    rcl dx,1
    loop .g2
    div bx
    cmp byte [RGM],3
    jb .fi
    neg ax
    add ax,4096
.fi: mov bx,ax
    ret

%if ($-$$) > 0x3A0
%error EXT module 9 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404F
    times 0x400-($-$$) db 0x5a
