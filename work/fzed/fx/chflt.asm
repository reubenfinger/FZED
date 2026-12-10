; ---------- RH45b: character filters for the render-only FILTER (FX mode 8), one disk sector each, loaded by the filter
; overlay (fx/ov21.asm SVGO) when CC114 MODEL is past 31: 32-63 LADDER (sector 82), 64-95 MS-20 (83), 96-127 SEM (84).
; (CC114: FILTER had no use for it, and it starts at 0: the SVF, as before.)
; The render is the filter overlay's own (fx/svframe.mac: start..loop from silence, the loop settled twice, loop..end).
; Each word: x = word / 2 (half scale, Q14) x DRIVE (CC113: x 1 .. x 4), then the model, then x 2, mixed with CC117.
; CC115 cutoff (g = the SVF table's f, at most 0.81), CC116 resonance, CC94 the output (as the SVF: 0-42 low-pass,
; 43-85 band-pass, 86-127 high-pass; SEM: a sweep from low-pass through notch (64) to high-pass).
;   LADDER (a Moog-style 4-pole): u = SAT(x - k y4), k 0 .. 4 (self-oscillation near the top); four one-pole stages;
;          LP = y4 (1 + k / 4), BP = 2 (y2 - 2 y3 + y4), HP = u - 4 y1 + 6 y2 - 4 y3 + y4.
;   MS-20 (a Korg35-style 2-pole): u = SAT(x + k (y1 - y2)), k 0 .. 2.5 (the band fed back: it screams);
;          LP = y2, BP = 2 (y1 - y2), HP = u - 2 y1 + y2.
;   SEM (an Oberheim-style state variable filter, its integrators soft): high = x - low - d band, d 2 .. 0.12;
;          band = SAT(band + f SAT(high)), low += f band; out = low + high m / 64 (m < 64) or low (127 - m) / 64 + high.
; SAT is a soft clip: c = x held at +-1.5, c - c^3 / 6.75 (+-1.0 at +-1.5).
%include "fx/svframe.mac"
%macro CHFILT 3             ; prefix, signature, model (1 LADDER, 2 MS-20, 3 SEM)
    dw %2
    db 0, 0
    dw 0, 0, 0, 0
%if %3 == 1
    db 'LADDER',0
%elif %3 == 2
    db 'MS-20',0
%else
    db 'SEM',0
%endif
    times 0x20-($-$$) db 0
%1GO:               ; (+20h) FXONE, through the filter overlay: voice si through this filter with the CC settings now
    push si
    call %1PAR
    pop si
    jmp %1RONE
%1G: dw 0                   ; g (Q15)
%1K: dw 0                   ; k (Q12) or SEM's damping d (Q14)
%1DV: dw 0                  ; DRIVE (Q12)
%1T: db 0                   ; CC94
%1Y: dw 0,0,0,0             ; the stages (SEM: low, band)
%1U: dw 0                   ; u (SEM: high)
%1DRY: dw 0
%1PAR:
    mov bl,[FXIN]           ; g = f of the cutoff table
    and bx,0x7f
    shl bx,1
    mov ax,[cs:bx+SVFT]
    add ax,ax
    mov [%1G],ax
    mov al,[FXOUT]          ; resonance r 0-127
    and ax,0x7f
%if %3 == 1
    shl ax,7                ; k = r x 128 (Q12: 0 .. 3.97)
%elif %3 == 2
    mov dx,80               ; k = r x 80 (Q12: 0 .. 2.48)
    mul dx
%else
    mov dx,242              ; d = 32767 - 242 r (Q14: 2.0 .. 0.12)
    mul dx
    neg ax
    add ax,0x7fff
%endif
    mov [%1K],ax
    mov al,[FXREZ]          ; DRIVE = 4096 + 96 x CC113 (x 1 .. x 4)
    and ax,0x7f
    mov dx,96
    mul dx
    add ax,4096
    mov [%1DV],ax
    mov al,[FXRF]
    mov [%1T],al
    ret
%1CLR:
    xor ax,ax
    mov [%1Y],ax
    mov [%1Y+2],ax
    mov [%1Y+4],ax
    mov [%1Y+6],ax
    ret
%1M15:              ; ax = ax x bx / 32768 (floor)
    imul bx
    shl ax,1
    rcl dx,1
    mov ax,dx
    ret
%1S16:              ; dx:ax -> ax held at +-32767
    mov bx,ax
    sar bx,15
    cmp bx,dx
    jz .r
    mov ax,0x7fff
    or dx,dx
    jns .r
    inc ax
.r: ret
%1Q12:              ; ax x bx / 4096, held at +-32767
    imul bx
    mov cl,12
    shr ax,cl
    mov bx,dx
    mov cl,4
    shl bx,cl
    or ax,bx
    mov cl,12
    sar dx,cl
    jmp %1S16
%1SAT:              ; ax -> SAT(ax): c held at +-24576 (1.5), c - c^3 / 6.75, at most +-16383
    cmp ax,24576
    jle .a
    mov ax,24576
.a: cmp ax,-24576
    jge .b
    mov ax,-24576
.b: push ax
    mov bx,ax
    imul bx                 ; c^2 / 2 (Q14): c c >> 15
    shl ax,1
    rcl dx,1
    mov ax,dx
    pop bx
    push bx
    imul bx                 ; c^3 / 2 (Q14): c (c^2 / 2) >> 14
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    mov ax,dx
    mov bx,9710
    call %1M15
    pop bx
    sub bx,ax
    mov ax,bx
    cmp ax,16383
    jle .c
    mov ax,16383
.c: cmp ax,-16383
    jge .d
    mov ax,-16383
.d: ret
%1LP:               ; [di] += (ax - [di]) g / 32768; ax = the new [di]
    sub ax,[di]
    mov bx,[%1G]
    call %1M15
    add ax,[di]
    mov [di],ax
    ret
%1ACC:              ; cx:bp += ax x dx (dx -4 .. 6, small)
    imul dx
    add bp,ax
    adc cx,dx
    ret
%1K8:               ; cx words at es:si through the filter, mixed with CC117
.l: push cx
    mov ax,[es:si]
    mov [%1DRY],ax
    sar ax,1
    mov bx,[%1DV]
    call %1Q12              ; x (Q14) x DRIVE
%if %3 == 1
    push ax
    mov ax,[%1Y+6]          ; u = SAT(x - k y4)
    mov bx,[%1K]
    call %1Q12
    pop bx
    sub bx,ax
    jno .u
    mov bx,0x7fff
    js .u
    inc bx
.u: mov ax,bx
    call %1SAT
    mov [%1U],ax
    mov di,%1Y              ; four stages
    call %1LP
    add di,2
    call %1LP
    add di,2
    call %1LP
    add di,2
    call %1LP               ; ax = y4
    mov bl,[%1T]
    cmp bl,43
    jae .bp
    push ax                 ; LP: y4 + y4 k / 4 (Q12 k: >> 14)
    imul word [%1K]
    mov cx,14
.k4: sar dx,1
    rcr ax,1
    loop .k4
    pop bx
    add ax,bx
    cwd
    jmp short .w
.bp: xor bp,bp
    xor cx,cx
    cmp bl,86
    jae .hp
    mov ax,[%1Y+2]          ; BP: 2 (y2 - 2 y3 + y4)
    mov dx,2
    call %1ACC
    mov ax,[%1Y+4]
    mov dx,-4
    call %1ACC
    mov ax,[%1Y+6]
    mov dx,2
    call %1ACC
    jmp short .acc
.hp: mov ax,[%1U]           ; HP: u - 4 y1 + 6 y2 - 4 y3 + y4
    mov dx,1
    call %1ACC
    mov ax,[%1Y]
    mov dx,-4
    call %1ACC
    mov ax,[%1Y+2]
    mov dx,6
    call %1ACC
    mov ax,[%1Y+4]
    mov dx,-4
    call %1ACC
    mov ax,[%1Y+6]
    mov dx,1
    call %1ACC
.acc: mov ax,bp
    mov dx,cx
%elif %3 == 2
    push ax
    mov ax,[%1Y]            ; u = SAT(x + k (y1 - y2))
    sub ax,[%1Y+2]
    mov bx,[%1K]
    call %1Q12
    pop bx
    add bx,ax
    jno .u
    mov bx,0x7fff
    js .u
    inc bx
.u: mov ax,bx
    call %1SAT
    mov [%1U],ax
    mov di,%1Y
    call %1LP
    add di,2
    call %1LP               ; ax = y2
    mov bl,[%1T]
    cwd
    cmp bl,43
    jb .w                   ; LP: y2
    xor bp,bp
    xor cx,cx
    cmp bl,86
    jae .hp
    mov ax,[%1Y]            ; BP: 2 (y1 - y2)
    mov dx,2
    call %1ACC
    mov ax,[%1Y+2]
    mov dx,-2
    call %1ACC
    jmp short .acc
.hp: mov ax,[%1U]           ; HP: u - 2 y1 + y2
    mov dx,1
    call %1ACC
    mov ax,[%1Y]
    mov dx,-2
    call %1ACC
    mov ax,[%1Y+2]
    mov dx,1
    call %1ACC
.acc: mov ax,bp
    mov dx,cx
%else
    cwd                     ; high = x - low - d band (Q14 d)
    mov bp,ax
    mov cx,dx
    mov ax,[%1Y]
    mov dx,-1
    call %1ACC
    mov ax,[%1Y+2]
    imul word [%1K]
    mov bx,2                ; d band >> 14
.d4: shl ax,1
    rcl dx,1
    dec bx
    jnz .d4
    mov ax,dx
    neg ax
    cwd
    add bp,ax
    adc cx,dx
    mov ax,bp
    mov dx,cx
    call %1S16
    mov [%1U],ax
    call %1SAT              ; band = SAT(band + f SAT(high))
    mov bx,[%1G]
    call %1M15
    add ax,[%1Y+2]
    jno .b
    mov ax,0x7fff
    js .b
    inc ax
.b: call %1SAT
    mov [%1Y+2],ax
    mov bx,[%1G]            ; low += f band (held)
    call %1M15
    add ax,[%1Y]
    jno .lo
    mov ax,0x7fff
    js .lo
    inc ax
.lo: mov [%1Y],ax
    mov bl,[%1T]            ; morph: m < 64: low + high m / 64; else low (127 - m) / 64 + high
    xor bh,bh
    cmp bl,64
    jae .m2
    mov ax,[%1U]
    imul bx
    mov cx,6
.s6: sar dx,1
    rcr ax,1
    loop .s6
    mov bp,ax
    mov cx,dx
    mov ax,[%1Y]
    cwd
    jmp short .ms
.m2: neg bx
    add bx,127
    mov ax,[%1Y]
    imul bx
    mov cx,6
.s7: sar dx,1
    rcr ax,1
    loop .s7
    mov bp,ax
    mov cx,dx
    mov ax,[%1U]
    cwd
.ms: add ax,bp
    adc dx,cx
%endif
.w: shl ax,1                ; x 2 (back to full scale), held; then the mix with CC117 as the SVF's
    rcl dx,1
    call %1S16
    cmp word [FXW],16384
    jz .st
    mov bx,[%1DRY]
    sub ax,bx
    jo .o
    imul word [FXW]
.j: shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    add dx,bx
    mov ax,dx
.st: mov [es:si],ax
    add si,2
    pop cx
    dec cx
    jz .x
    jmp .l
.x: ret
.o: call MIXOV
    jmp .j
    SVFRAME %1
%if ($-$$) > 0x3A0
%error a character filter reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw %2
    times 0x400-($-$$) db 0x5a
%endmacro
