; ---------- RH34: FAST MIDI RECEIVE, the overlay, disk sector 70 (signature 4046h at D400h and D7BEh), loaded into
; D400h-D7BFh through OVCALL by SXEND (fx/matrixz.asm) when a whole FZED System Exclusive message from the editor has
; arrived (THT = its bytes after F0, SXK of them, F7 not counted). The editor sends a voice (an FZED voice file: its
; record and memory area; or a sound file: words only, the edit voice's settings as the template) into a new voice, the
; first empty one, allocated as BACKUP and undo do. Every message is answered (MIDI OUT, through the FZ's own queue, as
; MIDI SEND): F0 7D 46 5A 21 s q0 q1 F7, s 0 go on (q: the data message wanted next), 1 send again from q, 2 no memory /
; no empty voice, 3 busy (recording), 4 done (q: the voice number), 5 bad header, 6 no template (the edit voice empty).
;   F0 7D 46 5A 11 ver flags n0 n1 n2 <a voice record, C0h bytes + 4, packed> ck F7   header (flags bit 0: record given;
;     bit 1 (RH36): a sound file with the editor's playing settings, see MRH)
;   F0 7D 46 5A 12 q0 q1 <35 words, packed> ck F7                                       data, q = 0, 1, 2 ...
;   F0 7D 46 5A 13 q0 q1 ck F7                                                           end (q data messages)
; Packed as MIDI SEND's (7 bytes as 8, the first holding their top bits); ck = the sum of the bytes after the type,
; before it, & 7Fh. The state (MRV ...) is in the code sectors: this sector may be loaded again between messages.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x4046
MRXGO:
    mov al,[THT+3]
    cmp al,0x11
    jz MRH
    cmp al,0x12
    jnz .e
    jmp MRD
.e: cmp al,0x13
    jnz .r
    jmp MRE
.r: ret

MRCK:               ; cx = the body's bytes (THT+4 ..): ZF=1 when the next byte is their sum & 7Fh
    mov si,THT+4
    xor al,al
.l: add al,[si]
    inc si
    loop .l
    and al,0x7f
    cmp al,[si]
    ret

MRUNP:              ; cx groups at si (8 bytes each) -> 7 bytes each at di
.g: mov dl,[si]
    inc si
    mov dh,7
.b: mov al,[si]
    inc si
    shr dl,1
    jnc .n
    or al,0x80
.n: mov [di],al
    inc di
    dec dh
    jnz .b
    loop .g
    ret

MRH:                ; header
    mov bl,5
    cmp word [SXK],234
    jnz .rp
    mov cx,229
    call MRCK
    jnz .rp
    mov al,[RST]            ; not while armed / waiting / recording
    dec al
    cmp al,3
    mov bl,3
    jb .rp
    call MRDROP             ; an unfinished one goes first
    mov bl,[THT+8]          ; n = n0 | n1 << 7 | n2 << 14 (21 bits) -> dx:ax
    mov al,[THT+6]
    mov ah,[THT+7]
    shl al,1
    shr ax,1
    mov ch,bl
    and ch,3
    shl ch,6
    or ah,ch
    mov dl,bl
    shr dl,2
    xor dh,dh
    mov [MRT],ax
    mov [MRT+2],dx
    mov [MRN],ax
    mov [MRN+2],dx
    or ax,dx
    mov bl,5
    jz .rp
    call LVOFF              ; (live FX off: LVBUF free)
    mov si,THT+9            ; the record, unpacked into LVBUF
    mov di,LVBUF
    mov cx,28
    call MRUNP
    call L61DB
    test byte [THT+5],1
    jnz .rg
    cmp word [si+0x10],0    ; no record given: the edit voice is the template; RH35: if it is empty, the first
    jnz .fv                 ; voice that holds a sound
    mov si,0x2288
    mov cx,64
.t: cmp word [si+0x10],0
    jnz .fv
    add si,0xc0
    loop .t
    mov bl,6                ; (no voice holds a sound)
    jmp short .rp
.rg: mov si,LVBUF
.fv: mov di,0x2288          ; the first empty voice
    mov cx,64
.f: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .f
.nm: mov bl,2
.rp: jmp MRRPLY0
.got: mov ax,[MRT]
    mov dx,[MRT+2]
    add ax,8                ; + 8 guard words, as BACKUP
    adc dx,0
    push si
    push di
    push dx
    push ax
    push word 0
    push di
    APIC 117,8
    pop di
    pop si
    or bx,bx
    jnz .nm
    mov [MRV],di
    mov ax,[di]             ; the new area's start
    mov dx,[di+2]
    and dx,0x1f
    mov [MRA],ax
    mov [MRA+2],dx
    sub ax,[si]             ; the record's area moved by this much (21 bits)
    sbb dx,[si+2]
    and dx,0x1f
    mov [MRDA],ax
    mov [MRDA+2],dx
    push si
    push di                 ; the record (or template) after its area: +8 .. +BFh
    add si,8
    add di,8
    mov cx,0xb8
    push ds
    pop es
    cld
    rep movsb
    pop di
    pop si
    test byte [THT+5],1
    jz .tp
    lea bx,[di+8]           ; given: start, end and the 8 loops' starts and ends moved with the area
    call MRMV
    add bx,4
    call MRMV
    add bx,8                ; (+10h is not an address)
    mov cx,16
.mv: call MRMV
    add bx,4
    loop .mv
    jmp .ok
.tp: test byte [THT+5],2    ; RH36: a sound file with the editor's playing settings: mode / sustain and end loop
    jz .tp0                 ; (+10h-13h), key range, key centre, rate, name (+AEh-BFh); start, end and the loops
    push di                 ; (+8, +0Ch, +14h-53h) as offsets from the sample's first word
    mov si,LVBUF+0x10
    add di,0x10
    mov cx,4
    rep movsb
    pop di
    push di
    mov si,LVBUF+0xae
    add di,0xae
    mov cx,0x12
    rep movsb
    pop di
    mov si,8
.ao: mov ax,[si+LVBUF]
    mov dx,[si+LVBUF+2]
    and dx,0x1f
    add ax,[MRA]
    adc dx,[MRA+2]
    mov bx,di
    add bx,si
    call MRSET
    add si,4
    cmp si,0x10
    jnz .an
    mov si,0x14
.an: cmp si,0x54
    jb .ao
    jmp .ok
.tp0: mov al,[LVBUF+0xb1]   ; a sound file: its rate and name; start / end / every loop on the whole sample
    mov [di+0xb1],al
    push di
    mov si,LVBUF+0xb2
    add di,0xb2
    mov cx,12
    rep movsb
    pop di
    mov ax,[MRA]            ; starts: the first word
    mov dx,[MRA+2]
    lea bx,[di+8]
    call MRSET
    lea bx,[di+0x14]        ; (RH36: loop n's start is +14h + 4n, its end +34h + 4n; RH34-35 had them paired)
    mov cx,8
.ls: call MRSET
    add bx,4
    loop .ls
    mov ax,[MRT]            ; ends: the last word
    mov dx,[MRT+2]
    sub ax,1
    sbb dx,0
    add ax,[MRA]
    adc dx,[MRA+2]
    lea bx,[di+0xc]
    call MRSET
    lea bx,[di+0x34]
    mov cx,8
.le: call MRSET
    add bx,4
    loop .le
.ok: mov bx,S_MRS            ; (RH46i: MRQ cleared by MRRPLY0, as before; the second clear here went)
    call NMSG
    xor bl,bl
    jmp MRRPLY0

MRMV:               ; the address dword at [bx] += MRDA (21 bits, its flags kept)
    mov ax,[MRDA]
    mov dx,[MRDA+2]
    add ax,[bx]
    adc dx,[bx+2]
MRSET:              ; the address dword at [bx] = dx:ax (21 bits, its flags kept)
    and dx,0x1f
    mov [bx],ax
    and word [bx+2],0xffe0
    or [bx+2],dx
    ret

MRD:                ; data
    cmp word [MRV],0
    mov bl,1
    jz MRRPLY
    cmp word [SXK],87
    jnz MRRPLY
    mov cx,82
    call MRCK
    jnz MRRPLY
    mov al,[THT+4]          ; q
    mov ah,[THT+5]
    shl al,1
    shr ax,1
    cmp ax,[MRQ]
    jnz MRRPLY
    mov si,THT+6
    mov di,LVBUF
    mov cx,10
    call MRUNP
    mov cx,35
    cmp word [MRN+2],0
    jnz .n
    cmp [MRN],cx
    jae .n
    mov cx,[MRN]
.n: jcxz .q
    sub [MRN],cx
    sbb word [MRN+2],0
    mov ax,[MRA]
    mov dx,[MRA+2]
    add [MRA],cx
    adc word [MRA+2],0
    push ds
    pop es
    call LVWR
    push ds
    pop es
.q: inc word [MRQ]
    xor bl,bl
    jmp MRRPLY

MRE:                ; end
    cmp word [MRV],0
    mov bl,1
    jz MRRPLY
    mov ax,[MRN]
    or ax,[MRN+2]
    jnz MRRPLY
    mov ax,[MRV]            ; done: q = the voice number
    sub ax,0x2288
    mov cl,0xc0
    div cl
    inc al
    xor ah,ah
    mov [MRQ],ax
    mov di,S_MRD+15
    call DEC2
    mov word [MRV],0
    mov bx,S_MRD
    call NMSG
    mov bl,4
    jmp MRRPLY

MRDROP:             ; an unfinished receive's voice deleted (as UDROP)
    mov di,[MRV]
    or di,di
    jz .z
    mov word [MRV],0
    cmp word [di+0x10],0
    jz .z
    call L61DB
    push word [si+8]
    push word 0
    push di
    APIC 169,4
    call L61DB
    pop ax
    cmp ax,[si+8]
    jz .z
    call ADDREF
.z: ret

; RH46i: MRRPLY, the answer (was in fx/matrixz.asm, always loaded; the bank overlay has its own copy, MRRPLYB)
MRRPLY0: mov word [MRQ],0
MRRPLY:             ; bl = status: F0 7D 46 5A 21 s q0 q1 F7 into the FZ's own MIDI OUT queue (when there is room)
    mov al,[0xada]
    sub al,[0xadc]
    dec al
    cmp al,9
    jb .x
    mov ax,[MRQ]
    mov [S_MRR+6],al
    and byte [S_MRR+6],0x7f
    shl ax,1
    mov [S_MRR+7],ah
    and byte [S_MRR+7],0x7f
    mov [S_MRR+5],bl
    mov si,S_MRR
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

S_MRR: db 0xf0,0x7d,0x46,0x5a,0x21,0,0,0,0xf7
S_MRS: db 'MIDI RECEIVE...',0
S_MRD: db 'MIDI RECEIVE: V00',0

%if ($-$$) > 0x3A0
%error the receive overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4046
    times 0x400-($-$$) db 0x5a
