; ---------- EXT module 6 (RH20 as module 8; RH24: 6): LIBRARY, disk sector 57 (signature 4039h). FZED 19 = 48-55.
; Loads a wavetable from the FZED disk itself (CC0 tables from wavedit-online, outputs/FZED/tables/NOTICE.md): each is
; 64 single cycles of 256 16-bit samples, RH24: two cycles to a disk sector from sector 80 (RH26; table t: 80 + 32 t; cycle
; 2k + 1 in the sector's second half).
;   CC113 TABLE:  19 tables (value x 19 / 128), named on line 3 as Render loads them (RH24: the names are in sector 63,
;                 17 bytes each; a private build.sh LUCIFER= build puts LUCIFER in the 19th place)
;   CC114 FRAMES: as WAVETABLE: 8, 16, 32, 64 (every 8th, 4th, 2nd, every source frame), then SMOOTH 129 / 257 / 513:
;                 all 64 source frames as key frames every 2nd / 4th / 8th frame (WTCOM crossfades between them; its
;                 WCPAR is told with WCLIB = A5h), the last key frame the last source frame again
;   CC115 LENGTH and FZED 37 RATE: as WAVETABLE (WCLT); 256 samples are stretched (linear) or squeezed (averaged) to it
; Memory as WAVETABLE: an empty edit voice gets new memory, else its own if the table fits (TOO BIG:NEWVOICE), and
; TOO BIG: MEMORY when the FZ has no room. Frames at 0.8 of full scale, as the made ones.
; A sector read overwrites D400h-D7FFh, where this module runs, so the module copies its loader to THT (BE00h-BFFFh,
; the live FX curve / ring table: live FX are off for the overlay, and the table is marked to be built again) and
; runs it there; the loader reads each cycle into D400h, resamples it into the voice, then hands over to WTCOM.
    dw 0x4039
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT LIBRARY',0
    times 0x20-($-$$) db 0
    clc
    ret
    nop
    jmp near LBRUN          ; +23h
LBOLD equ 0xBFF0            ; RH22: the edit voice's mode before WVSH (in THT, past the loader: room)

LBSEC equ 96                ; first table sector (RH45: 96; RH26: 80; 64 before: 64-95 free for modules / overlays)
LBNT equ 19                 ; RH23: tables (RH24: their names in sector 63)
LBNS equ 63                 ; RH24: the names' sector
LBLT: dw 10,20,41,82,164,327,655,1309     ; as WTCOM's WCLT ([band - rate + 3])
LBNF equ 0xBFF2             ; frames (in THT, past the loader)
LBTOT equ 0xBFF4            ; dd: words, the 8 guard words included
S_LBM: db 'TOO BIG: MEMORY',0
S_LBV: db 'TOO BIG:NEWVOICE',0

LBRUN:              ; si = the edit voice
    mov al,[FXREZ]          ; TABLE
    mov ah,LBNT
    mul ah
    shl ax,1
    mov al,ah               ; 0-18
    mov ah,17
    mul ah
    add ax,0xD400
    mov [LBNM],ax           ; RH24: its name, once sector 63 is in D400h
    sub ax,0xD400
    mov cl,17
    div cl
    mov ah,32
    mul ah
    add ax,LBSEC
    mov [LDBS],ax           ; (RH24: 32 sectors a table)           ; (the loader's settings are set here, in the module, and copied with it)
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
.ms: mov bx,[0xe04]          ; RH22: its mode before: a voice emptied only by letting go of a shared wave (unison's
    mov ax,[bx+0x10]        ; layers, COPY VOICE) keeps its envelopes, filter and the rest
    mov [LBOLD],ax
    call WVSH6              ; (as the preset waves) a shared wave is let go first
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
    mov ax,[LBOLD]
    or ax,ax
    jnz .kp
    mov word [si+0x10],0x1d7
    mov ax,0x007f
    call INIT
    mov byte [WNEW],1
    mov si,[WTV]
    jmp short .hv
.kp: mov [si+0x10],ax       ; (RH22: new memory, everything else as it was)
.hv: cmp word [0xD7BE],0x4039  ; the FZ calls' stack must not have reached this module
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
.big: mov bx,S_LBM          ; (RH22: the FZ calls' stack too, for room)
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
LDR0: dw 0x4039             ; (THT's marker while the loader runs there)
LDGO:
    mov ax,LBNS             ; RH24: the names' sector first: line 3 shows the table's
    call LDRD
    mov bx,[RL(LBNM)]
    mov ax,NMSG
    call ax
    xor ax,ax
    mov [LDM],ax
.k: mov ax,[LDM]        ; key frame m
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
.rd: push ax
    shr ax,1                ; RH24: cycle f is in sector LDBS + f / 2
    add ax,[RL(LDBS)]
    call LDRD
    pop ax
    test al,1
    jz .ev
    push ds                 ; an odd cycle, the sector's second half: to D400h straight away (before any FZ
    pop es                  ; call's stack can reach the top of D400h-D7FFh)
    cld
    mov si,0xD600
    mov di,0xD400
    mov cx,256
    rep movsw
.ev: mov ax,[LDM]           ; to WST + m x (spacing x L)
    mul word [RL(LBSL)]
    add ax,[WST]
    adc dx,[WST+2]
    mov cx,[RL(LBL)]
    call LDFR
    inc word [LDM]
    jmp .k
.gd: mov ax,[RL(LBGD)]      ; the 8 guard words: the last frame's cycle again (still in D400h)
    mov dx,[RL(LBGD)+2]
    mov cx,8
    call LDFR
    push word WCBACK        ; WTCOM (sector 60) sets the voice up and crossfades SMOOTH's frames
    push word 0x403C
    mov ax,OVCALL
    jmp ax

LDRD:               ; RH24: sector ax into D400h (FZ disk read, as OVCALL)
    push word 0
    push word 0xD400
    push ax
    push word 0xbf
    mov bx,L6004
    call bx
    add sp,8
    ret

LDFR:               ; cx words of the cycle in D400h (resampled to LBL a cycle) to wave dx:ax, 128 at a time
    mov [LDA],ax
    mov [LDA+2],dx
    mov [LDN],cx
    xor bx,bx               ; bx = j, the word in the cycle
.ch: mov cx,[LDN]
    sub cx,bx
    jz .r
    cmp cx,128
    jbe .c
    mov cx,128
.c: mov [LDC],cx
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
    sub ax,[LDC]
    xor dx,dx
    add ax,[LDA]
    adc dx,[LDA+2]
    mov cx,[LDC]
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
    mov [LDSUM],ax
    mov [LDSUM+2],ax
.s: mov ax,[si+0xD400]
    cwd
    add [LDSUM],ax
    adc [LDSUM+2],dx
    inc si
    inc si
    loop .s
    pop cx
    mov ax,[LDSUM]
    mov dx,[LDSUM+2]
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
LBNM: dw 0                  ; RH24: the table's name in D400h (sector 63)
LDREND:
LDM equ 0xBFE0              ; (RH22: the loader's working words, past it in THT, for room) key frame
LDA equ 0xBFE2              ; dd
LDN equ 0xBFE6
LDC equ 0xBFE8
LDSUM equ 0xBFEA            ; dd
%if LDREND-LDR0 > 0x1E0         ; (RH22: BFE0h- holds its working words, BFF0h- the module's)
%error the LIBRARY loader does not fit THT
%endif

WVSH6:              ; RH46i (was WVSH, fx/tools40.asm, always loaded): si = edit voice. If it shares its wave memory,
    call L61DB              ; it lets go of it (WDEL), so the wave goes into new memory and the other voice keeps its sound
    cmp word [si+0x10],0
    jz .r
    call SHARED
    jnz .r
    call WDEL
.r: ret
%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error LIBRARY reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4039
    times 0x400-($-$$) db 0x5a
