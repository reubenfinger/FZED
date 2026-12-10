; ---------- RH45: EXT module 8: PING-PONG, disk sector 78, tool. The sound, then the sound backwards, in a new voice (the
; first empty one), so a loop over it goes back and forth (the FZ has no alternating loop of its own). FZED 19 = 64-71
; picks it; Render (CC118) runs it. The edit voice is left as it was.
; The new voice: twice the words; its start and end on the whole; loop 1 over the whole (with FZED's LOOP MODE LOOP it
; plays forwards and backwards for as long as the key is held); the source's other loops moved with the forward copy;
; the rest of the voice data the source's; the name the source's first 7 characters and PP.
    dw 0x404E
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT PING-PONG',0
    times 0x20-($-$$) db 0
    clc                     ; +20h init: nothing to check
    ret
    nop
    jmp near PPRUN          ; +23h
PPSRC: dw 0
PPDST: dw 0
PPG0: dd 0                  ; the sound's first word, its words (N)
PPN: dd 0
PPNEW: dd 0                 ; the new voice's first word
PPC: dd 0                   ; words done (of N), each half
S_PPE: db 'PINGPONG:NOVOICE',0
S_PPF: db 'PINGPONG:NO SLOT',0
S_PPM: db 'PINGPONG:NO MEM',0
S_PPD: db 'PINGPONG IN V00',0
PPRUN:              ; si = the edit voice
    cld
    mov bx,S_PPE
    cmp word [si+0x10],0
    jnz .h
.m: jmp NMSG
.h: mov [PPSRC],si
    mov ax,[GSAVE]
    mov dx,[GSAVE+2]
    and dx,0x1f
    mov [PPG0],ax
    mov [PPG0+2],dx
    mov cx,[AEL]
    mov bx,[AEH]
    and bx,0x1f
    sub cx,ax
    sbb bx,dx
    jc .m0
    add cx,1
    adc bx,0
    mov [PPN],cx
    mov [PPN+2],bx
    mov di,0x2288           ; the first empty voice slot
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    mov bx,S_PPF
.m0: jmp NMSG
.got: mov [PPDST],di
    mov ax,[PPN]            ; 2 N + 8 guard words
    mov dx,[PPN+2]
    shl ax,1
    rcl dx,1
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
    mov bx,S_PPM
    jmp NMSG
.al: mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [PPNEW],ax
    mov [PPNEW+2],dx
    xor ax,ax               ; the forward copy, then the backward one
    mov [PPC],ax
    mov [PPC+2],ax
.f: call PPBLK
    jz .b0
    mov ax,[PPG0]           ; source G0 + C -> NEW + C
    mov dx,[PPG0+2]
    add ax,[PPC]
    adc dx,[PPC+2]
    push cx
    call LVRD
    pop cx
    mov ax,[PPC]
    mov dx,[PPC+2]
    call PPWR
    jmp .f
.b0: xor ax,ax
    mov [PPC],ax
    mov [PPC+2],ax
.b: call PPBLK              ; source G0 + N - C - n .. (n words), reversed -> NEW + N + C
    jz .rec
    mov ax,[PPG0]
    mov dx,[PPG0+2]
    add ax,[PPN]
    adc dx,[PPN+2]
    sub ax,[PPC]
    sbb dx,[PPC+2]
    sub ax,cx
    sbb dx,0
    push cx
    call LVRD
    push ds
    pop es
    pop cx
    mov si,LVBUF            ; reversed in place
    mov di,cx
    dec di
    shl di,1
    add di,LVBUF
.rv: cmp si,di
    jae .rw
    mov ax,[si]
    xchg ax,[di]
    mov [si],ax
    inc si
    inc si
    dec di
    dec di
    jmp .rv
.rw: mov ax,[PPN]
    mov dx,[PPN+2]
    add ax,[PPC]
    adc dx,[PPC+2]
    call PPWR
    jmp .b
.rec: mov si,[PPSRC]        ; the voice data after the allocation's own 8 bytes; addresses in the sound moved by NEW - G0
    mov di,[PPDST]
    add si,8
    add di,8
    mov cx,0xb8
    push ds
    pop es
    rep movsb
    mov di,[PPDST]
    lea bx,[di+0x14]
    mov cx,16
.lp: call PPADJ
    add bx,4
    loop .lp
    mov ax,[PPNEW]          ; start and loop 1's start: the first word; end and loop 1's end: the last
    mov dx,[PPNEW+2]
    lea bx,[di+8]
    call PPSET
    lea bx,[di+0x14]
    call PPSET
    add ax,[PPN]
    adc dx,[PPN+2]
    add ax,[PPN]
    adc dx,[PPN+2]
    sub ax,1
    sbb dx,0
    lea bx,[di+0xc]
    call PPSET
    lea bx,[di+0x34]
    call PPSET
    mov word [di+0xb9],0x5020   ; ' PP  '
    mov word [di+0xbb],0x2050
    mov byte [di+0xbd],0x20
    mov ax,di               ; PINGPONG IN Vnn
    sub ax,0x2288
    mov bl,0xc0
    div bl
    inc al
    mov di,S_PPD+13
    call DEC2
    mov bx,S_PPD
    jmp NMSG

PPBLK:              ; cx = min(128, N - C); ZF=1 when none left
    mov ax,[PPN]
    mov dx,[PPN+2]
    sub ax,[PPC]
    sbb dx,[PPC+2]
    mov cx,128
    or dx,dx
    jnz .b
    cmp ax,cx
    jae .b
    mov cx,ax
.b: or cx,cx
    ret
PPWR:               ; LVBUF (cx words) to NEW + dx:ax; C += cx
    add ax,[PPNEW]
    adc dx,[PPNEW+2]
    push cx
    call LVWR
    push ds
    pop es
    pop cx
    add [PPC],cx
    adc word [PPC+2],0
    ret
PPSET:              ; [bx] = dx:ax, its flags above bit 20 kept (keeps dx:ax)
    push dx
    mov cx,[bx+2]
    and cx,0xffe0
    or dx,cx
    mov [bx],ax
    mov [bx+2],dx
    pop dx
    ret
PPADJ:              ; the address at [bx]: if in the sound, moved by NEW - G0 (flags kept)
    push cx
    mov ax,[bx]
    mov dx,[bx+2]
    and dx,0x1f
    sub ax,[PPG0]
    sbb dx,[PPG0+2]
    jc .r
    cmp dx,[PPN+2]
    jb .in
    ja .r
    cmp ax,[PPN]
    jae .r
.in: add ax,[PPNEW]
    adc dx,[PPNEW+2]
    call PPSET
.r: pop cx
    ret

%if ($-$$) > 0x3A0
%error EXT module 8 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404E
    times 0x400-($-$$) db 0x5a
