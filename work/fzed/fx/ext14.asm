; ---------- RH45: EXT module 15: STRETCH, disk sector 68, tool. Time stretch: the edit voice made longer or shorter at
; the same pitch, into a new voice (the first empty one); the edit voice is left as it was. FZED 19 = 120-127 picks it;
; Render (CC118) runs it.
;   CC113 LENGTH: value / 8: x 0.5, 0.625, 0.75, 0.8, 0.875, 0.94, 1 (a copy), 1.125, 1.25, 1.33, 1.5, 1.75, 2, 2.5, 3, 4.
;   CC114 GRAIN: the hop between grains, (64 + 8 x value) words at 36K (1.8 .. 30 ms; the same time at lower rates);
;         each grain is two hops long. Short grains suit drums, long ones pads.
;   CC115 LOCK: 0 off; up: attacks are kept whole (more of them the higher): where a 32-word block is more than twice as
;         loud as the one before it (and louder than (128 - LOCK) x 128), the next grain starts there, at full level,
;         instead of fading in, and the grains after it do not go back into it.
; How (granular overlap-add): output hop k (Ho words) = the grain at input place p(k), fading in (j / Ho), plus the grain
; at p(k-1) + Ho, fading out; p(k) = k Ho / LENGTH (with LOCK, never before the last attack + Ho). Past the sound's
; end, silence. The new voice: LENGTH x the words, start and end on it, the loops scaled to it; the name is the
; source's first 7 characters and STR.
    dw 0x4044
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT STRETCH',0
    times 0x20-($-$$) db 0
    clc                     ; +20h init: nothing to check
    ret
    nop
    jmp near TSRUN          ; +23h
%include "fx/stvar.inc"
TSFT: dw 128,160,192,205,224,240,256,288,320,341,384,448,512,640,768,1024   ; LENGTH, Q8
S_TSE: db 'STRETCH:NO VOICE',0
S_TSF: db 'STRETCH: NO SLOT',0
S_TSM: db 'STRETCH:NO MEMORY',0
TSRUN:              ; si = the edit voice
    cld
    mov bx,S_TSE
    cmp word [si+0x10],0
    jnz .h
.m: jmp NMSG
.h: mov [TSSRC],si
    mov ax,[GSAVE]
    mov dx,[GSAVE+2]
    and dx,0x1f
    mov [TSG0],ax
    mov [TSG0+2],dx
    mov cx,[AEL]
    mov bx,[AEH]
    and bx,0x1f
    sub cx,ax
    sbb bx,dx
    jc .m0
    add cx,1
    adc bx,0
    mov [TSN],cx
    mov [TSN+2],bx
    mov bl,[FXREZ]          ; F
    and bx,0x78
    shr bx,2
    mov ax,[bx+TSFT]
    mov [TSF],ax
    mul word [TSN]          ; M = N F / 256
    mov cx,ax
    mov bx,dx
    mov ax,[TSF]
    mul word [TSN+2]
    add bx,ax
    mov al,ch
    mov ah,bl
    mov [TSM],ax
    mov al,bh
    xor ah,ah
    mov [TSM+2],ax
    xor cx,cx               ; Ho = (64 + 8 GRAIN) >> rate, at least 16
    mov cl,[si+0xb1]
    and cl,3
    mov al,[FXDF]
    and ax,0x7f
    shl ax,3
    add ax,64
    shr ax,cl
    cmp ax,16
    jae .ho
    mov ax,16
.ho: mov [TSHO],ax
    mov bx,ax               ; Hi = Ho 256 / F (whole, remainder)
    xor dx,dx
    mov dl,ah
    mov ah,al
    xor al,al
    div word [TSF]
    mov [TSHI],ax
    mov [TSHR],dx
    xor dx,dx               ; wstep = 32768 / Ho
    mov ax,0x8000
    div bx
    mov [TSWS],ax
    mov al,[FXIN]           ; LOCK: 0 off, else the level (128 - LOCK) x 128
    and ax,0x7f
    jz .lk
    neg ax
    add ax,128
    mov cl,7
    shl ax,cl
.lk: mov [TSLK],ax
    mov di,0x2288           ; the first empty voice slot
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    mov bx,S_TSF
.m0: jmp NMSG
.got: mov [TSDST],di
    mov ax,[TSM]
    mov dx,[TSM+2]
    add ax,8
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
    mov bx,S_TSM
    jmp NMSG
.al: mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [TSNEW],ax
    mov [TSNEW+2],dx
    push word TSRUN2        ; the rest in sector 80 (fx/ext14b.asm): the grains, the voice data, the message
    push word 0x4050
    jmp OVCALL

%if ($-$$) > 0x3A0
%error EXT module 15 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4044
    times 0x400-($-$$) db 0x5a
