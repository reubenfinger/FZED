; ---------- RH45: STRETCH's second half, disk sector 80 (signature 4050h): the grains, the new voice's data, the message.
; EXT module 15 (fx/ext14.asm, sector 68) hands over with OVCALL; the settings are in THT (fx/stvar.inc). Not an EXT
; module (no build stamp: FZED 19 module 10 shows BAD MODULE).
    dw 0x4050
    db 0, 0
    dw 0, 0, 0, 0
    db 'STRETCH 2',0
    times 0x20-($-$$) db 0
%include "fx/stvar.inc"
S_TSD: db 'STRETCH IN V00',0
TSRUN2:
    cld
    xor ax,ax
    mov di,TSO              ; TSO .. TSFL: 0
    mov cx,(TSFL+4-TSO)/2
    push ds
    pop es
    rep stosw
    mov [TSX],ax
    mov [TSX+2],ax
.hop: mov ax,[TSM]          ; this hop: min(Ho, M - O) words (none left: done)
    mov dx,[TSM+2]
    sub ax,[TSO]
    sbb dx,[TSO+2]
    mov cx,[TSHO]
    or dx,dx
    jnz .hn
    cmp ax,cx
    jae .hn
    mov cx,ax
.hn: mov [TSHN],cx
    or cx,cx
    jnz .h1
    jmp TSVOICE
.h1:
    mov byte [TSHC],1       ; the first hop: the sound's start, no fade
    mov ax,[TSO]
    or ax,[TSO+2]
    jz .ch
    mov byte [TSHC],0
    mov ax,[TSHI]           ; q += Hi (whole and remainder)
    add [TSQ],ax
    adc word [TSQ+2],0
    mov ax,[TSHR]
    add ax,[TSQR]
    cmp ax,[TSF]
    jb .qr
    sub ax,[TSF]
    add word [TSQ],1
    adc word [TSQ+2],0
.qr: mov [TSQR],ax
    mov ax,[TSQ]            ; p = max(q, floor)
    mov dx,[TSQ+2]
    cmp dx,[TSFL+2]
    ja .pq
    jb .pf
    cmp ax,[TSFL]
    jae .pq
.pf: mov ax,[TSFL]
    mov dx,[TSFL+2]
.pq: mov [TSX],ax
    mov [TSX+2],dx
    cmp word [TSLK],0
    jz .ch
    call TSSCAN             ; an attack in p .. p + Hi: the hop starts there
.ch: xor ax,ax
    mov [TSJ],ax
.ck: mov cx,[TSHN]          ; this chunk: min(128, hop - j)
    sub cx,[TSJ]
    jz .nx
    cmp cx,128
    jbe .c1
    mov cx,128
.c1: mov [TSCN],cx
    mov ax,[TSX]            ; the grain fading in: x[p + j ..]
    mov dx,[TSX+2]
    add ax,[TSJ]
    adc dx,0
    mov di,TSA
    call TSRD
    cmp byte [TSHC],0
    jnz .w
    mov ax,[TSP]            ; the grain fading out: x[p(k-1) + Ho + j ..]
    mov dx,[TSP+2]
    add ax,[TSHO]
    adc dx,0
    add ax,[TSJ]
    adc dx,0
    mov cx,[TSCN]
    mov di,TSB
    call TSRD
.w: xor si,si
.wl: mov ax,[si+TSA]        ; y = (a r + b (32768 - r)) >> 15, r = j wstep (a alone at an attack or the start)
    cmp byte [TSHC],0
    jnz .st
    mov bx,si
    shr bx,1
    add bx,[TSJ]
    mov ax,[TSWS]
    mul bx
    mov bx,ax               ; r
    or bx,bx
    mov ax,[si+TSB]
    jz .st
    mov ax,[si+TSA]
    imul bx
    push dx
    push ax
    mov ax,0x8000
    sub ax,bx
    imul word [si+TSB]
    pop bx
    add ax,bx
    pop bx
    adc dx,bx
    shl ax,1
    rcl dx,1
    mov ax,dx
.st: mov [si+LVBUF],ax
    inc si
    inc si
    mov ax,si
    shr ax,1
    cmp ax,[TSCN]
    jb .wl
    mov ax,[TSO]            ; LVBUF to NEW + O + j
    mov dx,[TSO+2]
    add ax,[TSJ]
    adc dx,0
    add ax,[TSNEW]
    adc dx,[TSNEW+2]
    mov cx,[TSCN]
    call LVWR
    push ds
    pop es
    mov ax,[TSCN]
    add [TSJ],ax
    jmp .ck
.nx: mov ax,[TSX]           ; p(k-1) = p; O += the hop
    mov [TSP],ax
    mov ax,[TSX+2]
    mov [TSP+2],ax
    mov ax,[TSHN]
    add [TSO],ax
    adc word [TSO+2],0
    jmp .hop
.done: jmp TSVOICE

TSRD:               ; cx words of the sound from its place dx:ax into [di]; past its end 0
    push cx
    push di
    mov bx,[TSN]            ; r = min(cx, N - place) (0 past the end)
    mov si,[TSN+2]
    sub bx,ax
    sbb si,dx
    jc .z
    or si,si
    jnz .a
    cmp bx,cx
    jb .p
.a: mov bx,cx
    jmp short .p
.z: xor bx,bx
.p: push bx
    mov cx,bx
    add ax,[TSG0]
    adc dx,[TSG0+2]
    jcxz .n
    call LVRDX
.n: push ds
    pop es
    pop bx
    pop di
    pop cx
    sub cx,bx               ; the rest: 0
    jcxz .r
    shl bx,1
    add di,bx
    xor ax,ax
    rep stosw
.r: ret

TSMEAN:             ; ax = mean |x| of the 32 words at place dx:ax (0 past the end)
    mov cx,32
    mov di,TSA
    call TSRD
    xor ax,ax
    xor dx,dx
    mov si,TSA
    mov cx,32
.l: mov bx,[si]
    or bx,bx
    jns .p
    neg bx
.p: add ax,bx
    adc dx,0
    inc si
    inc si
    loop .l
    mov cx,5
.s: shr dx,1
    rcr ax,1
    loop .s
    ret

TSSCAN:             ; LOCK: 32-word blocks from p (the block before p for comparison, 0 if none); the first more than twice
    mov ax,[TSX]            ; as loud as the one before it and louder than TSLK starts the hop: TSX = it, TSHC = 1,
    mov dx,[TSX+2]          ; TSFL = it + Ho
    xor bx,bx
    sub ax,32
    sbb dx,0
    jc .p0
    call TSMEAN
    mov bx,ax
.p0: mov [TSPA],bx
    xor cx,cx
.l: cmp cx,[TSHI]
    jae .r
    push cx
    mov ax,[TSX]
    mov dx,[TSX+2]
    add ax,cx
    adc dx,0
    call TSMEAN
    pop cx
    mov bx,[TSPA]
    mov [TSPA],ax
    cmp ax,[TSLK]
    jbe .nx
    shl bx,1
    jc .nx
    cmp ax,bx
    jbe .nx
    add [TSX],cx
    adc word [TSX+2],0
    mov byte [TSHC],1
    mov ax,[TSX]
    mov dx,[TSX+2]
    add ax,[TSHO]
    adc dx,0
    mov [TSFL],ax
    mov [TSFL+2],dx
    ret
.nx: add cx,32
    jmp .l
.r: ret

TSVOICE:            ; the new voice's data: the source's, its loops scaled by F; start and end on the new sound
    mov si,[TSSRC]
    mov di,[TSDST]
    add si,8
    add di,8
    mov cx,0xb8
    push ds
    pop es
    rep movsb
    mov di,[TSDST]
    lea bx,[di+0x14]
    mov cx,16
.lp: call TSADJ
    add bx,4
    loop .lp
    mov ax,[TSNEW]
    mov dx,[TSNEW+2]
    lea bx,[di+8]
    call TSSET
    add ax,[TSM]
    adc dx,[TSM+2]
    sub ax,1
    sbb dx,0
    lea bx,[di+0xc]
    call TSSET
    mov word [di+0xb9],0x5320   ; ' STR '
    mov word [di+0xbb],0x5254
    mov byte [di+0xbd],0x20
    mov ax,di               ; STRETCH IN Vnn
    sub ax,0x2288
    mov bl,0xc0
    div bl
    inc al
    mov di,S_TSD+12
    call DEC2
    mov bx,S_TSD
    jmp NMSG
TSSET:              ; [bx] = dx:ax, its flags above bit 20 kept (keeps dx:ax)
    push dx
    mov cx,[bx+2]
    and cx,0xffe0
    or dx,cx
    mov [bx],ax
    mov [bx+2],dx
    pop dx
    ret
TSADJ:              ; the address at [bx]: if in the sound, NEW + its place x F / 256 (at most M - 1)
    push cx
    mov ax,[bx]
    mov dx,[bx+2]
    and dx,0x1f
    sub ax,[TSG0]
    sbb dx,[TSG0+2]
    jc .r
    cmp dx,[TSN+2]
    jb .in
    ja .r
    cmp ax,[TSN]
    jae .r
.in: push bx
    mov bx,dx
    mul word [TSF]
    mov cx,ax
    xchg bx,dx
    mov ax,dx
    mul word [TSF]
    add bx,ax
    mov al,ch
    mov ah,bl
    mov dl,bh
    xor dh,dh
    pop bx
    cmp dx,[TSM+2]
    jb .ok
    ja .cl
    cmp ax,[TSM]
    jb .ok
.cl: mov ax,[TSM]
    mov dx,[TSM+2]
    sub ax,1
    sbb dx,0
.ok: add ax,[TSNEW]
    adc dx,[TSNEW+2]
    call TSSET
.r: pop cx
    ret

%if ($-$$) > 0x3A0
%error STRETCH's second half reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4050
    times 0x400-($-$$) db 0x5a
