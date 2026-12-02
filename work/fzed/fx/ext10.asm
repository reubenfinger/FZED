; ---------- SMPCUT (RH21): disk sector 61 (signature 403Dh), SAMPLE's second half (fx/ext9.asm hands over to it with
; OVCALL; its settings are in THT from BF00h): the first empty voice, the table's memory there, that voice made the edit
; voice (as NEW VOICE), the key frames cut from the sample (each cycle from a rise through 0, resampled to L), the 8 guard
; words, then WTCOM (sector 60) sets the voice up. Not an EXT module (no build stamp: FZED 19 module 10 shows BAD MODULE).
    dw 0x403D
    db 0, 0
    dw 0, 0, 0, 0
    db 'SMPCUT',0
    times 0x20-($-$$) db 0
S_SMF: db 'SAMPLE: NO SLOT',0
S_SMM: db 'TOO BIG: MEMORY',0
S_SMS: db 'SAMPLE:TOO SHORT',0
SCGO:
    mov ax,[SMP+2]         ; the frames' places: the sample less 2 cycles and 4 words, shared by keys - 1 steps
    shl ax,1
    add ax,4
    mov cx,[SMN]
    mov dx,[SMN+2]
    sub cx,ax
    sbb dx,0
    mov bx,S_SMS
    jc .m
    mov bx,[SMK]
    dec bx                  ; (keys - 1 >= 7: a step fits 16 bits up to 458 K words)
    mov ax,dx
    xor dx,dx
    div bx
    mov ax,cx
    div bx
    mov [SMQ+2],ax
    xor ax,ax
    div bx
    mov [SMQ],ax
    mov ax,[SMP]            ; resampling step = cycle / L, 16.16
    mov dx,[SMP+2]
    mov cx,[SML]
    push ax
    mov ax,dx
    xor dx,dx
    div cx
    mov bx,ax
    pop ax
    div cx
    mov [SMST],ax
    mov [SMST+2],bx
    mov di,0x2288           ; the first empty voice slot
    mov cx,64
    xor bx,bx
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    inc bx
    loop .fv
    mov bx,S_SMF
    jmp .m
.got: push bx
    push di
    push word [SMTOT+2]
    push word [SMTOT]
    push word 0
    push di
    APIC 117,8
    pop di
    pop cx
    or bx,bx
    mov bx,S_SMM
    jnz .m
    cmp word [0xD7BE],0x403D  ; the FZ calls' stack must not have reached this sector
    jnz .m
    mov si,di               ; the new voice is the edit voice now (as NEW VOICE): INIT, and the table's
    mov [0xe04],si
    mov word [0xe06],0
    mov [0xe02],cx
    mov [RV],si
    mov [CURV],si
    mov byte [CHPLAY],0
    call VDIRECT
    mov si,[0xe04]
    mov word [si+0x10],0x1d7
    mov ax,0x007f
    call INIT
    mov si,[0xe04]
    mov [WTV],si
    mov byte [WNEW],1
    mov ax,[si]
    mov dx,[si+2]
    and dx,0x1f
    mov [WST],ax
    mov [WST+2],dx
    xor ax,ax               ; the key frames
    mov [SMM],ax
    mov [SMAF],ax
    mov [SMA],ax
    mov [SMA+2],ax
.fr: mov ax,[SMM]
    cmp ax,[SMK]
    jae .gd
    call SMZC               ; from this place, where the wave rises through 0
    mov ax,[SMM]
    mul word [SMSP]
    mul word [SML]
    mov cx,[SML]
    call SMCYC              ; the cycle to frame m x spacing
    mov ax,[SMQ]
    add [SMAF],ax
    mov ax,[SMQ+2]
    adc [SMA],ax
    adc word [SMA+2],0
    inc word [SMM]
    jmp .fr
.gd: mov ax,[SMNF]          ; the 8 guard words: the last cycle again
    mul word [SML]
    mov cx,8
    call SMCYC
    push word WCBACK        ; WTCOM sets the voice up and crossfades SMOOTH's frames
    push word 0x403C
    jmp OVCALL
.m: jmp NMSG

SMZC:               ; SMZ = the first word from SMA within a cycle where x < 0 <= the next (else SMA)
    mov ax,[SMA]
    mov dx,[SMA+2]
    mov [SMZ],ax
    mov [SMZ+2],dx
    mov cx,[SMP+2]
.z: push cx
    mov ax,[SMZ]
    mov dx,[SMZ+2]
    call SMX
    mov bx,ax
    mov ax,[SMZ]
    mov dx,[SMZ+2]
    add ax,1
    adc dx,0
    call SMX
    pop cx
    or bx,bx
    jns .n
    or ax,ax
    jns .r
.n: add word [SMZ],1
    adc word [SMZ+2],0
    loop .z
    mov ax,[SMA]
    mov dx,[SMA+2]
    mov [SMZ],ax
    mov [SMZ+2],dx
.r: ret

SMX:                ; ax = the sample's word dx:ax (from its first, SMS), through the THT cache of 128; keeps bx, cx, di
    push bx
    push cx
    push di
    mov bx,ax
    mov cx,dx
    sub ax,[SMC]
    sbb dx,[SMC+2]
    jnz .ld
    cmp ax,127
    jb .h
.ld: mov [SMC],bx           ; load 128 words from there
    mov [SMC+2],cx
    mov ax,bx
    mov dx,cx
    add ax,[SMS]
    adc dx,[SMS+2]
    mov cx,128
    mov di,SMB
    call LVRDX
    push ds
    pop es
    xor ax,ax
.h: mov bx,ax
    shl bx,1
    mov ax,[bx+SMB]
    pop di
    pop cx
    pop bx
    ret

SMCYC:              ; cx words of the cycle from SMZ in steps of SMST (16.16, linear between words), to frame word dx:ax (+ WST)
    add ax,[WST]
    adc dx,[WST+2]
    mov [SMD1],ax
    mov [SMD1+2],dx
    mov [SMLO],cx
    xor ax,ax
    mov [SMJ],ax
    mov [SMD2],ax           ; position, 16.16 from SMZ
    mov [SMD2+2],ax
.ch: mov cx,[SMLO]
    sub cx,[SMJ]
    jz .r
    cmp cx,128
    jbe .c
    mov cx,128
.c: push cx
    mov di,LVBUF
.w: push cx
    mov ax,[SMD2+2]         ; x[p] + (x[p + 1] - x[p]) x fraction
    xor dx,dx
    add ax,[SMZ]
    adc dx,[SMZ+2]
    push ax
    push dx
    call SMX
    mov bx,ax
    pop dx
    pop ax
    add ax,1
    adc dx,0
    call SMX
    sar ax,1
    sar bx,1
    sub ax,bx               ; (x1 - x0) / 2
    mov cx,[SMD2]
    shr cx,1
    imul cx                 ; x fraction / 2, then / 2^14
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    shl bx,1
    add dx,bx
    mov [di],dx
    inc di
    inc di
    mov ax,[SMST]
    add [SMD2],ax
    mov ax,[SMST+2]
    adc [SMD2+2],ax
    pop cx
    loop .w
    pop cx
    push cx
    mov ax,[SMJ]
    xor dx,dx
    add ax,[SMD1]
    adc dx,[SMD1+2]
    call LVWR
    push ds
    pop es
    pop cx
    add [SMJ],cx
    jmp .ch
.r: ret

UNFIX:              ; RH25, from WTCOM (WCBACK's end; every table): with a unison stack on made from this voice, its
    cmp byte [UNN],2        ; bank areas follow the voice's new keys. The table sets the voice's original key (45 ...)
    jb .m                   ; and range (21-93), but the areas kept the old voice's centre and range, so every layer
    mov si,[UNE]            ; was transposed by the difference and the upper layers (SUB, 5TH ...) clamped or lost.
    cmp si,[WTV]            ; Each area that is this voice or a copy of it (not DUAL's picked voice): range = the
    jnz .m                  ; voice's, centre + (new key - layer 1's centre), so the interval stays
    mov bx,[UNBK]
    xor di,di
.f: cmp di,[bx]             ; layer 1 (the edit voice itself): its centre is the old key
    jae .m
    push di
    shl di,1
    cmp si,[bx+di+0x202]
    pop di
    jz .k
    inc di
    jmp .f
.k: mov cl,[si+0xb0]
    sub cl,[bx+di+0x102]    ; cl = new key - old key
    xor di,di
.e: cmp di,[bx]
    jae .m
    mov al,[bx+di+0x142]
    cmp al,[UNCH]
    jnz .n
    push di
    shl di,1
    mov ax,[bx+di+0x202]
    pop di
    cmp ax,[UNSV]
    jz .n
    add [bx+di+0x102],cl
    mov ax,[si+0xae]
    mov [bx+di+2],al        ; highest key
    mov [bx+di+0x42],ah     ; lowest key
.n: inc di
    jmp .e
.m: mov bx,S_WCD
    jmp NMSG
S_WCD: db 'TABLE READY',0   ; (RH25: from WTCOM, for room)

%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error SMPCUT reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x403D
    times 0x400-($-$$) db 0x5a
