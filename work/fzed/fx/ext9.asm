; ---------- EXT module 7 (RH21 as module 9; RH24: 7): SAMPLE, disk sector 58 (signature 403Ah). FZED 19 = 56-63.
; Makes a wavetable from the edit voice's sample, into the first empty voice (the sample's voice is kept, as a backup):
; the frames are single cycles taken evenly from the start of the sample to its end (the range FZED took: GSAVE to AE,
; chop slices or not), each starting where the wave rises through 0, resampled to LENGTH. The new voice becomes the
; edit voice and WTCOM sets it up as any other table (TABLE READY; with SMOOTH, the frames between key frames crossfaded).
;   CC113 PITCH:  0-63 AUTO: the cycle length is found from the sample (average magnitude difference of 128 words from
;                 the sample's middle against later ones: the shortest lag at a dip within 1/4 of the deepest, refined
;                 between words); 64-127 KEY: from the voice's original key and rate (A4 = 440 Hz)
;   CC114 FRAMES, CC115 LENGTH, FZED 37 RATE: as WAVETABLE (SMOOTH: 33 key frames, every 4th / 8th / 16th)
; Messages: SAMPLE:NO SAMPLE (the edit voice is empty), SAMPLE: NO SLOT, TOO BIG: MEMORY, SAMPLE: NO PITCH (AUTO found
; none: try KEY), SAMPLE:TOO SHORT (under 2 cycles more than the frames' places need), then TABLE READY.
; THT (BE00h-BFFFh: the live FX curve / ring table, free while modules run, marked to be built again) holds the sample
; words being read (BE00h-BEFFh) and the settings the two halves share (BF00h-): AUTO and the settings here, then the
; frames in SMPCUT (fx/ext10.asm, sector 61), which this module hands over to.
    dw 0x403A
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT SAMPLE',0
    times 0x20-($-$$) db 0
    clc
    ret
    nop
    jmp near SMRUN          ; +23h

SMB equ 0xBE00              ; THT: AUTO: the 128 reference words (the lagged ones in LVBUF); SMPCUT: a cache of 128 words
SMS equ 0xBF00              ; dd: the sample's first word
SMN equ 0xBF04              ; dd: its words
SMP equ 0xBF08              ; dd: the cycle, 16.16 words
SMNF equ 0xBF0C             ; frames
SMSP equ 0xBF0E             ; key frames' spacing
SML equ 0xBF10              ; words a frame
SMTOT equ 0xBF12            ; dd
SMM equ 0xBF16              ; key frame
SMK equ 0xBF18              ; key frames
SMQ equ 0xBF1A              ; dd: step between frames' places (fraction, words)
SMAF equ 0xBF1E             ; this frame's place: fraction, then (dd) words from SMS
SMA equ 0xBF20
SMZ equ 0xBF24              ; dd: where its cycle starts
SMC equ 0xBF28              ; dd: the cache's first word (high word FFFFh: none)
SMST equ 0xBF2C             ; dd: resampling step: cycle / L, 16.16
SMJ equ 0xBF30
SMT equ 0xBF32              ; AUTO: lag
SMR equ 0xBF34              ; dd: AUTO: the reference's first word
SMD0 equ 0xBF38             ; dd: AUTO: deepest sum
SMD1 equ 0xBF3C             ; dd: AUTO: the sums at t - 1, t - 2 (SMCYC: its place, its position)
SMD2 equ 0xBF40             ; dd
SMLO equ 0xBF44             ; AUTO: shortest lag, longest lag (SMCYC: its words)
SMHI equ 0xBF46
SMPS equ 0xBF48             ; AUTO pass (0: the deepest, 1: the first dip near it)
SME equ 0xBF4A              ; dd: AUTO: the reference's sum |x| / 4 (the deepest must be below it: else no pitch)
SMLT: dw 10,20,41,82,164,327,655,1309     ; as WTCOM's WCLT
SMKT: dd 5362036,5680880,6018682,6376572,6755742,7157460,7583065,8033977,8511702,9017834,9554063,10122177 ; A4's cycle at 36k x 2^(n/12), 16.16
S_SME: db 'SAMPLE:NO SAMPLE',0
S_SMP: db 'SAMPLE: NO PITCH',0

SMRUN:              ; si = the edit voice
    mov bx,S_SME
    cmp word [si+0x10],0
    jz .m0
    mov ax,[GSAVE]          ; the sample: GSAVE to AE
    mov dx,[GSAVE+2]
    and dx,0x1f
    mov [SMS],ax
    mov [SMS+2],dx
    mov cx,[AEL]
    mov bx,[AEH]
    and bx,0x1f
    sub cx,ax
    sbb bx,dx
    mov [SMN],cx
    mov [SMN+2],bx
    mov word [SMC+2],0xffff
    mov byte [WCLIB],0
    mov byte [CVAL],0       ; THT is the module's: the curve and ring tables are built again when next needed
    mov byte [RSHC],0
    mov al,[FXDF]           ; FRAMES: as WAVETABLE's WTPAR
    mov ah,7
    mul ah
    shl ax,1
    mov cl,ah
    mov dx,1
    mov ax,8
    cmp cl,4
    jb .f
    sub cl,2
    mov dl,1
    shl dl,cl
    mov ax,32
.f: shl ax,cl
    mov [SMK],ax
    cmp dx,1
    jz .n
    inc ax
    mov word [SMK],33
.n: mov [SMNF],ax
    mov [SMSP],dx
    mov al,[FXIN]           ; LENGTH and RATE
    aam 26
    mov bl,ah
    sub bl,[WTRT]
    add bl,3
    xor bh,bh
    shl bx,1
    mov cx,[bx+SMLT]
    mov [SML],cx
    mov ax,[SMNF]
    mul cx
    add ax,8
    adc dx,0
    mov [SMTOT],ax
    mov [SMTOT+2],dx
    mov si,[0xe04]
    cmp byte [FXREZ],64     ; PITCH
    jae .key
    call SMAUTO
    jnc .pt
    mov bx,S_SMP
.m0: jmp .m
.key: mov al,69             ; KEY: d = 69 - key: A4's cycle x 2^(d / 12) at 36k, then halved for each lower rate
    sub al,[si+0xb0]
    cbw
    add ax,60               ; (d + 60 >= 0: 5 octaves down at most)
    mov bl,12
    div bl                  ; al = octave + 5, ah = semitone
    mov cl,al
    mov bl,ah
    xor bh,bh
    shl bx,2
    mov ax,[bx+SMKT]
    mov dx,[bx+SMKT+2]
    sub cl,5
    jz .r0
    jb .dn
.up: shl ax,1
    rcl dx,1
    dec cl
    jnz .up
    jmp short .r0
.dn: neg cl
.d1: shr dx,1
    rcr ax,1
    dec cl
    jnz .d1
.r0: mov cl,[si+0xb1]       ; the sample's rate: 36k, 18k, 9k, 4.5k
    and cl,3
    jz .k1
.k2: shr dx,1
    rcr ax,1
    dec cl
    jnz .k2
.k1: mov [SMP],ax
    mov [SMP+2],dx
.pt: push word SCGO          ; the rest: SMPCUT (sector 61)
    push word 0x403D
    jmp OVCALL
.m: jmp NMSG

SMAUTO:             ; CF=0: SMP = the cycle found; CF=1 none
    mov cl,[si+0xb1]        ; lags 18 - 900 words at 36k (2 kHz - 40 Hz), halved for each lower rate (2 at 4.5k)
    and cl,3
    mov ax,18
    shr ax,cl
    mov [SMLO],ax
    mov ax,900
    shr ax,cl
    cmp word [SMN+2],0      ; at most (N - 128) / 2 (the reference and the longest lag of it both inside)
    jnz .l1
    mov bx,[SMN]
    sub bx,128
    jbe .no
    shr bx,1
    cmp ax,bx
    jbe .l1
    mov ax,bx
.l1: mov [SMHI],ax
    cmp ax,[SMLO]
    jbe .no
    mov ax,[SMN]            ; the reference: 128 words from the middle less half the longest lag
    mov dx,[SMN+2]
    shr dx,1
    rcr ax,1
    mov bx,[SMHI]
    shr bx,1
    sub ax,bx
    sbb dx,0
    add ax,[SMS]
    adc dx,[SMS+2]
    mov [SMR],ax
    mov [SMR+2],dx
    mov cx,128
    mov di,SMB
    call LVRDX
    push ds
    pop es
    xor bx,bx               ; its sum |x| / 2, halved
    xor di,di
    mov si,SMB
    mov cx,128
.e: lodsw
    sar ax,1
    jns .e1
    neg ax
.e1: add bx,ax
    adc di,0
    loop .e
    shr di,1
    rcr bx,1
    mov [SME],bx
    mov [SME+2],di
    mov byte [SMPS],0
    mov word [SMD0+2],0x7fff  ; (any sum is below it)
.ps: mov ax,[SMLO]
    dec ax
    mov [SMT],ax
    mov word [SMD1+2],0x7fff
    mov word [SMD2+2],0x7fff
.t: inc word [SMT]
    mov ax,[SMT]
    cmp ax,[SMHI]
    ja .pe
    xor dx,dx               ; the lagged 128 words
    add ax,[SMR]
    adc dx,[SMR+2]
    mov cx,128
    mov di,LVBUF
    call LVRDX
    push ds
    pop es
    xor bx,bx               ; sum |ref - lagged| / 2 -> dx:bx
    xor dx,dx
    mov si,SMB
    mov cx,128
.s: mov ax,[si]
    sar ax,1
    mov di,[si+LVBUF-SMB]
    sar di,1
    sub ax,di
    jns .a
    neg ax
.a: add bx,ax
    adc dx,0
    inc si
    inc si
    loop .s
    cmp byte [SMPS],0
    jnz .p2
    cmp dx,[SMD0+2]         ; pass 1: the deepest
    jb .b1
    ja .t
    cmp bx,[SMD0]
    jae .t
.b1: mov [SMD0],bx
    mov [SMD0+2],dx
    jmp .t
.p2: mov ax,[SMD1]          ; pass 2: the first lag t - 1 at a dip (not above t - 2 or t) within 1/4 of the deepest
    mov cx,[SMD1+2]
    cmp cx,dx
    ja .nx
    jb .c2
    cmp ax,bx
    ja .nx
.c2: cmp cx,[SMD2+2]
    ja .nx
    jb .c3
    cmp ax,[SMD2]
    ja .nx
.c3: push ax
    push cx
    mov ax,[SMD0]           ; deepest x 5 / 4
    mov cx,[SMD0+2]
    mov si,ax
    mov di,cx
    shr di,1
    rcr si,1
    shr di,1
    rcr si,1
    add ax,si
    adc cx,di
    pop di
    pop si
    cmp di,cx
    ja .nx
    jb .fd
    cmp si,ax
    ja .nx
.fd: dec word [SMT]         ; found: t - 1, refined between its neighbours (a parabola), the sums / 512
    mov cl,9
.sh: shr word [SMD2+2],1
    rcr word [SMD2],1
    shr word [SMD1+2],1
    rcr word [SMD1],1
    shr dx,1
    rcr bx,1
    dec cl
    jnz .sh
    mov ax,[SMD2]           ; a = D(t - 2), b = D(t - 1), c = D(t): offset = (a - c) / (2 (a - 2b + c) + 1)
    sub ax,bx
    mov cx,[SMD2]
    add cx,bx
    sub cx,[SMD1]
    sub cx,[SMD1]
    shl cx,1
    inc cx
    xchg ax,dx              ; (a - c) x 65536
    xor ax,ax
    idiv cx
    mov [SMP],ax
    mov bx,[SMT]
    or ax,ax
    jns .ok
    dec bx
.ok: mov [SMP+2],bx
    clc
    ret
.nx: mov ax,[SMD1]          ; slide: t - 2 <- t - 1 <- t
    mov [SMD2],ax
    mov ax,[SMD1+2]
    mov [SMD2+2],ax
    mov [SMD1],bx
    mov [SMD1+2],dx
    jmp .t
.pe: cmp byte [SMPS],0
    jnz .no
    mov ax,[SMD0]           ; the deepest at least half the signal: not a repeating wave (or silence)
    mov dx,[SMD0+2]
    sub ax,[SME]
    sbb dx,[SME+2]
    jnc .no
    inc byte [SMPS]
    jmp .ps
.no: stc
    ret

%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error SAMPLE reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x403A
    times 0x400-($-$$) db 0x5a
