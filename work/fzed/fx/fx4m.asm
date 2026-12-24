; ---------- PERF38G (PERF38L loop / reload fixes): preset waves written by PERF, and FZ calls on a big stack (code at B900h-BBFFh) ----------
; RH16: preset waves removed (CC111 / CC9 do nothing now); was: CC111 picks one of 8 bands (v / 8: 0 off, 1-7 waves), CC9 below 64 arms, 120-127 loads it once.
; PERF writes 1800 words (11 cycles, 220 Hz at 36k) at the edit voice's start, sets loop 0 over them as both the
; sustain and the end loop, original key 57 (A), keys 21-93, rate 36k, then takes the voice as its new baseline
; (as at start: snapshots, no INIT). No FZ synthesis calls. The rest of the sample stays after the loop end.
; Refused with capture on or in bank mode (here), then (in the overlay, after live FX are released) with chop slices,
; while recording, if a new voice can't be allocated, or if the voice is under 1808 words.
; FZED: the generator (WVLOAD, the waves, SIN) was in the wave overlay, disk sector 50 (RH16: the preset waves went;
; RH46i: sector 50 is free).
; (free RAM D2D0h-D3FFh; RH20: D2E0h WCLIB, D2E1h WCPS, D2E6h WCPK: fx/ext7.asm)
WST equ 0xD2E8              ; dword
SWSP equ 0xD2EC
SWBX equ 0xD2EE
SWCX equ 0xD2E4             ; RH18 (was WPH, the preset waves' phase)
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
    mov [SWCX],cx
    mov bx,sp
    mov sp,0xdbfe
    mov cx,8
    add bx,16
.a: dec bx                  ; the call number and up to 7 arguments
    dec bx
    push word [bx]
    loop .a
    mov cx,[SWCX]
    mov bx,[SWBX]
    int3
    mov sp,[SWSP]
    jmp short .q
.p: int3
.q: push word [0x55f6]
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
; RH18: and each note of this voice gets the new end itself (GA2 41xx, the loop trigger), as soon as WDWAIT sees it in the
; first half of the new frame: RH17 waited for all of them at once and left the new end to WRITEL, too late for chords and
; high notes. WRITEL's later LLOOP sends the same values again.
; (WDDN, the test for a step down, is beside LOOPWIN in fx/matrixz.asm, for room)
WDWAIT:             ; LOOPWIN, a step down: dx:ax = the new end (start already in LBUF, end still the old one)
    pusha
    mov bp,sp
    call SLIDEALL           ; the new start, the old end
    call WRLIVE             ; RH17: and to the playing notes now (the GAA's loop restart / trigger: WRITEL's LLOOP; keeps bp)
    push word 0             ; [bp-2]: the notes given the new end (RH18)
    push word 1500          ; [bp-4]: looks left
.p: dec word [bp-4]
    jz .r
    mov di,0x5420           ; the FZ's 8 generator blocks, 3Ah bytes each (first byte FFh: idle)
    mov bl,1                ; bl = this generator's bit, bh bit 0: one of this voice's still waits (cleared below)
.n: cmp byte [di],0xff
    jz .nx
    cmp [di+0xa],si         ; (this voice's notes only)
    jnz .nx
    test [bp-2],bl
    jnz .nx
    mov bh,1
    cli                     ; where it is: the GAA's current-address readback (80xx), interrupts held off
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
    sti
    sub cx,[bp+14]          ; - the new end
    sbb dx,[bp+10]
    mov ax,[LWL]
    add cx,ax               ; + L: from the new start
    adc dx,0
    jnz .nx
    shr ax,1
    cmp cx,ax
    jae .nx                 ; RH18: not yet in the first half of the new frame (it jumped there from the old end)
    or [bp-2],bl            ; it has: its new end now, before it gets there (GA2 41xx, the loop trigger)
    mov dl,bl
    mov dh,0x41
    mov cx,[bp+10]          ; (LOOPWIN passes the end without its flag bits)
    push bx
    mov bx,[bp+14]
    call GA2
    pop bx
.nx: add di,0x3a
    shl bl,1
    jnz .n
    shr bh,1                ; (and bh = 0 for the next look)
    jc .p
.r: pop ax
    pop ax
    popa
    ret
.rd: in al,0x1a             ; GAA ready
    test al,1
    jz .rd
    ret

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
    inc si
    inc si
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
    inc di
    inc di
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
    push word NVSCAN        ; FZED41C: the scan and the switch are in tools overlay 3 (sector 47), beside COPYV (RH18:
    push word 0x402F        ; the recording check too, for room; OVCALL refuses while capture mode runs)
    jmp OVCALL
S_MRV: db 'REVERSE',0          ; FZED: play mode name (kept here for room)
