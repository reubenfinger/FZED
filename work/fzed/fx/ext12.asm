; ---------- RH45: EXT module 13: TRANSIENT, disk sector 66, render effect. A transient shaper and compressor for drums
; and one-shots. FZED 19 = 104-111 picks it; Render (CC118) runs it.
;   CC113 ATTACK: 64 unchanged; up makes each attack louder (to about +7 dB on a hard hit), down softens it (to silence
;         at the hit's peak at 0).
;   CC114 SUSTAIN: 64 unchanged; up raises what follows the attack (the body and tail, to about x 2), down shortens it.
;   CC115 COMPRESS: 0 off; up levels the sound (a soft compressor on its slow level: about -6 dB at -18 dBFS and -19 dB
;         at full scale with 127).
;   CC116 OUTPUT: 0 silent, 64 unchanged, 127 about +12 dB (as EQ). Peaks past full scale are held at full scale.
; Four envelope followers on |x| (one-pole, shifts): eF fast attack (>> 2), eS slower attack (>> 6), both releasing
; >> 7; rF fast attack, fast release (>> 6), rS fast attack, slow release (>> 10). The attack part is eF - eS, the sustain part rS - rF;
; every 8 words the gain is worked out again from them:
;   g  = 4096 + 64 (kA (eF - eS) + kS (rS - rF)) / ((eS + rS) / 2 + 64)     (kA = ATTACK - 64, kS = SUSTAIN - 64)
;   gc = 4096 x 4096 / (4096 + COMPRESS rS / 128)
;   G  = g gc / 4096, then x OUTPUT gain / 4096 (Q12, at most 32767)
; and each word becomes x G / 4096. The envelopes start at 0 from the first word rendered and run on through the voice
; and its slices, as EQ's filters do.
    dw 0x4042
    db 1, 1                 ; ABI 1, render effect
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT TRANSIENT',0
    times 0x20-($-$$) db 0
    jmp near TRINIT         ; +20h
    jmp near TRRUN          ; +23h
TRKA: dw 0                  ; ATTACK - 64, SUSTAIN - 64 (signed)
TRKS: dw 0
TRC: dw 0                   ; COMPRESS 0-127
TRO: dw 0                   ; output gain, Q12
TREF: dw 0                  ; the envelopes (0 - 32767)
TRES: dw 0
TRRF: dw 0
TRRS: dw 0
TRG: dw 4096                ; the gain now, Q12
TRN: db 0                   ; words to the next gain
TRINIT:
    xor ah,ah
    mov al,[FXREZ]
    and al,0x7f
    sub ax,64
    mov [TRKA],ax
    mov al,[FXDF]
    and ax,0x7f
    sub ax,64
    mov [TRKS],ax
    mov al,[FXIN]
    and ax,0x7f
    mov [TRC],ax
    mov al,[FXOUT]
    and ax,0x7f
    cmp al,64
    jae .u
    shl ax,6
    jmp short .o
.u: sub al,64
    mov dl,192
    mul dl
    add ax,4096
.o: mov [TRO],ax
    xor ax,ax
    mov [TREF],ax
    mov [TRES],ax
    mov [TRRF],ax
    mov [TRRS],ax
    mov word [TRG],4096
    mov [TRN],al
    clc
    ret
TRENV:              ; ax = |x| (kept), bx = the envelope, cl = attack shift, ch = release shift
    mov dx,[bx]
    cmp ax,dx
    jbe .rl
    push ax
    sub ax,dx
    shr ax,cl
    add [bx],ax
    pop ax
    ret
.rl: sub dx,ax
    xchg cl,ch
    shr dx,cl
    xchg cl,ch
    sub [bx],dx
    ret
TRRUN:              ; cx words at es:si
.w: push cx
    mov ax,[es:si]
    or ax,ax
    jns .p
    neg ax
    jns .p
    dec ax                  ; (|-32768| as 32767)
.p: mov bx,TREF
    mov cx,0x0702           ; eF: attack >> 2, release >> 7
    call TRENV
    mov bx,TRES
    mov cl,6                ; eS: attack >> 6, release >> 7 (so eF - eS lasts the attack only)
    call TRENV
    mov bx,TRRF
    mov cx,0x0602           ; rF: attack >> 2, release >> 6
    call TRENV
    mov bx,TRRS
    mov ch,10               ; rS: attack >> 2, release >> 10
    call TRENV
    dec byte [TRN]
    jns .ap
    mov byte [TRN],7
    call TRGAIN
.ap: mov ax,[es:si]         ; x G / 4096 (dx:ax >> 12), held at full scale
    imul word [TRG]
    mov cl,12
    shr ax,cl
    mov bx,dx
    mov cl,4
    shl bx,cl
    or ax,bx
    mov cl,12
    sar dx,cl
    mov bx,ax
    mov cl,15
    sar bx,cl
    cmp bx,dx
    jz .st                  ; (fits 16 bits)
    mov ax,0x7fff
    or dx,dx
    jns .st
    inc ax                  ; 8000h
.st: mov [es:si],ax
    inc si
    inc si
    pop cx
    loop .w
    ret
TRGAIN:             ; TRG from the envelopes
    mov ax,[TREF]           ; num = kA (eF - eS) + kS (rS - rF), 32-bit
    sub ax,[TRES]
    imul word [TRKA]
    mov bx,ax
    mov cx,dx
    mov ax,[TRRS]
    sub ax,[TRRF]
    imul word [TRKS]
    add ax,bx
    adc dx,cx
    mov bx,6                ; x 64
.m6: shl ax,1
    rcl dx,1
    dec bx
    jnz .m6
    mov bx,[TRES]           ; den = (eS + rS) / 2 + 64, at most 7FFFh
    add bx,[TRRS]
    rcr bx,1
    add bx,64
    jns .dn
    mov bx,0x7fff
.dn: push ax                ; |num| at or past den x 32768: held at +-32767
    push dx
    or dx,dx
    jns .ab
    not dx
    neg ax
    sbb dx,-1
.ab: mov cx,bx
    shr cx,1
    cmp dx,cx
    pop dx
    pop ax
    jb .dv
    mov ax,0x7fff
    or dx,dx
    jns .g
    mov ax,-0x7fff
    jmp short .g
.dv: idiv bx
.g: add ax,4096             ; g = 4096 + D, 0 .. 32767
    jo .gh
    or ax,ax
    jns .gc
    xor ax,ax
    jmp short .gc
.gh: mov ax,0x7fff
.gc: mov [TRG],ax
    mov ax,[TRRS]           ; gc = 4096 x 4096 / (4096 + COMPRESS rS / 128)
    mul word [TRC]
    mov cx,7
.d7: shr dx,1
    rcr ax,1
    loop .d7
    add ax,4096
    mov bx,ax
    mov dx,0x100
    xor ax,ax
    div bx
    mul word [TRG]          ; G = g gc / 4096
    call TRQ12
    mul word [TRO]          ; x OUTPUT / 4096
    call TRQ12
    mov [TRG],ax
    ret
TRQ12:              ; dx:ax (unsigned) >> 12, at most 32767
    mov cx,12
.l: shr dx,1
    rcr ax,1
    loop .l
    or dx,dx
    jnz .h
    or ax,ax
    jns .r
.h: mov ax,0x7fff
.r: ret

%if ($-$$) > 0x3A0
%error EXT module 13 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4042
    times 0x400-($-$$) db 0x5a
