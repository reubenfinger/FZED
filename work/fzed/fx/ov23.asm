; ---------- RH38: MIDI RECEIVE's bank, the overlay, disk sector 71 (signature 4047h at D400h and D7BEh), loaded through
; OVCALL by SXEND (fx/matrixz.asm). After the editor has sent a set of voices (chopped slices, or a batch of files) it lays
; them out as a bank, as CHOP does: the voices' keys and the bank's places (high, low and original key, level 7Fh, all
; outputs, the FZ's MIDI channel, the voice). Answered as the other receive messages (MRRPLYB): 21 s q.
;   F0 7D 46 5A 14 k <12-character name> ck F7          a new bank (the first empty one) for k places; q = its number (1-8);
;                                                         s 2: no empty bank
;   F0 7D 46 5A 15 i0 n <n x (voice 1-64, high, low, original)> ck F7    places i0 .. i0+n-1 (n <= 16); q = i0 + n;
;                                                         s 7: no bank started; voices that hold nothing are left out
;   F0 7D 46 5A 16 t n ck F7     RH40: replace: voice n takes voice t's place (below); q = t; s 8: can't
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x4047
MRBGO:
    mov si,THT+4            ; ZF=1 when the byte after the body is its sum & 7Fh (cx = body bytes)
    mov cx,[SXK]
    sub cx,5
    jbe .r
    xor al,al
.s: add al,[si]
    inc si
    loop .s
    and al,0x7f
    cmp al,[si]
    mov bl,5
    jnz .rp
    cmp byte [THT+3],0x16   ; RH40: replace
    jnz .nr
    jmp MRRP
.nr: cmp byte [THT+3],0x14
    jnz MRBP
    cmp word [SXK],18       ; a new bank
    jnz .rp
    mov bx,0xe08
    mov cx,8
.f: cmp word [bx],0
    jz .got
    add bx,0x290
    loop .f
    mov bl,2
.rp: jmp MRRPLY0B
.got: mov [MRBK],bx
    lea di,[bx+0x282]
    mov si,THT+5
    mov cx,12
    push ds
    pop es
    cld
    rep movsb
    mov ax,bx               ; q = the bank's number
    sub ax,0xe08
    mov cx,0x290
    xor dx,dx
    div cx
    inc ax
    mov [MRQ],ax
    xor bl,bl
    jmp MRRPLYB
.r: ret

MRBP:               ; places
    mov bl,7
    mov bx,[MRBK]
    or bx,bx
    jnz .ok
    mov bl,7
    jmp MRRPLY0B
.ok: mov cl,[THT+5]         ; n
    xor ch,ch
    mov al,cl
    shl al,2
    add al,7
    xor ah,ah
    cmp ax,[SXK]
    mov bl,5
    jnz .bad
    mov si,THT+6
    mov dl,[THT+4]          ; dl = place
    or cx,cx
    jnz .l
    jmp .end
.l: push cx
    jmp short .b
.sk: jmp .nx                ; (in reach of the checks below)
.b: mov al,[si]             ; the voice
    dec al
    cmp al,64
    jae .sk
    mov ah,0xc0
    mul ah
    add ax,0x2288
    mov di,ax
    cmp word [di+0x10],0
    jz .sk
    cmp dl,64
    jae .sk
    mov al,[si+1]           ; its keys
    mov [di+0xae],al
    mov al,[si+2]
    mov [di+0xaf],al
    mov al,[si+3]
    mov [di+0xb0],al
    mov bx,[MRBK]
    push bx
    xor dh,dh
    add bx,dx
    mov al,[si+1]
    mov [bx+2],al
    mov al,[si+2]
    mov [bx+0x42],al
    mov al,[si+3]
    mov [bx+0x102],al
    mov byte [bx+0x82],0x7f
    mov byte [bx+0xc2],0
    mov byte [bx+0x1c2],0
    mov byte [bx+0x182],0xff
    mov al,[0xdeb]
    and al,0x0f
    mov [bx+0x142],al
    pop bx
    push bx
    add bx,dx
    add bx,dx
    mov [bx+0x202],di
    pop bx
    mov al,dl
    inc al
    xor ah,ah
    cmp ax,[bx]
    jbe .nx
    mov [bx],ax
.nx: add si,4
    inc dl
    pop cx
    dec cx
    jz .end
    jmp .l
.end: xor dh,dh
    mov [MRQ],dx
    xor bl,bl
    jmp MRRPLYB
.bad: jmp MRRPLY0B

MRVP:               ; al = voice 1-64 -> di = its record; CF=1 if out of range
    dec al
    cmp al,64
    jae .no
    mov ah,0xc0
    mul ah
    add ax,0x2288
    mov di,ax
    clc
    ret
.no: stc
    ret
MRRP:               ; RH40: F0 7D 46 5A 16 t n ck F7: voice n (just received) takes voice t's place. t's wave memory is let
    mov bl,5                ; go (WDEL's way: shared with other voices, only t forgets it), n's record moves into t's slot
    cmp word [SXK],7        ; (banks that play t now play the new sound), n's slot is left empty. q = t; s 8: can't
    jnz .rp
    mov al,[RST]            ; not while armed / waiting / recording
    dec al
    cmp al,3
    mov bl,3
    jb .rp
    mov bl,8
    mov al,[THT+5]          ; n: must hold a sound
    call MRVP
    jc .rp
    cmp word [di+0x10],0
    jz .rp
    mov dx,di
    mov al,[THT+4]          ; t: another voice
    call MRVP
    jc .rp
    cmp di,dx
    jnz .go
.rp: jmp MRRPLY0B
.go: call L61DB
    push word [si+8]        ; (the edit voice's start: PERF's copies refreshed below if it moves)
    push di
    push dx
    cmp word [di+0x10],0
    jz .mv
    mov si,di
    call SHARED
    jz .sh
    push word [0xe06]
    push di
    APIC 119,4
    jmp short .mv
.sh: call .clr
.mv: pop si                 ; si = n (moved by the FZ if t's memory went below it), di = t
    pop di
    push di
    push si
    push ds
    pop es
    cld
    mov cx,0x60
    rep movsw
    pop di                  ; n's slot empty
    call .clr
    pop bx                  ; bx = t
    cmp [0xe04],di          ; n was the edit voice: t is now
    jnz .ed
    mov [0xe04],bx
.ed: call L61DB
    pop ax
    cmp ax,[si+8]
    jz .q
    call ADDREF
.q: mov ax,bx               ; q = t
    sub ax,0x2288
    mov cl,0xc0
    div cl
    inc al
    xor ah,ah
    mov [MRQ],ax
    mov bl,4
    jmp MRRPLYB
.clr: push di               ; addresses and mode word (+0 .. +11h) cleared: an empty slot
    push ds
    pop es
    cld
    xor ax,ax
    mov cx,9
    rep stosw
    pop di
    ret

MDST:               ; RH41 (from MDCC, fx/mdump.asm, for room): MIDI SEND starts: the voice (SEND WHICH or the edit
    mov al,[RST]            ; voice), its area, the message. Not while armed / waiting / recording
    dec al
    cmp al,3
    mov bx,S_MDR
    jb .m
    call L61DB
    mov al,[MDWH]           ; RH40: SEND WHICH: that voice instead of the edit voice (once)
    mov byte [MDWH],0
    dec al
    cmp al,64
    jae .ev
    mov ah,0xc0
    mul ah
    add ax,0x2288
    mov si,ax
.ev: mov bx,S_MDE
    cmp word [si+0x10],0
    jz .m
    mov [MDV],si
    mov ax,[si]             ; the area: +0 .. +4 (21 bits)
    mov dx,[si+2]
    and dx,0x1f
    mov [MDA],ax
    mov [MDA+2],dx
    mov cx,[si+4]
    mov di,[si+6]
    and di,0x1f
    sub cx,ax
    sbb di,dx
    jc .m                   ; (upside down: nothing to send)
    mov ax,cx
    or ax,di
    jz .m
    mov [MDN],cx
    mov [MDN+2],di
    mov [MDT],cx
    mov [MDT+2],di
    xor ax,ax
    mov [MDK],ax
    mov [MDQ],ax
    mov [MDC],al
    mov byte [MDS],1
    mov bx,S_MDS
.m: jmp NMSG
S_MDS: db 'MIDI SEND...',0
S_MDR: db 'MIDI SEND: REC ON',0
S_MDE: db 'MIDI SEND: EMPTY',0


; RH46i: the answer, as the receive overlay's MRRPLY (fx/ov22.asm; was in fx/matrixz.asm, always loaded)
MRRPLY0B: mov word [MRQ],0
MRRPLYB:            ; bl = status: F0 7D 46 5A 21 s q0 q1 F7 into the FZ's own MIDI OUT queue (when there is room)
    mov al,[0xada]
    sub al,[0xadc]
    dec al
    cmp al,9
    jb .x
    mov ax,[MRQ]
    mov [S_MRRB+6],al
    and byte [S_MRRB+6],0x7f
    shl ax,1
    mov [S_MRRB+7],ah
    and byte [S_MRRB+7],0x7f
    mov [S_MRRB+5],bl
    mov si,S_MRRB
    mov cx,9
.b: lodsb
    cli
    mov bl,[0xadc]
    xor bh,bh
    mov [bx+0x9da],al
    inc byte [0xadc]
    sti
    loop .b
    in al,0xd6              ; the 8251's send interrupt on
    and al,1
    out 0xd6,al
.x: ret

S_MRRB: db 0xf0,0x7d,0x46,0x5a,0x21,0,0,0,0xf7

%if ($-$$) > 0x3A0
%error the bank overlay reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4047
    times 0x400-($-$$) db 0x5a
