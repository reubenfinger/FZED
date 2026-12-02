; ---------- WTCOM (RH14): disk sector 60 (RH24; 58 before) (signature 403Ch), the back end that WAVETABLE (module 3), WAVETABLE 2
; (module 4) and ADDITIVE (module 5) share, loaded through OVCALL once their frames are written. Not an EXT module of
; its own (its build stamp is 0: FZED 19 module 7 shows BAD MODULE).
;
; Every setting is worked out again here from the controls (WCPAR), as the modules work them out, so nothing has to
; be handed over between the overlays but WST / WTV / WNEW (free RAM):
;   FRAMES (CC114; ADDITIVE sets it from FZED 32): 7 bands (value x 7 / 128): 8, 16, 32, 64 frames, then SMOOTH
;     129 / 257 / 513: 33 key frames made by the module, every 4th / 8th / 16th frame, and the frames between them
;     crossfaded here (WCFIL), so the window and glide move through many small steps.
;   LENGTH (CC115, 5 bands of 26) and RATE (FZED 37, resident WTRT, 0-3: 36k, 18k, 9k, 4.5k): the frame holds one
;     cycle of A4 ... A0 at that rate, so each rate down halves the words: WCLT[band - rate + 3]
;     (1309 655 327 164 82 41 20 10); the original key is the band's (A4 69 ... A0 21) at every rate, the voice's rate
;     is RATE, and its pitch word takes the rounding of the length out (WCPC, 1/256 semitone).
    dw 0x403C
    db 0, 0
    dw 0, 0, 0, 0           ; (no build stamp: not a module)
    db 'WTCOM',0
    times 0x20-($-$$) db 0
    jmp near WCBACK         ; D420h: WAVETABLE / WAVETABLE 2 (ADDITIVE's first pass too): the voice, TABLE READY
    jmp near WCFILL         ; D423h: ADDITIVE, after its key frames: the frames between them, ADDITIVE OK

WCKN equ 0xD2E2             ; free RAM (D2E2h-D2E3h, D2DEh-D2DFh): the key frames and their spacing, for ADDITIVE,
WCKS equ 0xD2DE             ; which writes its key frames after WCBACK has set the voice up
WCLIB equ 0xD2E0            ; RH20: A5h = LIBRARY's table (fx/ext8.asm): SMOOTH's key frames are its 64 source frames
WCN: dw 0                   ; frames
WCSH: db 0                  ; SMOOTH: log2 of the key frames' spacing (0: every frame made by the module)
WCS: dw 0                   ; the spacing
WCL: dw 0                   ; words a frame
WCB: db 0                   ; LENGTH band 0-4
WCI: db 0                   ; length index into WCLT / WCPC (band - rate + 3)
WCTOT: dd 0                 ; words, the 8 guard words included
WCG: dw 0                   ; gaps left
WCA: dw 0                   ; the key frame before this gap
WCJ: dw 0                   ; frame within the gap (1 .. spacing - 1)
WCW: dw 0                   ; word within the frame
WCC: dw 0                   ; words in this chunk
WCLT: dw 10,20,41,82,164,327,655,1309
WCPC: dw -100,-100,10,10,10,-4,3,0
WCKY: db 69,57,45,33,21
S_WCA: db 'ADDITIVE OK',0

WCPAR:              ; the table's settings: al = FRAMES (raw), ah = LENGTH (raw), and WTRT
    push ax
    mov ah,7
    mul ah
    shl ax,1                ; ah = band 0-6
    mov cl,ah
    mov byte [WCSH],0
    mov ax,8
    cmp cl,4
    jb .f
    sub cl,2                ; SMOOTH: spacing 4, 8, 16 (log2 2-4), 32 gaps
    mov ax,32
    cmp byte [WCLIB],0xA5   ; RH20: LIBRARY: spacing 2, 4, 8, 64 gaps (its 64 source frames, all key frames)
    jnz .s
    dec cl
    add ax,ax
.s: mov [WCSH],cl
    mov bx,ax               ; (gaps: the key frames are one more)
.f: shl ax,cl               ; (8 << band; SMOOTH: 32 x spacing, LIBRARY 64 x spacing)
    mov dx,ax               ; key frames: every frame
    cmp byte [WCSH],0
    jz .n
    inc ax                  ; (SMOOTH: the last key frame: gaps x spacing + 1)
    lea dx,[bx+1]
.n: mov [WCN],ax
    mov [WCKN],dx
    mov ax,1
    mov cl,[WCSH]
    shl ax,cl
    mov [WCS],ax
    mov [WCKS],ax
    pop ax
    mov al,ah
    aam 26
    mov [WCB],ah
    mov al,ah
    sub al,[WTRT]
    add al,3
    mov [WCI],al
    mov bl,al
    xor bh,bh
    shl bx,1
    mov ax,[bx+WCLT]
    mov [WCL],ax
    mul word [WCN]
    add ax,8
    adc dx,0
    mov [WCTOT],ax
    mov [WCTOT+2],dx
    ret

WCFILL:             ; ADDITIVE: its key frames are made (FZED 32 FRAMES, 327 words at 36k): each scaled to the same
    mov al,[ADP+2]          ; peak, the frames between them, then its message
    mov ah,52
    call WCPAR
    call WCNRM
    call WCFIL
    mov bx,S_WCA
    jmp NMSG

WCBACK:             ; the frames are written: the frames between key frames, the voice set up to play the table
    mov al,[FXDF]
    mov ah,[FXIN]
    call WCPAR
    mov si,[WTV]
    cmp byte [si+0xb0],0xff ; ADDITIVE's first pass (it writes the key frames again, then WCFILL)
    jz .v
    call WCFIL
.v: mov si,[WTV]            ; the voice: loop 0 = frame 1, sustain / end loop 0, play range = the frames
    xor bx,bx
    mov [si+0x12],bx
    mov [si+0x54],bx
    mov ax,[WST]
    mov cx,[WST+2]
    mov dx,[si+0xa]
    and dx,0xffe0
    or dx,cx
    mov [si+8],ax
    mov [si+0xa],dx
    mov [si+0x14],ax
    mov [si+0x16],cx
    add ax,[WCL]
    adc cx,0
    mov [si+0x34],ax        ; loop end = start + one frame (no next / jump flags)
    mov [si+0x36],cx
    mov ax,[WCTOT]
    mov dx,[WCTOT+2]
    add ax,[WST]            ; RH11: play end = the table's end, its 8 guard words included: a loop ending exactly on
    adc dx,[WST+2]          ; the play end stopped the note on the FZ (the last frame at Window Position 127)
    mov cx,[si+0xe]
    and cx,0xffe0
    or dx,cx
    mov [si+0xc],ax
    mov [si+0xe],dx
    mov word [si+0x64],1022
    mov word [si+0xae],0x155d       ; highest key 93, lowest 21
    mov bl,[WCB]
    xor bh,bh
    mov al,[bx+WCKY]
    mov ah,[WTRT]
    mov [si+0xb0],ax                ; original key, rate
    mov bl,[WCI]
    shl bx,1
    mov ax,[bx+WCPC]
    mov [si+0x74],ax                ; pitch: the length's rounding (and nothing left from the voice before)
    cmp byte [BKON],0
    jnz .ms
    mov byte [CHPLAY],0     ; RH3: voice mode: after a chop the keys still played the chop's slices: let them go
    call VDIRECT            ; (as VOICE SELECT does), so the keys play the new table
    cmp byte [WNEW],0
    jz .od
    call AFTER
    jmp short .ms
.od: inc byte [RETN]       ; (RETN is 0 here: 1 keeps the sound)
    call PSETUP
    dec byte [RETN]
.ms: mov bl,[ACTIVE]        ; Window Snap: whole frames (this voice)
    xor bh,bh
    mov byte [bx+LWSNAP],127
    and byte [STSU],0x7f    ; Stretch: off (its loops were replaced), set to the frames
    mov al,[STN]            ; segments N = 2 + raw x 14 / 256
    mov ah,14
    mul ah
    mov cl,ah
    add cl,2
    mov al,cl
    dec al
    test al,cl
    jz .sn                  ; 2, 4 or 8 (a power of two)
    mov byte [STN],127
    mov cl,8
.sn: mov ax,128             ; Grain = 128 x N / frames - 1 (at least 0)
    mul cl
    xor dx,dx
    div word [WCN]
    or ax,ax
    jz .g0
    dec ax
.g0: mov [STG],al
    mov byte [STX],0        ; crossfade 0
    mov byte [STZ],0        ; snap off
    push word UNFIX         ; RH25: SMPCUT (sector 61, room) puts unison's layers on the table's keys, then TABLE READY
    push word 0x403D
    jmp OVCALL

WCFIL:              ; SMOOTH: frame A + j of each gap = (key A x (S - j) + key A + S x j) / S, in chunks of 64 words
    cmp byte [WCSH],0
    jz .r
    mov ax,[WCN]
    dec ax
    mov cl,[WCSH]
    shr ax,cl
    mov [WCG],ax            ; gaps
    mov word [WCA],0
.g: cmp word [WCG],0
    jz .r
    mov word [WCJ],1
.j: mov ax,[WCJ]
    cmp ax,[WCS]
    jae .ng
    mov word [WCW],0
.w: mov cx,[WCL]
    sub cx,[WCW]
    jz .nj
    cmp cx,64
    jbe .c
    mov cx,64
.c: mov [WCC],cx
    mov ax,[WCA]            ; the key after the gap -> LVBUF + 128
    add ax,[WCS]
    call WCAD
    mov cx,[WCC]
    mov di,LVBUF+128
    call LVRDX
    push ds
    pop es
    mov ax,[WCA]            ; the key before it -> LVBUF
    call WCAD
    mov cx,[WCC]
    call LVRD
    push ds
    pop es
    mov si,LVBUF
    mov cx,[WCC]
.b: push cx
    mov ax,[WCS]
    sub ax,[WCJ]
    imul word [si]          ; before x (S - j)
    mov bx,ax
    mov di,dx
    mov ax,[si+128]
    imul word [WCJ]         ; + after x j
    add ax,bx
    adc dx,di
    mov cl,[WCSH]
.sh: sar dx,1               ; / S
    rcr ax,1
    dec cl
    jnz .sh
    mov [si],ax
    inc si
    inc si
    pop cx
    loop .b
    mov ax,[WCA]
    add ax,[WCJ]
    call WCAD
    mov cx,[WCC]
    call LVWR
    push ds
    pop es
    mov ax,[WCC]
    add [WCW],ax
    jmp .w
.nj: inc word [WCJ]
    jmp .j
.ng: mov ax,[WCS]
    add [WCA],ax
    dec word [WCG]
    jmp .g
.r: ret

WCNRM:              ; ADDITIVE: every key frame (frame A = k x spacing) x 30000 / its peak, in chunks of 64 words
    mov word [WCA],0
.k: mov ax,[WCA]
    cmp ax,[WCN]
    jae .r
    mov word [WCPK],1
    mov byte [WCPS],0
.p: mov word [WCW],0
.w: mov cx,[WCL]
    sub cx,[WCW]
    jz .np
    cmp cx,64
    jbe .c
    mov cx,64
.c: mov [WCC],cx
    mov ax,[WCA]
    call WCAD
    mov cx,[WCC]
    call LVRD
    push ds
    pop es
    mov si,LVBUF
    mov cx,[WCC]
    cmp byte [WCPS],0
    jnz .s
.m: lodsw                   ; pass 1: the peak
    cwd
    xor ax,dx
    sub ax,dx
    cmp ax,[WCPK]
    jbe .m1
    mov [WCPK],ax
.m1: loop .m
    jmp short .nw
.s: mov ax,[si]             ; pass 2: scaled, written back
    mov bx,30000
    imul bx
    idiv word [WCPK]
    mov [si],ax
    inc si
    inc si
    loop .s
    mov ax,[WCA]
    call WCAD
    mov cx,[WCC]
    call LVWR
    push ds
    pop es
.nw: mov ax,[WCC]
    add [WCW],ax
    jmp .w
.np: xor byte [WCPS],1
    jnz .p
    mov ax,[WCS]
    add [WCA],ax
    jmp .k
.r: ret
WCPK equ 0xD2E6             ; (free RAM: the preset waves' WPH before RH16; RH20: here for room)
WCPS equ 0xD2E1             ; (free RAM: WARM before RH16)

WCAD:               ; ax = frame -> dx:ax = WST + frame x WCL + WCW
    mul word [WCL]
    add ax,[WCW]
    adc dx,0
    add ax,[WST]
    adc dx,[WST+2]
    ret

%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error WTCOM reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x403C
    times 0x400-($-$$) db 0x5a
