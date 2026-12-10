; ---------- RH45: EXT module 14: SWELL, disk sector 67, tool. A reverse swell: the reverb rises INTO the sound. FZED 19 =
; 112-119 picks it; Render (CC118) runs it. The edit voice is copied into a new voice (the first empty one) with the swell
; ahead of the sound; the edit voice is left as it was.
;   CC113 TAIL: how long the swell is: (value + 1) x 512 words at 36K (about 14 ms .. 1.8 s; the same time at 18K, 9K,
;         4.5K). CC114 SIZE: the reverb's delay, 256 + 64 x value words at 36K (7 .. 233 ms). CC115 DAMP: 0 bright,
;         127 dark (the feedback's low-pass). CC116 DECAY: the feedback, 0.5 .. 0.965. CC117 MIX: how loud the reverb
;         is (0 none: the sound with silence ahead of it).
; How: the sound is reversed (the TAIL's silence after it), run through two allpass diffusers (113 and 211 words, in
; THT) and a damped feedback comb (SIZE; its delay line is the new voice's own memory), the result written backwards so
; it reads forwards; then the sound itself is added where it belongs, after the swell. The new voice's start is the
; swell's start, its end the sound's end; the sound's loops and the rest of its voice data come with it. Its name is
; the source's first 7 characters and SWL. THT is the live FX curve's room: the curve is built again when next needed.
; The second half (the sound added, the message) is in sector 86 (fx/ext13b.asm); the settings pass between them in THT.
    dw 0x4043
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT SWELL',0
    times 0x20-($-$$) db 0
    clc                     ; +20h init: nothing to check
    ret
    nop
    jmp near SWRUN          ; +23h
%include "fx/swvar.inc"
SWD: dw 0                   ; the comb's delay (words)
SWK: dw 0                   ; DAMP: the low-pass's step (Q15)
SWG: dw 0                   ; DECAY: the feedback (Q15)
SWCW: dw 0                  ; delayed words read
SWLP: dw 0                  ; the low-pass
SWI1: dw 0                  ; the allpasses' places (bytes)
SWI2: dw 0
S_SWE: db 'SWELL: NO VOICE',0
S_SWF: db 'SWELL: NO SLOT',0
S_SWM: db 'SWELL: NO MEMORY',0
SWRUN:              ; si = the edit voice
    cld
    mov bx,S_SWE
    cmp word [si+0x10],0
    jnz .h
.m: jmp NMSG
.h: mov [SWSRC],si
    mov ax,[GSAVE]          ; the sound: GSAVE .. AE, as BACKUP
    mov dx,[GSAVE+2]
    and dx,0x1f
    mov [SWG0],ax
    mov [SWG0+2],dx
    mov cx,[AEL]
    mov bx,[AEH]
    and bx,0x1f
    sub cx,ax
    sbb bx,dx
    jc .m0
    add cx,1
    adc bx,0
    mov [SWN],cx
    mov [SWN+2],bx
    xor cx,cx               ; the settings, in words at this rate
    mov cl,[si+0xb1]
    and cl,3
    mov al,[FXREZ]          ; T = (TAIL + 1) x 512 >> rate
    and ax,0x7f
    inc ax
    xor dx,dx
    mov bx,9
.t9: shl ax,1
    rcl dx,1
    dec bx
    jnz .t9
    push cx
.tr: jcxz .td
    shr dx,1
    rcr ax,1
    dec cx
    jmp short .tr
.td: pop cx
    mov [SWT],ax
    mov [SWT+2],dx
    add ax,[SWN]
    adc dx,[SWN+2]
    mov [SWL],ax
    mov [SWL+2],dx
    mov al,[FXDF]           ; D = (256 + 64 x SIZE) >> rate, at least 128
    and ax,0x7f
    shl ax,6
    add ah,1
    shr ax,cl
    cmp ax,128
    jae .dd
    mov ax,128
.dd: mov [SWD],ax
    mov al,[FXIN]           ; K = 32767 - 192 x DAMP
    and ax,0x7f
    mov dx,192
    mul dx
    neg ax
    add ax,0x7fff
    mov [SWK],ax
    mov al,[FXOUT]          ; G = 16384 + 120 x DECAY
    and ax,0x7f
    mov dx,120
    mul dx
    add ax,16384
    mov [SWG],ax
    mov al,[FXMODE+5]
    and ax,0x7f
    mov [SWM],ax
    mov di,0x2288           ; the first empty voice slot
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    mov bx,S_SWF
.m0: jmp NMSG
.got: mov [SWDST],di
    mov ax,[SWL]
    mov dx,[SWL+2]
    add ax,8                ; + 8 guard words
    adc dx,0
    push di
    push dx
    push ax
    push word 0
    push di
    APIC 117,8
    pop di
    or bx,bx
    jz .al
    mov bx,S_SWM
    jmp NMSG
.al: mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [SWNEW],ax
    mov [SWNEW+2],dx
    mov byte [CVAL],0       ; THT is ours now
    mov byte [RSHC],0
    xor ax,ax               ; the diffusers empty
    mov di,SWA1
    mov cx,(0x1E2+211*2-0x100)/2
    rep stosw
    mov [SWLP],ax
    mov [SWI1],ax
    mov [SWI2],ax
    mov [SWP],ax
    mov [SWP+2],ax
    call SWP1
    push word SXP2          ; the rest: the sound added after the swell, in sector 86 (fx/ext13b.asm)
    push word 0x4056
    jmp OVCALL

SWBLK:              ; SWB = min(128, L - P); ZF=1 when nothing is left; dx:ax = L - P
    mov ax,[SWL]
    mov dx,[SWL+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    mov cx,128
    or dx,dx
    jnz .b
    cmp ax,cx
    jae .b
    mov cx,ax
.b: mov [SWB],cx
    or cx,cx
    ret

SWRD:               ; cx words from the new voice at word NEW + dx:ax into [di]
    add ax,[SWNEW]
    adc dx,[SWNEW+2]
SWRDA:              ; (dx:ax already the address)
    jcxz .r
    call LVRDX
    push ds
    pop es
.r: ret

SWP1:               ; the reversed sound, diffused, through the comb; written backwards: w(n) at NEW + L - 1 - n
.l: call SWBLK
    jnz .go
    ret
.go: xor bx,bx              ; the reversed sound's words here: c = min(B, N - P) (0 past it), read from G0 + N - P - c
    mov ax,[SWN]
    mov dx,[SWN+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    jc .c0
    or dx,dx
    jnz .cB
    cmp ax,cx
    jae .cB
    mov bx,ax
    jmp short .c0
.cB: mov bx,cx
.c0: mov [SWCU],bx
    mov cx,bx
    mov ax,[SWN]
    mov dx,[SWN+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    sub ax,bx
    sbb dx,0
    add ax,[SWG0]
    adc dx,[SWG0+2]
    mov di,SWC
    call SWRDA
    mov ax,[SWP]            ; the delayed words: cnt = B if P >= D, else P + B - D (at least 0); from NEW + L - P + D - B
    mov dx,[SWP+2]
    mov cx,[SWB]
    sub ax,[SWD]
    sbb dx,0
    jnc .cw
    add ax,cx
    jg .cw2
    xor cx,cx
    jmp short .cw
.cw2: mov cx,ax
.cw: mov [SWCW],cx
    mov ax,[SWL]
    mov dx,[SWL+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    add ax,[SWD]
    adc dx,0
    sub ax,[SWB]
    sbb dx,0
    mov di,LVBUF
    call SWRD
    xor si,si               ; j
.j: xor ax,ax               ; u(j) = SWC[c - 1 - j] (0 past c)
    mov bx,[SWCU]
    sub bx,si
    jbe .u
    dec bx
    shl bx,1
    mov ax,[bx+SWC]
    sar ax,1
.u: mov bx,SWA1             ; two diffusers
    mov di,SWI1
    mov cx,113*2
    call SWAP
    mov bx,SWA2
    mov di,SWI2
    mov cx,211*2
    call SWAP
    sar ax,1                ; (the comb runs at a quarter of full scale)
    push ax
    mov bx,[SWB]            ; wd = LVBUF[B - 1 - j] if j >= B - cnt
    sub bx,si
    dec bx                  ; bx = B - 1 - j
    xor ax,ax
    cmp bx,[SWCW]
    jae .wd
    shl bx,1
    mov ax,[bx+LVBUF]
.wd: sub ax,[SWLP]          ; lp += (wd - lp) K
    imul word [SWK]
    call SWQ15
    add [SWLP],ax
    mov ax,[SWLP]           ; w = e + lp G, at most +-16383
    imul word [SWG]
    call SWQ15
    pop dx
    add ax,dx
    call SWSAT
    mov bx,[SWB]
    sub bx,si
    dec bx
    shl bx,1
    mov [bx+LVBUF],ax
    inc si
    cmp si,[SWB]
    jb .j
    mov ax,[SWL]            ; LVBUF to NEW + L - P - B
    mov dx,[SWL+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    sub ax,[SWB]
    sbb dx,0
    call SWWR
    jmp .l

SWWR:               ; LVBUF (SWB words) to NEW + dx:ax; P += SWB
    add ax,[SWNEW]
    adc dx,[SWNEW+2]
    mov cx,[SWB]
    call LVWR
    push ds
    pop es
    mov ax,[SWB]
    add [SWP],ax
    adc word [SWP+2],0
    ret

SWAP:               ; allpass at bx, its place at [di] (bytes), cx its length (bytes): ax = x -> ax = y
    push si
    mov si,[di]             ; d = buf[i]; y = d - x / 2; buf[i] = x + y / 2 (both held at +-32767)
    mov dx,ax
    sar dx,1
    neg dx
    add dx,[bx+si]
    jno .y
    mov dx,0x7fff
    js .y
    inc dx
.y: push dx
    sar dx,1
    add ax,dx
    jno .s
    mov ax,0x7fff
    js .s
    inc ax
.s: mov [bx+si],ax
    inc si
    inc si
    cmp si,cx
    jb .i
    xor si,si
.i: mov [di],si
    pop ax
    pop si
    ret

SWQ15:              ; dx:ax >> 15 -> ax (the product of two 16-bit numbers, small enough to fit)
    shl ax,1
    rcl dx,1
    mov ax,dx
    ret
SWSAT:              ; ax held at +-16383
    cmp ax,16383
    jle .a
    mov ax,16383
.a: cmp ax,-16384
    jge .b
    mov ax,-16384
.b: ret

%if ($-$$) > 0x3A0
%error EXT module 14 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4043
    times 0x400-($-$$) db 0x5a
