; ---------- RH43: RATE CONVERT, the overlay, disk sector 73 (signature 4049h at D400h and D7BEh), loaded through OVCALL
; by FZED 49 (fx/tools40.asm). The edit voice is copied, at another sampling rate, into a new voice (the first empty
; one): to a lower rate each 2, 4 or 8 words become their average (half, a quarter, an eighth of the memory; the
; average is the anti-alias filter), to a higher rate the words between are drawn in straight lines. Start, end and
; the 8 loops land on the same place in the sound; the rest of the voice (envelopes, filter, keys) is copied; the name
; is the source's first 7 characters and the new rate: 'BREAKBE 18K '. The source is left as it was.
;   FZED 49: 0-63 arms; then 64-79 36K, 80-95 18K, 96-111 9K, 112-127 4.5K converts once.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x4049
RCONV:              ; al = target rate code (0 36K .. 3 4.5K)
    mov [RVT],al
    mov bx,S_RCR
    mov ah,[RST]            ; not while armed / waiting / recording
    dec ah
    cmp ah,3
    jb .m
    call L61DB
    mov bx,S_RCE
    cmp word [si+0x10],0
    jz .m
    mov ah,[si+0xb1]
    and ah,3
    sub al,ah               ; al = target - source
    mov bx,S_RCS
    jz .m
    mov byte [RVU],0
    jns .dn
    neg al
    mov byte [RVU],1
.dn: mov [RVK],al
    mov ax,[si+4]           ; the source area's words
    mov dx,[si+6]
    and dx,0x1f
    mov cx,[si+2]
    and cx,0x1f
    sub ax,[si]
    sbb dx,cx
    mov [RVN],ax
    mov [RVN+2],dx
    cmp byte [RVU],0        ; the new area: n << k (up) or (n + 2^k - 1) >> k (down)
    jnz .sz
    mov cl,[RVK]
    mov bx,1
    shl bx,cl
    dec bx
    add ax,bx
    adc dx,0
.sz: call RCSH
    mov bx,S_RCM
    cmp dx,0x1f             ; (the FZ's addresses are 21 bits)
    ja .m
    or dx,dx
    jnz .ok
    cmp ax,64
    jb .m
.ok: mov [RVO],ax
    mov [RVO+2],dx
    mov di,0x2288           ; the first empty voice
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    mov bx,S_RCV
.m: jmp NMSG
.got: mov [RVV],di
    push di
    push dx
    push ax
    push word 0
    push di
    APIC 117,8              ; the FZ gives it memory
    pop di
    or bx,bx                ; (bx from the call: 0 = done)
    jz .al
    mov bx,S_RCM
    jmp NMSG
.al: call L61DB             ; (the source may have moved)
    push si
    push di
    mov ax,[si+0x10]        ; settings: mode and loop numbers, then +54h .. the end (keys, name, rate ...)
    mov [di+0x10],ax
    mov ax,[si+0x12]
    mov [di+0x12],ax
    add si,0x54
    add di,0x54
    mov cx,0xc0-0x54
    call MOVB
    pop di
    pop si
    mov al,[RVT]
    mov [di+0xb1],al
    call RCNAME
    mov bx,8                ; start, end and the 8 loops: the same place in the sound
.ad: call RCMAP
    add bx,4
    cmp bx,0x0c
    jbe .ad
    mov bx,0x14
.ad2: call RCMAP
    add bx,4
    cmp bx,0x54
    jb .ad2
    mov ax,[si]             ; the words
    mov dx,[si+2]
    and dx,0x1f
    mov [RVS],ax
    mov [RVS+2],dx
    mov ax,[di]
    mov dx,[di+2]
    and dx,0x1f
    mov [RVD],ax
    mov [RVD+2],dx
    call RCRUN
    push ds
    pop es
    mov al,[RVT]            ; 'RATE 18K: V07'
    xor ah,ah
    shl ax,2
    mov si,ax
    mov ax,[cs:si+RATT]
    mov [S_RCD+5],ax
    mov ax,[cs:si+RATT+2]
    mov [S_RCD+7],ax
    mov ax,[RVV]
    sub ax,0x2288
    mov cl,0xc0
    div cl
    inc al
    mov di,S_RCD+12
    call DEC2
    mov bx,S_RCD
    jmp NMSG

RCMAP:              ; voice di's address at +bx = its area start + (source's at +bx - source area start) shifted by k
    mov ax,[si+bx]          ; (flags above the 21 bits kept from the copy's own)
    mov dx,[si+bx+2]
    and dx,0x1f
    mov cx,[si+2]
    and cx,0x1f
    sub ax,[si]
    sbb dx,cx
    jnc .p
    xor ax,ax
    xor dx,dx
.p: call RCSH
    cmp dx,[RVO+2]          ; inside the new area (its last word at most)
    jb .in
    ja .cl
    cmp ax,[RVO]
    jb .in
.cl: mov ax,[RVO]
    mov dx,[RVO+2]
    sub ax,1
    sbb dx,0
.in: add ax,[di]
    mov cx,[di+2]
    and cx,0x1f
    adc dx,cx
    mov cx,[si+bx+2]        ; the source's flags above bit 20
    and cx,0xffe0
    or dx,cx
    mov [di+bx],ax
    mov [di+bx+2],dx
    ret

RCSH:               ; dx:ax shifted k places: up (left) or down (right)
    mov cl,[RVK]
.l: cmp byte [RVU],0
    jz .d
    shl ax,1
    rcl dx,1
    jmp short .n
.d: shr dx,1
    rcr ax,1
.n: dec cl
    jnz .l
    ret
RCNAME:             ; voice di: the source's first 7 characters, a space and the rate ('36K ', '18K ', '9K  ', '4.5K')
    mov byte [di+0xb9],' '
    mov bl,[RVT]
    xor bh,bh
    shl bx,2
    mov ax,[cs:bx+RATT]
    mov [di+0xba],ax
    mov ax,[cs:bx+RATT+2]
    mov [di+0xbc],ax
    ret

RCRUN:              ; the words, RVS -> RVD, through RCB (the source, here) and LVBUF (the result)
.l: mov ax,[RVN]            ; source words left?
    or ax,[RVN+2]
    jnz .go
    ret
.go: mov cl,[RVK]           ; this chunk: 128 results; down: 128 << k source words would be too many for RCB (130),
    mov bx,128              ; so down reads 128 and makes 128 >> k; up reads 128 >> k (+1 to draw towards) and makes 128
    cmp byte [RVU],0
    jz .dc
    shr bx,cl
.dc: cmp word [RVN+2],0     ; at most what is left
    jnz .n
    cmp bx,[RVN]
    jbe .n
    mov bx,[RVN]
.n: mov [RCCNT],bx
    mov cx,bx
    cmp byte [RVU],0
    jz .rd
    inc cx                  ; up: one more word to draw towards (the last word again past the end)
    call RCLAST
    jnz .rd
    dec cx
.rd: mov ax,[RVS]
    mov dx,[RVS+2]
    mov di,RCB
    call LVRDX
    push ds
    pop es
    mov bx,[RCCNT]
    cmp byte [RVU],0
    jnz .up
    call RCDOWN             ; -> LVBUF, cx results
    jmp short .wr
.up: call RCLAST            ; (past the end: the last word repeated)
    jnz .u1
    mov si,bx
    shl si,1
    mov ax,[si+RCB-2]
    mov [si+RCB],ax
.u1: call RCUP
.wr: push cx
    mov ax,[RVD]
    mov dx,[RVD+2]
    call LVWR
    push ds
    pop es
    pop cx
    add [RVD],cx
    adc word [RVD+2],0
    mov bx,[RCCNT]
    add [RVS],bx
    adc word [RVS+2],0
    sub [RVN],bx
    sbb word [RVN+2],0
    jmp .l
RCLAST:             ; ZF=1 if this chunk (bx words) takes the source's last words
    cmp word [RVN+2],0
    jnz .r
    cmp [RVN],bx
    ja .n
    cmp ax,ax
    ret
.n: or bx,bx                ; (bx > 0 here: ZF=0)
.r: ret
RCDOWN:             ; bx source words at RCB -> cx averages of 2^k words in LVBUF (at the end the last word repeated)
    mov si,RCB
    mov di,LVBUF
    mov word [RCOC],0
    mov cl,[RVK]
.o: or bx,bx
    jz .r
    mov dx,1
    shl dx,cl               ; dx = words in this average
    xor bp,bp
.s: mov ax,[si]
    sar ax,cl               ; (each word / 2^k: at most 1 off the exact average)
    add bp,ax
    cmp bx,1
    jbe .last
    add si,2
    dec bx
    jmp short .nx
.last: mov byte [RCLF],1    ; the final word: used again until the average is full
.nx: dec dx
    jnz .s
    mov [di],bp
    add di,2
    inc word [RCOC]
    cmp byte [RCLF],0
    jz .o
    mov byte [RCLF],0
    xor bx,bx
    jmp .o
.r: mov cx,[RCOC]
    ret
RCUP:               ; bx source words at RCB (and the one after them) -> cx = bx x 2^k words in LVBUF, in straight lines
    mov si,RCB
    mov di,LVBUF
    push bx
.o: mov ax,[si+2]           ; step = (next - this) / 2^k, from 32 bits
    cwd
    mov cx,ax
    mov bp,dx
    mov ax,[si]
    cwd
    sub cx,ax
    sbb bp,dx
    push bx
    mov bl,[RVK]
    mov dh,1
.st: sar bp,1
    rcr cx,1
    shl dh,1                ; dh = 2^k words from this one
    dec bl
    jnz .st
    pop bx
    mov ax,[si]
.w: mov [di],ax
    add di,2
    add ax,cx
    dec dh
    jnz .w
    add si,2
    dec bx
    jnz .o
    pop cx
    mov bl,[RVK]
.q: shl cx,1
    dec bl
    jnz .q
    ret

RVT: db 0                   ; target rate code
RVK: db 0                   ; the shift: 1 = x2, 2 = x4, 3 = x8
RVU: db 0                   ; 1 = up (a higher rate), 0 = down
RVV: dw 0                   ; the new voice
RVN: dd 0                   ; source words left
RVO: dd 0                   ; words of the new area
RVS: dd 0                   ; next source word
RVD: dd 0                   ; next destination word
RCCNT: dw 0
RCOC: dw 0
RCLF: db 0
S_RCR: db 'RATE: REC ON',0
S_RCE: db 'RATE: EMPTY',0
S_RCS: db 'RATE: SAME',0
S_RCM: db 'RATE: NO MEM',0
S_RCV: db 'RATE: NO VOICE',0
S_RCD: db 'RATE 36K : V00',0
RCB equ THT                 ; the source words of a chunk (128 down, 128 >> k + 1 up): THT (BE00h, 256 bytes) is free here

%if ($-$$) > 0x3A0
%error the RATE CONVERT overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4049
    times 0x400-($-$$) db 0x5a
