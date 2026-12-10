; ---------- RH44: the sequencer engine, in two parts that stay while it runs: this one, disk sector 76 at D400h
; (signature 404Ch at D400h and D7BEh: the clock, the step, the notes), and sector 77 at BE00h (fx/ov29.asm, 404Dh at
; BE00h and C1BEh: the modes, the held notes, the scales) in THT, the live FX curve's room (free with live FX off;
; marked to be built again; a render, the LIBRARY and the editor's System Exclusive use it too: read again after).
; SQTICK (fx/seq.asm) loads this part (OVCALL) and runs it every main loop pass; it reads the other.
; Clock: MIDI clock (24 a beat, PCNT) once one has come (MIDI Start: the next clock is step 1); before that its own
; tempo (TEMPO 61-187 BPM; 0 waits for a MIDI clock); turning TEMPO goes back to it until a clock comes again.
; A step: the mode gives a rest, or a degree d of R and a flip bit. A degree is a note: with notes held on SEQ IN, of
; those (sorted, their octaves above), else of SCALE from the voice's original key. OUTPUT (bit 5) CUE: the degree is a
; place in the sample (bend, the CUE play mode's scrub: d / R of the way; the voice is put in CUE play mode), the note
; the first degree's; (bit 6) REVERSE: steps with the flip bit play the voice reversed. Notes go to the FZ as MIDI
; received on its basic channel (FZ call 33h), one at a time; GATE sets how long.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
    dw 0x404C
SQRUN:
    mov ax,0x404D           ; the other part (sector 77) in THT, or read now
    cmp [0xbe00],ax
    jnz .l2
    cmp [0xc1be],ax
    jz .in
.l2: cmp byte [SXON],0       ; (a System Exclusive message is coming into THT: wait for its end)
    jnz .sk
    push word 0
    push word 0xbe00
    push word 77
    APIC 0xbf,6
    mov byte [CVAL],0       ; (THT is the sequencer's: the curve and ring tables are built again when next needed)
    mov byte [RSHC],0
    mov ax,0x404D
    cmp [0xbe00],ax
    jnz .bad
    cmp [0xc1be],ax
    jz .in
.bad: stc                   ; not there (no FZED disk): SQTICK stops the sequencer
    ret
.sk: clc
    ret
.in: call SQMODS            ; RH45c: SEQ MOD A / B (fx/seqmod.asm)
    test byte [SQP+16],64   ; RH45c: SEQ OUT: the Pattern sources carry the last step's place
    jz .i2
    mov al,[QV]
    mov [PV],al
    mov byte [PATS],127     ; (Pattern Smooth at its top, so the pattern itself barely moves it before the matrix reads)
.i2: cmp byte [SQLM],0
    jnz .go
    call SQINIT
.go: cmp byte [QHP],0        ; RH44d: a step waiting (HUMAN TIME) plays when its time comes
    jz .g0
    mov ax,[0x40a]
    sub ax,[QHT]
    cmp ax,[QHD]
    jb .g0
    call SQHF
.g0: mov ax,[0x40a]         ; dx = the time since the last pass (at most 8000h: after a long disk read, no burst)
    mov dx,ax
    xchg dx,[SQLT]
    sub ax,dx
    cmp ax,0x8000
    jb .d
    mov ax,0x8000
.d: xchg ax,dx
    xor cx,cx               ; cx = clock ticks this pass
    mov ax,[PCNT]
    mov bx,[SQPC]
    cmp ax,bx
    jz .nc
    mov [SQPC],ax
    inc ax
    jz .sta                 ; PCNT FFFFh: MIDI Start (step 1 on the first clock)
    dec ax
    sub ax,bx
    jnc .c2
    inc bx                  ; (the first clock after Start: 1 tick)
    jz .c2
    add ax,768              ; PCNT went round
.c2: xchg ax,cx
    jmp short .ex
.sta: call SQRST
.ex: mov byte [SQEXT],1
    mov word [SQAGE],0
    jmp short .tk
.nc: cmp byte [SQEXT],0
    jz .own
    add [SQAGE],dx
    jnc .a
    mov word [SQAGE],0xffff
.a: cmp word [SQAGE],40000  ; MIDI clock stopped (0.4 s): the note sounding stops
    jb .tk
    call SQNOFF
    xor cx,cx
    jmp short .tk
.own: mov bl,[SQP+2]
    or bl,bl
    jz .tk                  ; TEMPO 0: MIDI clock only
    add bl,60
    xor bh,bh
    push dx
    mov dx,3                ; a clock tick = 259200 / BPM units of 40Ah (3,240 ticks of 20h a second, 24 a beat)
    mov ax,0xf480
    div bx
    pop dx
    add dx,[SQACC]
.ow: cmp dx,ax
    jb .ow2
    sub dx,ax
    inc cx
    jmp short .ow
.ow2: mov [SQACC],dx
.tk: test byte [SQP+9],32   ; RH44b: SEQ IN START/STOP: plays only from a MIDI Start / Continue to the next Stop
    jz .t1
    mov al,[SQXP]
    sub al,0xfa
    cmp al,2
    jb .t1
    mov byte [QHP],0        ; (RH44d: and a step waiting is dropped)
    call SQNOFF
    xor cx,cx
.t1: jcxz .z
    cmp byte [SQSN],0xff    ; the note sounding: its gate counts down (TIE: 7FFFh, past any step)
    jz .st
    sub [SQOFC],cx
    jg .st
    push cx
    call SQNOFF
    pop cx
.st: call SQDIV
    add cx,[SQTA]
    sub cx,ax
    jb .sv
    cmp cx,ax
    jb .s1
    xor cx,cx               ; (more than a step behind: one step now, the rest dropped)
.s1: mov [SQTA],cx
    cmp byte [SQP+13],0     ; RH44d: HUMAN TIME: the step waits a random time (the one before it played first)
    jz .s2
    call SQHF
    call RAND
    mul byte [SQP+13]
    mov al,ah
    xor ah,ah
    shl ax,5                ; (0 .. amount - 1) x 20h: 0.31 ms each
    mov [QHD],ax
    mov ax,[0x40a]
    mov [QHT],ax
    mov byte [QHP],1
    jmp short .z
.s2: call SQSTEP
    jmp SQLCD
.sv: add cx,ax
    mov [SQTA],cx
.z: mov ax,[0x40a]          ; no step: the paced LCD waits, unless no step came for 0.32 s (stopped, slow rates)
    mov dx,ax
    sub dx,[QLS]
    js .old
    mov [LCDT],ax
    clc
    ret
.old: sub ax,0x8000         ; (kept 8000h old, so it never comes round to new)
    mov [QLS],ax
    clc
    ret

SQLCD:              ; RH44b: a paced LCD line (a CC's echo, an FX value) may be written now, just after the step (at most
    mov ax,[0x40a]          ; one each 60 ms still), but not between steps, where the time it takes held up the next step
    mov [QLS],ax
    mov dx,ax
    sub dx,[QLW]
    cmp dx,LCDINT
    jb .h
    mov [QLW],ax
    sub ax,LCDINT
.h: mov [LCDT],ax
    clc
    ret

SQINIT:             ; a mode chosen: clock from now, the mode's name; TURING a random register (kept through stop / start)
    mov byte [SQLM],1
    mov byte [QHP],0        ; RH44d: no step waiting
    mov ax,[0x40a]
    mov [SQLT],ax
    mov ax,[PCNT]
    mov [SQPC],ax
    xor ax,ax
    mov [SQEXT],al
    mov [SQACC],ax
    cmp [SQTR],ax
    jnz .t
    call RAND
    mov ah,al
    call RAND
    or al,1
    mov [SQTR],ax
.t: call SQNAME             ; the mode's name (the other part)
SQRST:              ; to the pattern's start; the next clock tick is a step
    xor ax,ax
    mov [SQWC],al
    mov [SQAI],al
    call SQDIV
    dec ax
    mov [SQTA],ax
    ret

SQDIV:              ; ax = clock ticks a step (RATE x 13 / 128: 13 rates)
    mov al,[SQP+1]
    mov ah,13
    mul ah
    shl ax,1
    mov bl,ah
    xor bh,bh
    shl bx,1
    mov ax,[cs:bx+SQRT]
    ret
SQLEN: mov cl,[SQP+5]       ; cl = 1 + LENGTH / 8
    jmp short SQ8
SQR: mov cl,[SQP+8]         ; cl = 1 + RANGE / 8
SQ8: shr cl,3
    inc cl
    ret

SQNOFF:             ; the note sounding off (the bend is left: a CUE note plays its release where it is)
    mov al,0xff
    xchg al,[SQSN]
    cmp al,0xff
    jz .r
    mov ah,0x80
    xor cl,cl
    jmp SQMSG
.r: ret

SQSTEP:             ; a step: the mode's degree (or a rest), then the note
    cmp byte [SQP+3],127
    jae .t
    call SQNOFF             ; (TIE: the old note stops after the new one starts)
.t: call SQLIST
    call SQMODE
    jnc .pl
    jmp SQNOFF              ; a rest
.pl: mov [QD],al
    mov [QR],cl
    xor ah,ah               ; RH45c: QV = d / R x 128, the step's place (CUE's bend, SEQ OUT)
    shl ax,7
    div cl
    mov [QV],al
    test byte [SQP+10],0x60
    jz .nt
    call L61DB              ; CUE and / or REVERSE: the voice's play mode for this step
    mov al,[SQP+10]
    mov dx,[ORIG]
    test al,0x20
    jz .f
    mov dx,0x2014           ; CUE
.f: test al,0x40
    jz .w
    test byte [QF],1
    jz .w
    mov dx,0x101d           ; REVERSE, on the steps with the flip bit
.w: mov [si+0x10],dx
    test al,0x20
    jz .nt
    mov cl,[QV]             ; CUE: d / R of the way through the sample (bend 0-127), the note the first degree's
    mov ax,0xe000
    call SQMSG
    mov byte [QD],0
.nt: mov al,[QD]
    call SQPITCH
    mov [QN],al
    mov cl,[SQP+11]
    or cl,cl
    jnz .v
    mov cl,[SQLV]
.v: call SQHV               ; RH44d: HUMAN VEL
    mov ah,[SQSN]
    mov [QO],ah
    cmp ah,al
    jnz .on
    cmp byte [SQP+3],127    ; TIE on the same note: it carries on
    jae .gt
.on: mov ah,0x90
    call SQMSG
    mov al,[QN]
    mov [SQSN],al
    mov al,[QO]
    cmp al,0xff
    jz .gt
    cmp al,[QN]
    jz .gt
    mov ah,0x80             ; TIE: the old note off now
    xor cl,cl
    call SQMSG
.gt: mov dx,0x7fff
    mov cl,[SQP+3]
    cmp cl,127
    jae .g2
    inc cl
    xor ch,ch
    call SQDIV
    mul cx                  ; (step x (GATE + 1)) / 128, at least 1 tick
    shl ax,1
    rcl dx,1
    mov al,ah
    mov ah,dl
    or ax,ax
    jnz .g1
    inc ax
.g1: xchg ax,dx
.g2: mov [SQOFC],dx
    ret

SQRT: dw 2,3,4,6,8,12,16,24,32,48,96,192,384     ; RATE: 1/32T .. 4 bars, in MIDI clocks
QD: db 0                    ; the step's degree, of QR; its flip bit (bit 0)
QR: db 0
QF: db 0
QN: db 0                    ; the note to play, the note sounding before it
QO: db 0
QNN: db 0                   ; notes in SQL
QRT: db 0                   ; the scale's root
QV: db 0                    ; RH45c: the last step's place, 0-127
QLS: dw 0                   ; RH44b: 40Ah at the last step
QLW: dw 0                   ; RH44b: 40Ah when the LCD was last let write after a step
QHP: db 0                   ; RH44d: 1 = a step is waiting (HUMAN TIME): QHT when it was due, QHD how long it waits
QHT: dw 0
QHD: dw 0
SQL: times 8 db 0           ; the held notes, sorted

; RH44c: LOOP TIME's display lives here, in the sequencer's first part (was the CHOP slices overlay, sector 72): with
; the sequencer running it is in D400h already, so a look reads nothing from the disk and does not push the engine out.
LPSHOW:             ; RH42: FZED 48 LOOP TIME: 'L012.3 C004.5 MS': the main loop's longest pass and the longest wait of
    mov ax,[LPMX]           ; a MIDI clock byte (ms, since the last look; fx/sched.asm), then both start again
    mov di,S_LPT+1
    call .t
    mov ax,[SCHLM]
    mov di,S_LPT+9
    call .t
    xor ax,ax
    mov [LPMX],ax
    mov [SCHLM],ax
    mov bx,S_LPT
    call NMSG
    mov word [SCHCI],0xffff ; RH44c: this look is not measured: its own pass (the line written) and a clock byte
    jmp LPRST               ; waiting meanwhile are left out of the next look
.t: mov cx,99               ; [40Ah] units (20h a tick of 0.3086 ms) -> 0.1 ms: x 99 / 1024
    mul cx
    mov al,ah
    mov ah,dl
    shr ax,1
    shr ax,1
    cmp ax,9999
    jbe .k
    mov ax,9999
.k: xor dx,dx
    mov bx,10
    div bx                  ; ax = whole ms, dx = tenths
    add dl,'0'
    mov [di+4],dl
    xor dx,dx
    add di,2
    mov cx,3
    jmp DECN
S_LPT: db 'L000.0  C000.0MS',0

%if ($-$$) > 0x3A0
%error the first part of the sequencer reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404C
    times 0x400-($-$$) db 0x5a
