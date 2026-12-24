; ---------- RH41: CHOP's slices, the overlay, disk sector 72 (signature 4048h at D400h and D7BEh), loaded through OVCALL
; by CHSLO (fx/tools40.asm) from CHOP (fzed.asm). Moved here for room: CHSLICE and CHFIN from tools overlay 2 (fx/ov3.asm,
; sector 47), CHKEY and WCOPY from the code sectors (fzed.asm), CHCHAN and CHNMD from fx/tools40.asm: about 220 bytes of
; the always-loaded code and 400 of tools overlay 2 freed. Nothing else calls them. RH46i: CHFIN ends in CHOP's message
; (CHOPMSG), moved here from the wave overlay (sector 50, now free), and 'CHOP: NO VOICE' from the always-loaded code.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x4048
CHSLICE:            ; FZED41H (from CHOP in fzed.asm, for room): 4. each slice; bx = 0 done, else the message
    mov byte [CHI],0
.sl: mov al,[CHI]           ; 4. each slice
    cmp al,[NBND]
    jae .sld
    mov bx,[CHBANK]         ; PERF40J: a bank holds 64 places
    cmp word [bx],64
    jb .s0
.sld: jmp CHFIN.done        ; FZED41K: on into the finish (from CHOP, for room)
.s0: call L61DB
    mov di,0x2288           ; free voice slot
    mov cx,64
.fv: cmp di,si
    jz .fn
    cmp word [di+0x10],0
    jz .got
.fn: add di,0xc0
    loop .fv
    mov bx,S_CV
    jmp CHFIN.err
.got: mov bl,[CHI]           ; length = SBND[i+1] - SBND[i]
    xor bh,bh
    shl bx,2
    mov ax,[bx+SBND+4]
    mov dx,[bx+SBND+6]
    sub ax,[bx+SBND]
    sbb dx,[bx+SBND+2]
    mov [CHL],ax
    mov [CHL+2],dx
    push di
    push dx
    push ax
    push word 0
    push di
    APIC 117,8              ; FZ allocates wave memory for the slice
    pop di
    or bx,bx
    jz .al
    mov bx,S_CM
    jmp CHFIN.err
.al: call L61DB
    push si                 ; copy all settings except addresses
    push di
    mov ax,[si+0x10]
    mov [di+0x10],ax
    add si,0x54
    add di,0x54
    mov cx,0xc0-0x54
    call MOVB
    pop di
    pop si
    call SLNAME             ; RH43: 'BREAK 03' (the copy gave it the source's name)
    mov word [di+0x12],0x0808   ; one-shot, loops parked at the slice end, no loop time
    mov ax,[di+0xc]
    mov dx,[di+0xe]
    and dx,0x1f
    xor bx,bx
.lp: mov [bx+di+0x14],ax
    mov [bx+di+0x16],dx
    mov [bx+di+0x34],ax
    mov [bx+di+0x36],dx
    add bx,4
    cmp bx,32
    jb .lp
    xor bx,bx
.lt: mov word [bx+di+0x64],0
    inc bx
    inc bx
    cmp bx,16
    jb .lt
    call CHKEY              ; FZED41R: keys by LAYOUT (fzed.asm; ONE KEY: C2 + slice)
    push di                 ; wave data: SBND[i] -> slice start, CHL words
    mov bl,[CHI]
    xor bh,bh
    shl bx,2
    mov ax,[bx+SBND]
    mov dx,[bx+SBND+2]
    mov cx,[di+8]
    mov bx,[di+0xa]
    call WCOPY
    pop di
    mov bx,[CHBANK]         ; bank area
    mov al,[CHI]
    xor ah,ah
    mov si,ax
    add bx,si
    add bx,[CHBASE]         ; PERF40J: after the places already in the bank
    mov al,[di+0xae]        ; FZED41R: the bank area's keys as the slice's
    mov [bx+2],al
    mov al,[di+0xaf]
    mov [bx+0x42],al
    mov al,[di+0xb0]
    mov [bx+0x102],al
    mov byte [bx+0x82],0x7f
    mov byte [bx+0xc2],0
    mov byte [bx+0x1c2],0
    mov al,[CHOKV]          ; PERF40A: FFh all outputs, 01h output 1 = choke
    mov [bx+0x182],al
    call CHCHAN             ; PERF40J: the FZ's channel (own CHOP bank) or Gills' (CHOP INTO TARGET)
    mov [bx+0x142],al
    mov bx,[CHBANK]
    shl si,1
    mov [si+CHV],di
    add bx,[CHBASE]
    add bx,[CHBASE]
    mov [bx+si+0x202],di
    mov bx,[CHBANK]
    inc word [bx]
    inc byte [CHI]
    mov al,[CHI]
    mov [CHCNT],al
    jmp .sl
CHFIN:              ; FZED41K (from CHOP in fzed.asm, for room): 5. after the slices: .err with bx = why it stopped,
.err: mov [CHWHY],bx
    call NMSG
    cmp byte [CHCNT],0
    jz .r
    jmp .dz
.done: mov word [CHWHY],0
.dz: call L61DB
    mov [CHOWN],si
    mov ax,si               ; bank name 'CHOP Vnn' = source voice number
    sub ax,0x2288
    mov cl,0xc0
    div cl
    inc al
    call CHNMD              ; PERF40J: (a chop into a target bank leaves the bank's name alone)
    mov byte [di+0x287],'V'
    add di,0x288
    call DEC2
    call CHPROP
    call CHON
    jmp CHOPMSG             ; RH46i: the message, here now (it was the wave overlay's, sector 50: a disk read a CHOP)
.r: ret
CHKEY:              ; FZED41R: slice CHI of NBND: the voice's keys (di+AEh highest, AFh lowest, B0h original) by LAYOUT
    mov al,[CHI]
    mov cl,[CHLAY]
    cmp cl,3
    jb .s
    mov ah,[NBND]           ; LAST WIDE: the others one key each; the last an octave either side, above them
    dec ah
    cmp al,ah
    jb .one
    add al,36+12
    mov dl,al
    mov ah,al
    sub ah,12
    add al,12
    jmp short .set
.s: cmp cl,1
    jb .one
    push ax                 ; SPREAD: the keyboard's 61 keys shared out, each slice's own pitch in the middle of its
    mov al,61               ; zone (at most an octave either side)
    xor ah,ah
    div byte [NBND]
    cmp al,25
    jbe .w
    mov al,25
.w: mov cl,al
    pop ax
    mul cl
    add al,36
    mov ah,al
    mov dl,cl
    shr dl,1
    add dl,al
    add al,cl
    dec al
    jmp short .set
.one: add al,36
    mov ah,al
    mov dl,al
.set: mov [di+0xae],al
    mov [di+0xaf],ah
    mov [di+0xb0],dl
    ret
WCOPY:              ; copy [NCNT]=CHL words from wave dx:ax to wave bx:cx (word addresses)
    push es
    shl ax,1                ; source byte address -> bank / offset
    rcl dx,1
    mov si,ax
    mov [CHSB],dl
    shl cx,1                ; destination
    rcl bx,1
    mov di,cx
    mov [CHDB],bl
    mov ax,0x1000
    mov es,ax
    in al,0x22
    and al,0xc0
    mov ah,al
    mov bp,[CHL]
.w: mov al,[CHSB]
    and al,0x3f
    or al,ah
    out 0x22,al
    mov dx,[es:si]
    mov al,[CHDB]
    and al,0x3f
    or al,ah
    out 0x22,al
    mov [es:di],dx
    inc si
    inc si
    jnz .s
    inc byte [CHSB]
.s: inc di
    inc di
    jnz .d
    inc byte [CHDB]
.d: sub bp,1
    sbb word [CHL+2],0
    mov dx,bp
    or dx,[CHL+2]
    jnz .w
    pop es
    ret
CHCHAN: mov al,[RAWCH]      ; PERF40J: slices' MIDI channel: Gills' (target bank) or the FZ's (own CHOP bank)
    cmp byte [CHMOD],0
    jnz .r
    mov al,[0xdeb]
    and al,0x0f
.r: ret
CHNMD: mov di,[CHBANK]      ; PERF40J: where the CHOP name's 'Vnn' goes; for a target bank, spare bytes (800Ch-800Eh)
    cmp byte [CHMOD],0
    jz .r
    mov di,0x800C-0x287
.r: ret

SLNAME:             ; RH43: slice CHI (voice di) named after its source, up to 9 characters, and its number: 'BREAK 03'
    push si                 ; ('SLICE 03' if the source has no name); keeps si, di
    lea bx,[di+0xb2]
    mov cx,9
.t: mov si,cx
    cmp byte [bx+si-1],' '
    ja .f
    loop .t
    mov word [bx],'SL'
    mov word [bx+2],'IC'
    mov byte [bx+4],'E'
    mov cx,5
.f: add bx,cx
    mov byte [bx],' '
    mov al,[CHI]
    inc al
    push di
    lea di,[bx+1]
    call DEC2
    pop di
    add bx,3
.p: lea ax,[di+0xbe]        ; the rest of the 12 characters: spaces
    cmp bx,ax
    jae .r
    mov byte [bx],' '
    inc bx
    jmp short .p
.r: pop si
    ret

CHOPMSG:            ; FZED41K / 41P: CHOP's last step after tools overlay 2's finish: 'CHOP nn/nn ...' and live FX back on
                    ; (RH46i: from the wave overlay, sector 50)
    mov al,[CHCNT]
    mov di,S_CO+5
    call DEC2
    mov al,[CHN]
    mov di,S_CO+8
    call DEC2
    mov si,S_CK             ; reason when fewer slices than asked for
    mov al,[CHCNT]
    cmp al,[CHN]
    jae .w0
    mov si,S_CKH            ; (transient mode found fewer hits)
.w0: mov bx,[CHWHY]
    cmp bx,S_CM
    jnz .w1
    mov si,S_CKM
.w1: cmp bx,S_CV
    jnz .w2
    mov si,S_CKV
.w2: mov ax,[si]
    mov [S_CO+11],ax
    mov ax,[si+2]
    mov [S_CO+13],ax
    mov byte [CHSBV],1      ; slices know where they came from (live FX on slices)
    mov ax,[GSAVE]
    mov [CHG0],ax
    mov ax,[GSAVE+2]
    mov [CHG0+2],ax
    mov bx,S_CO
    call NMSG
    cmp byte [LVWAS],0
    jz .r
    mov byte [LVWAS],0
    mov al,127
    jmp LVCC
.r: ret
S_CO: db 'CHOP 00/00 OK  ',0   ; (+10..+13 are written: keep the length)
S_CK: db ' OK '
S_CKM: db ' MEM'
S_CKH: db ' HIT'
S_CKV: db ' VOI'
S_CV: db 'CHOP: NO VOICE',0   ; RH46i: (was in the always-loaded code; only this overlay shows it)
%if ($-$$) > 0x3A0
%error the CHOP slices overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4048
    times 0x400-($-$$) db 0x5a
