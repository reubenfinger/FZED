; ---------- PERF38G (PERF38L loop / reload fixes): preset waves written by PERF, and FZ calls on a big stack (code at B900h-BBFFh) ----------
; RH16: preset waves removed (CC111 / CC9 do nothing now); was: CC111 picks one of 8 bands (v / 8: 0 off, 1-7 waves), CC9 below 64 arms, 120-127 loads it once.
; PERF writes 1800 words (11 cycles, 220 Hz at 36k) at the edit voice's start, sets loop 0 over them as both the
; sustain and the end loop, original key 57 (A), keys 21-93, rate 36k, then takes the voice as its new baseline
; (as at start: snapshots, no INIT). No FZ synthesis calls. The rest of the sample stays after the loop end.
; Refused with capture on or in bank mode (here), then (in the overlay, after live FX are released) with chop slices,
; while recording, if a new voice can't be allocated, or if the voice is under 1808 words.
; FZED: the generator (WVLOAD, the waves, SIN) is in the wave overlay, disk sector 50 (fx/ov6.asm).
WSEL equ 0xD2E0             ; (free RAM D2D0h-D3FFh)
WARM equ 0xD2E1
WPH equ 0xD2E4              ; dword
WST equ 0xD2E8              ; dword
SWSP equ 0xD2EC
SWBX equ 0xD2EE
WTV equ 0xD2D6              ; PERF38K: voice the wave goes into
WNEW equ 0xD2D8             ; PERF38K: 1 = it was empty and has just been allocated

L6004X:             ; FZ call: with live FX off, run it on the 2 KB KSB area (FZ calls can need over 1 KB)
    pop word [0x55f6]
    cmp byte [LVON],0
    jnz .p
    cmp byte [CAPON],0      ; PERF38M: capture mode overlay occupies the KSB area
    jnz .p
    cmp sp,0xec00           ; only from PERF's own stack
    jb .p
    mov [SWSP],sp
    mov [SWBX],bx
    mov bx,sp
    mov sp,0xdbfe
    push word [bx+14]       ; the call number and up to 7 arguments
    push word [bx+12]
    push word [bx+10]
    push word [bx+8]
    push word [bx+6]
    push word [bx+4]
    push word [bx+2]
    push word [bx]
    mov bx,[SWBX]
    int3
    mov sp,[SWSP]
    push word [0x55f6]
    ret
.p: int3
    push word [0x55f6]
    ret

; ---------- RH16: the loop window stepping down without a click. A step down puts the loop's new end below where a
; playing note is; the FZ then jumps it straight back to the loop start, mid-cycle (a click on every step down; SMOOTH
; tables step about 200 times a second). So LOOPWIN makes a step down in two: first the new start with the old end
; (every note plays on to it and wraps into the lower frame: seamless), then, once no playing generator is in the
; frame being dropped, the new end. Where each generator is comes from the GAA's current-address readback (command
; 80xx, as the ROM's own CUE service at F000:1FE0 reads it). At most one cycle's wait, and never more than WDWAIT's
; count of looks (about 40 ms): then the end goes in anyway.
; RH17: the playing notes get the loop from WRITEL's LLOOP (GAA restart / trigger), sent after LOOPWIN, not from the
; voice: RH16 only waited in the voice, so the notes still got the new end at once. WDWAIT now sends them the first
; step (WRLIVE) before it looks, and WRITEL sends the new end as before.
; (WDDN, the test for a step down, is beside LOOPWIN in fx/matrixz.asm, for room)
WDWAIT:             ; LOOPWIN, a step down: dx:ax = the new end (start already in LBUF, end still the old one)
    pusha
    mov bp,sp
    call SLIDEALL           ; the new start, the old end
    push bp
    call WRLIVE             ; RH17: and to the playing notes now (the GAA's loop restart / trigger: WRITEL's LLOOP)
    pop bp
    mov si,600
.p: dec si
    jz .r
    mov di,0x5420           ; the FZ's 8 generator blocks, 3Ah bytes each (first byte FFh: idle)
    mov bl,1
.n: cmp byte [di],0xff
    jz .nx
    call GENAD
    sub cx,[bp+14]
    sbb dx,[bp+10]
    jnz .nx
    cmp cx,[LWL]
    jb .p                   ; in the frame being dropped: look again
.nx: add di,0x3a
    shl bl,1
    jnz .n
.r: popa
    ret
GENAD:              ; bl = one generator's bit -> dx:cx = its current address (GAA 80xx)
    in al,0xe2              ; PCM and timer interrupts held off, as the ROM does
    push ax
    or al,5
    out 0xe2,al
    call .rd
    xor ax,ax
    out 0,ax
    out 2,ax
    out 4,ax
    mov ah,0x80
    mov al,bl
    out 6,ax
    call .rd
    in ax,4
    and ax,0x1f
    xchg dx,ax
    in ax,2
    xchg cx,ax
    pop ax
    out 0xe2,al
    ret
.rd: in al,0x1a             ; GAA ready
    test al,1
    jz .rd
    ret

; FZED (live FX review set 2): fully wet loops for rectifier, decimator and echo / comb, here in the space the
; wave overlay freed
FXLXW:              ; rectifier, fully wet
.l: mov ax,[es:si]
    or ax,ax
    jns .p
    imul word [RCK]
    shl ax,1
    rcl dx,1
    mov ax,dx
.p: sub ax,[RCDC]
    jno .m
    mov ax,0x8000
.m: mov [es:si],ax
    add si,2
    loop .l
    ret
FXLDW:              ; decimator, fully wet: block place and held word in registers
    mov dx,[FXPOS]
    mov bx,[DCN]
    mov ax,[FXHELD]
.l: or dx,dx
    jnz .h
    mov ax,[es:si]
.h: mov [es:si],ax
    inc dx
    cmp dx,bx
    jb .n
    xor dx,dx
.n: add si,2
    loop .l
    mov [FXPOS],dx
    mov [FXHELD],ax
    ret
FXLEW:              ; echo / comb, fully wet
    mov di,DBUF
    mov bx,[EG]
.l: mov ax,[di]
    imul bx
    shl ax,1
    rcl dx,1
    mov ax,[es:si]
    add dx,ax
    jno .m
    mov dx,0x7fff
    or ax,ax
    jns .m
    mov dx,0x8000
.m: mov [es:si],dx
    inc si
    inc si
    add di,2
    loop .l
    ret
NEWVOICE:           ; CC16: choose the first empty voice after an armed rising edge
                    ; FZ Voice Edit selector at ROM 0x787B-0x7892 sets evn/ev/segment at E02/E04/E06.
    cmp byte [BKON],0
    jnz .done
    cmp al,64
    jae .high
    mov byte [ADDV],0
.done: stc
    ret
.high: cmp al,120
    jb .done
    cmp byte [ADDV],0
    jnz .done
    mov byte [ADDV],1
    cmp byte [CAPON],0
    jnz .busy
    mov al,[RST]
    or al,al
    jz .scan0
    cmp al,3                ; PERF39D: 4 = DONE (a finished recording) is not busy
    jbe .busy
.scan0: push word NVSCAN     ; FZED41C: the scan and the switch are in tools overlay 3 (sector 47), beside COPYV
    push word 0x402F
    jmp OVCALL
.busy: mov bx,S_RS
    jmp NMSG
S_MRV: db 'REVERSE',0          ; FZED: play mode name (kept here for room)
