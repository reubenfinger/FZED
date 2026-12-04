; ---------- RH28: the undo overlay, disk sector 64 (signature 4040h at D400h and D7BEh), loaded into D400h-D7BFh through
; OVCALL. Before Render (FXRUN, and FXREN2 through it) and Normalise (fx/ov4.asm) change the edit voice's sample, UPREP /
; UPREPN copy the words they will change into a voice of their own, named UNDO (the first empty voice, the FZ's allocate
; call as BACKUP uses). FZED 38 A/B (UABCC, >= 120, again after < 64) swaps the two word for word, so the edit voice plays
; the render or what it was before, as often as you like. A new Render / Normalise drops the last copy first (UDROP), and
; so does leaving FZED (XGO, fzed.asm), ENTER or ESC alike (ESC keeps the render).
; No room for the copy (no empty voice or not enough memory): NO UNDO: MEMORY and nothing is done; the next press goes
; ahead without an undo. The copy's place is kept as an offset from the start of the edit voice's memory area (voice +0),
; so it still fits after the FZ moves memory; A/B checks the voice, the UNDO voice and that the range lies in the area.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x4040               ; (not an EXT module: modules never map to sector 64)
UPREPN:             ; Normalise: the voice's own start .. end. CF=1: don't go on
    mov al,1
    jmp short UPR
UPREP:              ; Render: GSAVE .. AE, the range live FX and Render work on (as BACKUP)
    mov al,0
UPR:
    push ax
    call LVOFF              ; (live FX on: the clean words back first, so the copy is what you had before them)
    call UDROP              ; the last copy goes first (its memory may be what this one needs)
    call L61DB
    pop ax
    or al,al
    jz .gs
    mov ax,[si+8]
    mov dx,[si+0xa]
    mov cx,[si+0xc]
    mov bx,[si+0xe]
    jmp short .rg
.gs: mov ax,[GSAVE]
    mov dx,[GSAVE+2]
    mov cx,[AEL]
    mov bx,[AEH]
.rg: cmp word [si+0x10],0
    jz .go                  ; no sound: nothing to keep (and nothing to render)
    and dx,0x1f
    and bx,0x1f
    mov [UG],ax
    mov [UG+2],dx
    sub cx,ax
    sbb bx,dx
    jc .go
    add cx,1                ; words: first .. last
    adc bx,0
    mov [UN],cx
    mov [UN+2],bx
    call UAREA              ; dx:ax = the area's start, bx:cx its end (one past)
    mov di,[UG]             ; the range must lie in the area (else no undo: go on)
    mov bp,[UG+2]
    sub di,ax
    sbb bp,dx
    jc .go
    mov [UOFF],di
    mov [UOFF+2],bp
    mov ax,[UG]
    mov dx,[UG+2]
    add ax,[UN]
    adc dx,[UN+2]
    sub cx,ax
    sbb bx,dx
    jc .go
    mov di,0x2288           ; the first empty voice
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    jmp .nm
.got: mov ax,[UN]
    mov dx,[UN+2]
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
    mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [UNEW],ax
    mov [UNEW+2],dx
    mov [LVCD],ax
    mov [LVCD+2],dx
    mov ax,[UG]
    mov dx,[UG+2]
    mov [LVCS],ax
    mov [LVCS+2],dx
    mov ax,[UN]
    mov dx,[UN+2]
    mov [LVCL],ax
    mov [LVCL+2],dx
    push si
    push di
    call LVCOPY
    pop di
    pop si
    push si
    push di
    add si,8                ; its voice data: the edit voice's, after the allocation's own first 8 bytes
    add di,8
    mov cx,0xb8
    push ds
    pop es
    cld
    rep movsb
    pop di
    pop si
    lea bx,[di+8]           ; start and the eight loops' starts and ends: the copy's first word; the end is set below
    call UADJ
    lea bx,[di+0x14]
    mov cx,16
.lp: call UADJ
    add bx,4
    loop .lp
    mov ax,[UN]             ; end = first + words - 1
    mov dx,[UN+2]
    sub ax,1
    sbb dx,0
    add ax,[UNEW]
    adc dx,[UNEW+2]
    and word [di+0xe],0xffe0
    or [di+0xe],dx
    mov [di+0xc],ax
    push si
    push di
    lea di,[di+0xb2]
    mov si,S_UNN
    mov cx,12
    rep movsb
    pop di
    pop si
    mov [UVS],di
    mov [USRC],si
    mov byte [UAB],0
.go: mov byte [UWRN],0
    clc
    ret
.nm: cmp byte [UWRN],0      ; no room: say so once; the next press goes ahead without an undo
    jnz .go
    mov byte [UWRN],1
    mov bx,S_UNM
    call NMSG
    stc
    ret

UAREA:              ; si = voice -> dx:ax = its memory area's start (+0), bx:cx its end (+4, one past)
    mov ax,[si]
    mov dx,[si+2]
    and dx,0x1f
    mov cx,[si+4]
    mov bx,[si+6]
    and bx,0x1f
    ret

UADJ:               ; the address dword at [bx] (21 bits, flags above) -> the copy's first word, flags kept (the UNDO voice
    mov ax,[UNEW]           ; is only a store: its loops need not play)
    mov dx,[bx+2]
    and dx,0xffe0
    or dx,[UNEW+2]
    mov [bx],ax
    mov [bx+2],dx
    ret

UOK:                ; CF=0 when UVS is still this session's UNDO voice (with sound, named UNDO)
    mov di,[UVS]
    or di,di
    jz .n
    cmp word [di+0x10],0
    jz .n
    cmp word [di+0xb2],'UN'
    jnz .n
    cmp word [di+0xb4],'DO'
    jnz .n
    clc
    ret
.n: stc
    ret

UDROP:              ; the undo copy (if any) deleted; FZED's copies of the edit voice's addresses refreshed if it moved
    call UOK
    jc .z
    call L61DB
    push word [si+8]
    push word 0
    push di                 ; (the voice record, as CHOP's slices are deleted)
    APIC 169,4
    call L61DB
    pop ax
    cmp ax,[si+8]
    jz .z
    call ADDREF             ; (the FZ moved this voice's data)
.z: mov word [UVS],0
    ret

UABCC:              ; FZED 38 A/B: >= 120 swaps the edit voice's words and the UNDO copy's; < 64 arms it again
    cmp al,64
    jae .h
    mov byte [UARM],0
.r: ret
.h: cmp al,120
    jb .r
    cmp byte [UARM],0
    jnz .r
    mov byte [UARM],1
    mov al,[RST]            ; not while armed / recording
    dec al
    cmp al,3
    jb .r
    call LVOFF
    call UOK
    jc .no
    call L61DB
    cmp si,[USRC]
    jnz .no
    call UAREA
    add ax,[UOFF]           ; the range in the edit voice now
    adc dx,[UOFF+2]
    mov [LVCS],ax
    mov [LVCS+2],dx
    mov ax,[di+8]           ; the copy: its first word and length (end - first + 1)
    mov dx,[di+0xa]
    and dx,0x1f
    mov [LVCD],ax
    mov [LVCD+2],dx
    mov si,[di+0xc]
    mov di,[di+0xe]
    and di,0x1f
    sub si,ax
    sbb di,dx
    add si,1
    adc di,0
    mov [LVCL],si
    mov [LVCL+2],di
    mov ax,[LVCS]           ; it must still lie in the edit voice's area
    mov dx,[LVCS+2]
    add ax,si
    adc dx,di
    sub cx,ax
    sbb bx,dx
    jc .no
.sw: mov ax,[LVCL]
    or ax,[LVCL+2]
    jz .dn
    mov cx,128
    cmp word [LVCL+2],0
    jnz .c
    cmp [LVCL],cx
    jae .c
    mov cx,[LVCL]
.c: mov [UCNT],cx
    mov ax,[LVCS]           ; A (the edit voice) -> LVBUF -> THT
    mov dx,[LVCS+2]
    call LVRD
    push ds
    pop es
    cld
    mov si,LVBUF
    mov di,THT
    mov cx,[UCNT]
    rep movsw
    mov cx,[UCNT]           ; B (the copy) -> LVBUF -> A
    mov ax,[LVCD]
    mov dx,[LVCD+2]
    call LVRD
    mov cx,[UCNT]
    mov ax,[LVCS]
    mov dx,[LVCS+2]
    call LVWR
    push ds
    pop es
    cld
    mov si,THT              ; THT -> LVBUF -> B
    mov di,LVBUF
    mov cx,[UCNT]
    rep movsw
    mov cx,[UCNT]
    mov ax,[LVCD]
    mov dx,[LVCD+2]
    call LVWR
    mov cx,[UCNT]
    add [LVCS],cx
    adc word [LVCS+2],0
    add [LVCD],cx
    adc word [LVCD+2],0
    sub [LVCL],cx
    sbb word [LVCL+2],0
    jmp .sw
.dn: push ds
    pop es
    mov byte [CVAL],0       ; THT held the words: the curve and ring tables are built again when next needed
    mov byte [RSHC],0
    xor byte [UAB],1
    mov bx,S_UAR
    jz .m
    mov bx,S_UAO
.m: jmp NMSG
.no: mov bx,S_UNO
    jmp NMSG

UG: dd 0                    ; the range's first word (21-bit)
UN: dd 0                    ; its words
UNEW: dd 0                  ; the copy's first word
UCNT: dw 0
S_UNN: db 'UNDO        '
S_UNM: db 'NO UNDO: MEMORY',0
S_UNO: db 'NO UNDO',0
S_UAO: db 'A/B: BEFORE',0
S_UAR: db 'A/B: RENDER',0

%if ($-$$) > 0x3A0
%error the undo overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4040
    times 0x400-($-$$) db 0x5a
