; ---------- EXT module 8 (RH20): LIBRARY, disk sector 59 (signature 403Bh). FZED 19 = 64-71.
; Loads a wavetable from the FZED disk itself (CC0 tables from wavedit-online, outputs/FZED/tables/NOTICE.md): each is
; 64 single cycles of 256 16-bit samples, one cycle to a disk sector from sector 64 (table t: 64 + 64 t).
;   CC113 TABLE:  7 tables (value x 7 / 128), named at Render
;   CC114 FRAMES: as WAVETABLE: 8, 16, 32, 64 (every 8th, 4th, 2nd, every source frame), then SMOOTH 129 / 257 / 513:
;                 all 64 source frames as key frames every 2nd / 4th / 8th frame (WTCOM crossfades between them; its
;                 WCPAR is told with WCLIB = A5h), the last key frame the last source frame again
;   CC115 LENGTH and FZED 37 RATE: as WAVETABLE (WCLT); 256 samples are stretched (linear) or squeezed (averaged) to it
; Memory as WAVETABLE: an empty edit voice gets new memory, else its own if the table fits (TOO BIG:NEWVOICE), and
; TOO BIG: MEMORY when the FZ has no room. Frames at 0.8 of full scale, as the made ones.
; A sector read overwrites D400h-D7FFh, where this module runs, so the module copies its loader to THT (BE00h-BFFFh,
; the live FX curve / ring table: live FX are off for the overlay, and the table is marked to be built again) and
; runs it there; the loader reads each cycle into D400h, resamples it into the voice, then hands over to WTCOM.
    dw 0x403B
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT LIBRARY',0
    times 0x20-($-$$) db 0
    clc
    ret
    nop
    jmp near LBRUN          ; +23h

LBSEC equ 64                ; first table sector
LBNT equ 7                  ; tables
LBN: db 'LIB1 CLASSIC MRP',0
     db 'LIB2 BASS       ',0
     db 'LIB3 QUANT FM   ',0
     db 'LIB4 VOX FORMANT',0
     db 'LIB5 HARMONICS  ',0
     db 'LIB6 BITNOISE   ',0
     db 'LIB7 SUPERSAW   ',0
LBLT: dw 10,20,41,82,164,327,655,1309     ; as WTCOM's WCLT ([band - rate + 3])
LBNF: dw 0                  ; frames
LBTOT: dd 0                 ; words, the 8 guard words included
S_LBB: db 'TOO BIG',0
S_LBM: db 'TOO BIG: MEMORY',0
S_LBV: db 'TOO BIG:NEWVOICE',0

LBRUN:              ; si = the edit voice
    mov al,[FXREZ]          ; TABLE
    mov ah,LBNT
    mul ah
    shl ax,1
    mov al,ah               ; 0-6
    push ax
    mov ah,17
    mul ah
    add ax,LBN
    mov bx,ax
    call NMSG
    pop ax
    mov ah,64
    mul ah
    add ax,LBSEC
    mov [LDBS],ax           ; (the loader's settings are set here, in the module, and copied with it)
    mov al,[FXDF]           ; FRAMES: band 0-6
    mov ah,7
    mul ah
    shl ax,1
    mov cl,ah
    mov byte [WCLIB],0
    cmp cl,4
    jae .sm
    mov ax,8                ; 8 << b frames, source frame = m << (3 - b), every frame a key
    shl ax,cl
    mov [LBNF],ax
    mov [LBK],ax
    mov ch,3
    sub ch,cl
    mov [LBSH],ch
    mov word [LBS],1
    jmp short .ln
.sm: sub cl,3               ; SMOOTH: spacing 2 / 4 / 8, 64 x spacing + 1 frames, 65 keys (source 0-63, 63 again)
    mov ax,1
    shl ax,cl
    mov [LBS],ax
    mov cl,6
    shl ax,cl
    inc ax
    mov [LBNF],ax
    mov word [LBK],65
    mov byte [LBSH],0xff
    mov byte [WCLIB],0xA5
.ln: mov al,[FXIN]           ; LENGTH and RATE
    aam 26
    mov bl,ah
    sub bl,[WTRT]
    add bl,3
    xor bh,bh
    shl bx,1
    mov cx,[bx+LBLT]
    mov [LBL],cx
    mov ax,[LBNF]
    mul cx
    add ax,8
    adc dx,0
    mov [LBTOT],ax
    mov [LBTOT+2],dx
    mov ax,[LBS]
    mul cx
    mov [LBSL],ax           ; words from one key frame to the next
    cmp cx,256
    jb .ms
    mov dx,0x100            ; stretched: source step 256 / L in 16.16 (L > 256: under 1.0)
    xor ax,ax
    div cx
    mov [LBST],ax
.ms: call WVSH               ; (as WAVETABLE) a shared wave is let go first
    mov [WTV],si
    mov byte [WNEW],0
    cmp word [si+0x10],0
    jnz .hv
    push word [LBTOT+2]     ; empty voice: allocate the table, INIT envelopes / filter
    push word [LBTOT]
    push word 0
    push si
    APIC 117,8
    mov si,[WTV]
    or bx,bx
    mov bx,S_LBM
    jnz .msg
    mov word [si+0x10],0x1d7
    mov ax,0x007f
    call INIT
    mov byte [WNEW],1
    mov si,[WTV]
.hv: cmp word [0xD7BE],0x403B  ; the FZ calls' stack must not have reached this module
    jnz .big
    mov bx,[si]             ; the stored wave start / end
    mov cx,[si+2]
    and cx,0x1f
    mov [WST],bx
    mov [WST+2],cx
    mov ax,[si+4]
    mov dx,[si+6]
    and dx,0x1f
    sub ax,bx
    sbb dx,cx
    jc .big
    sub ax,[LBTOT]
    sbb dx,[LBTOT+2]
    jnc .ok
    mov bx,S_LBV
    jmp short .msg
.big: mov bx,S_LBB
.msg: jmp NMSG
.ok: mov ax,[LBNF]          ; guard words' place: WST + frames x L
    mul word [LBL]
    add ax,[WST]
    adc dx,[WST+2]
    mov [LBGD],ax
    mov [LBGD+2],dx
    mov byte [CVAL],0       ; THT is the loader's now: the curve and ring tables are built again when next needed
    mov byte [RSHC],0
    push ds
    pop es
    cld
    mov si,LDR0             ; the loader and its settings to THT, then run it there
    mov di,0xBE00
    mov cx,LDREND-LDR0
    rep movsb
    mov ax,0xBE02
    jmp ax

; the module's copies of the loader's settings, copied with it (RL: their address in THT)
%define RL(x) (0xBE00 + (x) - LDR0)
LDR0: dw 0x403B             ; (THT's marker while the loader runs there)
LDGO:
    xor ax,ax
    mov [RL(LDM)],ax
.k: mov ax,[RL(LDM)]        ; key frame m
    cmp ax,[RL(LBK)]
    jae .gd
    mov cl,[RL(LBSH)]       ; its source frame
    cmp cl,0xff
    jz .sm
    shl ax,cl
    jmp short .rd
.sm: cmp ax,63
    jbe .rd
    mov ax,63
.rd: add ax,[RL(LDBS)]
    push word 0             ; the cycle into D400h (FZ disk read, as OVCALL)
    push word 0xD400
    push ax
    push word 0xbf
    mov bx,L6004
    call bx
    add sp,8
    mov ax,[RL(LDM)]        ; to WST + m x (spacing x L)
    mul word [RL(LBSL)]
    add ax,[WST]
    adc dx,[WST+2]
    mov cx,[RL(LBL)]
    call LDFR
    inc word [RL(LDM)]
    jmp .k
.gd: mov ax,[RL(LBGD)]      ; the 8 guard words: the last frame's cycle again (still in D400h)
    mov dx,[RL(LBGD)+2]
    mov cx,8
    call LDFR
    push word WCBACK        ; WTCOM (sector 58) sets the voice up and crossfades SMOOTH's frames
    push word 0x403A
    mov ax,OVCALL
    jmp ax

LDFR:               ; cx words of the cycle in D400h (resampled to LBL a cycle) to wave dx:ax, 128 at a time
    mov [RL(LDA)],ax
    mov [RL(LDA)+2],dx
    mov [RL(LDN)],cx
    xor bx,bx               ; bx = j, the word in the cycle
.ch: mov cx,[RL(LDN)]
    sub cx,bx
    jz .r
    cmp cx,128
    jbe .c
    mov cx,128
.c: mov [RL(LDC)],cx
    mov di,LVBUF
.w: call LDVAL
    mov dx,26214            ; 0.8 of full scale
    imul dx
    shl ax,1
    rcl dx,1
    mov [di],dx
    inc di
    inc di
    inc bx
    loop .w
    push bx
    mov ax,bx
    sub ax,[RL(LDC)]
    xor dx,dx
    add ax,[RL(LDA)]
    adc dx,[RL(LDA)+2]
    mov cx,[RL(LDC)]
    mov si,LVWR
    call si
    push ds
    pop es
    pop bx
    jmp .ch
.r: ret

LDVAL:              ; ax = word j (bx) of a cycle of LBL words, from the 256 in D400h; keeps bx, cx, di
    push cx
    mov cx,[RL(LBL)]
    cmp cx,256
    jb .avg
    mov ax,bx               ; stretched: position j x 256 / L in 16.16, linear between its two samples
    mul word [RL(LBST)]
    mov si,dx
    shl si,1
    and si,511
    shr ax,1                ; fraction / 2 (0-7FFFh, for imul)
    mov cx,ax
    mov ax,[si+0xD402]
    cmp si,510
    jnz .n
    mov ax,[0xD400]         ; (sample 255 to sample 0: the cycle goes round)
.n: sar ax,1
    mov dx,[si+0xD400]
    sar dx,1
    sub ax,dx               ; (s1 - s0) / 2
    imul cx                 ; x fraction / 2
    shl ax,1                ; / 2^14
    rcl dx,1
    shl ax,1
    rcl dx,1
    add dx,[si+0xD400]      ; + s0
    xchg ax,dx
    pop cx
    ret
.avg: mov ah,bl              ; squeezed: the mean of samples j x 256 / L ... (j + 1) x 256 / L - 1
    xor al,al
    xor dx,dx
    div cx
    push ax
    mov ah,bl
    inc ah                  ; (j < L < 256)
    xor al,al
    xor dx,dx
    div cx                  ; (j + 1) x 256 / L
    pop si
    mov cx,ax
    sub cx,si               ; count (at least 1)
    push cx
    shl si,1
    xor ax,ax
    mov [RL(LDSUM)],ax
    mov [RL(LDSUM)+2],ax
.s: mov ax,[si+0xD400]
    cwd
    add [RL(LDSUM)],ax
    adc [RL(LDSUM)+2],dx
    inc si
    inc si
    loop .s
    pop cx
    mov ax,[RL(LDSUM)]
    mov dx,[RL(LDSUM)+2]
    idiv cx
    pop cx
    ret

LDBS: dw 0                  ; the table's first sector
LBK: dw 0                   ; key frames
LBSH: db 0                  ; source frame = key << LBSH (FFh: SMOOTH, the key itself, at most 63)
LBS: dw 0                   ; spacing
LBL: dw 0                   ; words a frame
LBSL: dw 0                  ; spacing x L
LBST: dw 0                  ; stretch step
LBGD: dd 0                  ; the guard words' place
LDM: dw 0                   ; key frame
LDA: dd 0
LDN: dw 0
LDC: dw 0
LDSUM: dd 0
LDREND:
%if LDREND-LDR0 > 0x200
%error the LIBRARY loader does not fit THT
%endif

%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error LIBRARY reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x403B
    times 0x400-($-$$) db 0x5a
