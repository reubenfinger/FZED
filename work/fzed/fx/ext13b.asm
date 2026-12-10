; ---------- RH45: SWELL's second half, disk sector 81 (signature 4051h): the sound added after the swell, then the message.
; EXT module 14 (fx/ext13.asm, sector 67) hands over with OVCALL; the settings are in THT (fx/swvar.inc). Not an EXT
; module (no build stamp: FZED 19 module 11 shows BAD MODULE).
    dw 0x4051
    db 0, 0
    dw 0, 0, 0, 0
    db 'SWELL 2',0
    times 0x20-($-$$) db 0
%include "fx/swvar.inc"
S_SWD: db 'SWELL IN V00',0
SXP2:               ; the new voice's data, then the sound added after the swell: word p = sound(p - T) + wet(p) x MIX / 32
    cld
    mov di,[SWDST]
    mov si,[SWSRC]          ; the voice data after the allocation's own 8 bytes; addresses in the sound moved by
    add si,8                ; NEW + T - G0; the start is the swell's
    add di,8
    mov cx,0xb8
    push ds
    pop es
    rep movsb
    mov di,[SWDST]
    mov ax,[SWNEW]
    add ax,[SWT]
    mov dx,[SWNEW+2]
    adc dx,[SWT+2]
    sub ax,[SWG0]
    sbb dx,[SWG0+2]
    mov [SWP],ax            ; (the shift, for SWADJ)
    mov [SWP+2],dx
    lea bx,[di+0xc]
    call SWADJ
    lea bx,[di+0x14]
    mov cx,16
.lp: call SWADJ
    add bx,4
    loop .lp
    mov ax,[SWNEW]
    mov dx,[SWNEW+2]
    mov cx,[di+0xa]
    and cx,0xffe0
    or dx,cx
    mov [di+8],ax
    mov [di+0xa],dx
    mov word [di+0xb9],0x5320   ; ' SWL'
    mov word [di+0xbb],0x4c57
    mov byte [di+0xbd],0x20
    xor ax,ax
    mov [SWP],ax
    mov [SWP+2],ax
.l: call SXBLK
    jz .e
.go: mov ax,[SWP]
    mov dx,[SWP+2]
    mov di,LVBUF
    call SXRD
    mov ax,[SWT]            ; the first s = T - P words have no sound (s >= B: none here)
    mov dx,[SWT+2]
    sub ax,[SWP]
    sbb dx,[SWP+2]
    jnc .s1
    xor ax,ax
    jmp short .s2
.s1: or dx,dx
    jnz .sB
    cmp ax,[SWB]
    jb .s2
.sB: mov ax,[SWB]
.s2: mov [SWCU],ax          ; (the first word with sound)
    mov cx,[SWB]
    sub cx,ax
    shl ax,1
    add ax,SWC
    mov di,ax
    mov ax,[SWP]            ; from G0 + P + s - T
    mov dx,[SWP+2]
    add ax,[SWCU]
    adc dx,0
    sub ax,[SWT]
    sbb dx,[SWT+2]
    add ax,[SWG0]
    adc dx,[SWG0+2]
    call SXRDA
    xor si,si
.j: mov ax,[si+LVBUF]
    imul word [SWM]
    mov cx,5
.d5: sar dx,1
    rcr ax,1
    loop .d5
    mov cx,ax               ; held at +-32767 (16 bits)
    sar cx,15
    cmp cx,dx
    jz .k
    mov ax,0x7fff
    or dx,dx
    jns .k
    inc ax
.k: mov bx,si
    shr bx,1
    cmp bx,[SWCU]
    jb .nd
    add ax,[si+SWC]
    jno .nd
    mov ax,0x7fff
    js .nd
    inc ax
.nd: mov [si+LVBUF],ax
    inc si
    inc si
    mov ax,si
    shr ax,1
    cmp ax,[SWB]
    jb .j
    mov ax,[SWP]
    mov dx,[SWP+2]
    call SXWR
    jmp .l
.e: mov ax,[SWDST]          ; SWELL IN Vnn
    sub ax,0x2288
    mov bl,0xc0
    div bl
    inc al
    mov di,S_SWD+10
    call DEC2
    mov bx,S_SWD
    jmp NMSG


SWADJ:              ; the address dword at [bx]: if in G0 .. G0 + N - 1, moved by [SWP] (flags kept)
    push cx
    mov ax,[bx]
    mov dx,[bx+2]
    mov cx,dx
    and dx,0x1f
    sub ax,[SWG0]
    sbb dx,[SWG0+2]
    jc .r
    cmp dx,[SWN+2]
    jb .in
    ja .r
    cmp ax,[SWN]
    jae .r
.in: add ax,[SWG0]
    adc dx,[SWG0+2]
    add ax,[SWP]
    adc dx,[SWP+2]
    and dx,0x1f
    and cx,0xffe0
    or dx,cx
    mov [bx],ax
    mov [bx+2],dx
.r: pop cx
    ret

SXBLK:              ; SWB = min(128, L - P); ZF=1 when nothing is left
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
SXRD:               ; cx words from the new voice at word NEW + dx:ax into [di]
    add ax,[SWNEW]
    adc dx,[SWNEW+2]
SXRDA:              ; (dx:ax already the address)
    jcxz .r
    call LVRDX
    push ds
    pop es
.r: ret
SXWR:               ; LVBUF (SWB words) to NEW + dx:ax; P += SWB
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

%if ($-$$) > 0x3A0
%error SWELL's second half reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4051
    times 0x400-($-$$) db 0x5a
