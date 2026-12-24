; ---------- RH44: the sequencer, its always-loaded part. The engine (ARP, EUCLID, TURING, WOLFRAM; notes, CUE, REVERSE
; steps) is in two parts that stay while it runs: disk sector 76 in D400h (fx/ov28.asm) and sector 77 in THT (BE00h,
; RH46: one sector a mode, sectors 77 and 88-94, from fx/seqp2.mac). The main loop calls it every pass (SQTICK), loading it again after anything else used D400h (a render
; tool, MIDI RECEIVE). Live FX keep their buffers in D400h and capture mode its code, so they cannot run with it:
; choosing a mode turns live FX off; turning a live FX on, or capturing, stops the sequencer. Here: the 12 settings
; (FZED 52-63, set in fx/seqset.asm), the notes held on SEQ IN, the note sounding, the engine's state (kept through a
; reload), and the note-off.
SQP: db 0                   ; 52 MODE: 0-15 OFF, 16-31 ARP, 32-47 EUCLID, 48-63 TURING, 64-79 WOLFRAM, 80-95 STEP (RH46),
                            ; 96-127 WOLFRAM
    db 32                   ; 53 RATE: value x 13 / 128: 1/32T 1/32 1/16T 1/16 1/8T 1/8 1/4T 1/4 1/2T 1/2 1 2 4 bars
    db 60                   ; 54 TEMPO: 0 MIDI clock only, 1-127 = 61-187 BPM (until a MIDI clock comes)
    db 64                   ; 55 GATE: (v + 1) / 128 of the step; 127 TIE (legato)
    db 0                    ; 56 SHAPE: ARP order / EUCLID hits / TURING change / WOLFRAM rule
    db 127                  ; 57 LENGTH: steps 1-16 (EUCLID, TURING, WOLFRAM cells)
    db 0                    ; 58 ROTATE: EUCLID rotation / TURING density / WOLFRAM seed
    db 8                    ; 59 SCALE: 16 (value / 8): CHROMATIC, MAJOR ...
    db 0                    ; 60 RANGE: 1-16 notes of the scale (value / 8 + 1); ARP: 1-4 octaves (value / 32 + 1)
    db 15                   ; 61 SEQ IN: MIDI channel 1-16 (0-15); + 32 START/STOP (plays only from a MIDI Start /
                            ; Continue to the next Stop); + 64 LATCH
    db 0                    ; 62 OUTPUT: 0-31 NOTES, 32-63 CUE, 64-95 NOTES + REVERSE steps, 96-127 CUE + REVERSE steps
    db 0                    ; 63 VELOCITY: 0 as played (100 with nothing played), 1-127 fixed
    db 0                    ; 64 HUMAN VEL (RH44d): each note's velocity moved at random by up to +/- this
    db 0                    ; 65 HUMAN TIME (RH44d): each note late at random by up to this x 0.31 ms (127: 39 ms)
    db 0                    ; 66 SEQ MOD A (RH45c): value / 8 = the setting (1 RATE .. 13 HUMAN TIME; 0, 9 and 14-15 none)
    db 0                    ;    that follows FX MIX (CC117: its knob, and the matrix's FX MIX routes); 67 SEQ MOD B: FX
                            ;    PARAMETER's (CC94); 68 SEQ OUT: 64 up: the Pattern sources carry the step's place in its
    db 0                    ;    range (0-127) while the sequencer plays (set Pattern Smooth high for steps without slew)
    db 0                    ; 69 STEP REC (RH46): 64-127 records / edits STEP's sequence, below 64 plays
    db 64                   ; 70 STEP TYPE (RH46e): below 16 adds a rest, 112 up a tie (each time it gets there), between: notes
    db 127                  ; 71 STEP POSITION: the step 0-126 (shown, replaced next), 127 END (added after the last)
    db 64                   ; 72 STEP DELETE: below 16 deletes that step; 112 up held 3 s clears them all (fx/seqstep.inc)
    db 0                    ; 73 CLOCK (RH46c): 0-31 AUTO (its tempo until a MIDI clock comes, then the clock), 32-63 AUTO
                            ; + FALLBACK (its tempo again 0.4 s after the clock stops), 64-95 INTERNAL (MIDI clock, Start
                            ; and Stop ignored), 96-127 MIDI CLOCK ONLY
SQHN: db 0                  ; notes held (or latched) on SEQ IN, 0-8
SQPR: db 0                  ; keys down on SEQ IN (LATCH: a key after all are up starts a new chord)
SQHK: times 8 db 0          ; their keys, in the order played
SQLV: db 100                ; the last velocity played
SQSN: db 0xff               ; the note sounding (FFh none)
SQPN: db 0xff,0xff,0xff     ; RH46: STEP: the chord's other notes sounding (FFh none)
SQRF: db 0                  ; RH46: 1 while STEP records (0: the next recording is a new sequence)
SQXP: db 0                  ; RH44b: the last MIDI Start / Continue / Stop byte (FAh-FCh; 0 none yet)
SQLM: db 0                  ; 0: the engine sets itself up at its next pass
SQEXT: db 0                 ; 1: MIDI clock seen since the start (or since TEMPO was turned): it steps on the clock
SQWC: db 0                  ; step in the pattern (EUCLID, WOLFRAM column)
SQAI: db 0                  ; ARP / EUCLID count
SQLT: dw 0                  ; [40Ah] at the last pass
SQPC: dw 0                  ; PCNT at the last pass
SQAGE: dw 0                 ; time since the MIDI clock last moved
SQACC: dw 0                 ; own tempo: time into the clock tick
SQTA: dw 0                  ; clock ticks into the step
SQOFC: dw 0                 ; ticks until the note sounding stops (7FFFh: TIE)
SQTR: dw 0                  ; TURING's shift register
SQWR: dw 0                  ; WOLFRAM's row (0: seed it)

SQTICK:             ; main loop: the engine's pass, if a mode is on (first, a matrix destination waiting)
    call MXREST
    cmp byte [SQP],16
    jb .r
    mov al,[CAPON]
    or al,[LVON]
    jnz SQSTOP              ; a live FX or capture took D400h: the sequencer stops
    mov word [CBK],0xffff   ; no live FX curve built in steps (it would go into D400h)
    mov ax,0x404C           ; the engine (fx/ov28.asm) in D400h, or loaded
    cmp [0xd400],ax
    jnz .ld
    cmp [0xd7be],ax
    jnz .ld
    call SQRUN
    jmp short .c
.ld: call .ov
.c: jc SQSTOP               ; (not loaded: TOOLS NOT LOADED, and off, so the disk is not tried every pass)
.r: ret
.ov: push word SQRUN
    push ax
    jmp OVCALL
SQSTOP: mov byte [SQP],0
SQOFF:              ; the note sounding off; CUE / REVERSE: the play mode back; CUE: the bend back to the middle
    call SQPOFF             ; (RH46: and a chord's other notes)
    mov al,0xff
    xchg al,[SQSN]
    cmp al,0xff
    jz .b
    mov ah,0x80
    xor cl,cl
    call SQMSG
.b: test byte [SQP+10],0x60
    jz SQMSG.r
    call L61DB
    mov ax,[ORIG]
    mov [si+0x10],ax
    test byte [SQP+10],0x20
    jz SQMSG.r
    mov ax,0xe000
    mov cl,64
    jmp SQMSG
SQPOFF:             ; RH46: STEP: the chord's other notes off
    mov bx,SQPN
.l: mov al,0xff
    xchg al,[bx]
    cmp al,0xff
    jz .n
    push bx
    mov ah,0x80
    xor cl,cl
    call SQMSG
    pop bx
.n: inc bx
    cmp bx,SQPN+3
    jb .l
    ret
SQMSG:              ; ah = status (the ROM adds the basic channel), al = data 1, cl = data 2: as received MIDI
    xor bx,bx
    mov bl,cl
    push bx
    mov bl,al
    push bx
    mov bl,ah
    push bx
    APIC 0x33,6
.r: ret

SQINF:              ; PARSE, a note off (ah = key): as SQIN with velocity 0
    push ax
    xor al,al
    call SQIN
    pop ax
    ret
SQIN:               ; PARSE, a note (ah = key, al = velocity, 0 = off) on channel [RAWCH]: held notes for the engine
    cmp byte [SQP],16       ; (keeps every register)
    jb .r
    push ax
    push bx
    push cx
    mov cl,[SQP+9]
    and cl,15
    cmp cl,[RAWCH]
    jnz .x
    mov cl,[SQP+9]          ; cl bit 6: LATCH
    or al,al
    jz .of
    mov [SQLV],al
    test cl,64
    jz .on
    cmp byte [SQPR],0
    jnz .on
    mov byte [SQHN],0       ; LATCH: the first key after all were up starts a new chord
.on: inc byte [SQPR]
    call .fd
    jnc .x                  ; held already
    cmp bl,8
    jae .x
    or bl,bl
    jnz .ad
    mov [SQAI],bl           ; a chord from nothing: the ARP starts at its beginning
.ad: mov [bx+SQHK],ah
    inc byte [SQHN]
    jmp short .x
.of: cmp byte [SQPR],0
    jz .o2
    dec byte [SQPR]
.o2: test cl,64
    jnz .x                  ; LATCH: kept
    call .fd
    jc .x
    dec byte [SQHN]
.sh: mov al,[bx+SQHK+1]
    mov [bx+SQHK],al
    inc bx
    cmp bl,7
    jb .sh
.x: pop cx
    pop bx
    pop ax
.r: ret
.fd: xor bx,bx              ; ah = key -> bx = its place (CF=0), or CF=1 and bx = the count
.f: cmp bl,[SQHN]
    jae .n
    cmp [bx+SQHK],ah
    jz .y
    inc bx
    jmp short .f
.n: stc
.y: ret

; ---------- RH44: matrix destinations are taken only once their control has rested. Turning a route's destination
; used to apply every destination on the way for a pass or two (turning LFO 2 DEST 2 to LOOP WINDOW moved SAMPLE START,
; then put it back to its base, which need not be where the voice started: the wavetable was thrown off). Now the route
; goes quiet at once (its old destination back to its own value on the next matrix pass) and takes the new destination
; 0.25 s after the control last moved.
MXP: dw 0xffff              ; the route waiting (record x 10 + slot; FFFFh none), its destination, when it was sent
MXPD: db 0
MXPT: dw 0
MXDSET:             ; PARAM 110-119: di = the route, al = the destination (0-15)
    cmp di,[MXP]
    jz .s
    push ax
    push di
    call MXREST.go          ; another route waiting: it takes its destination now
    pop di
    pop ax
.s: mov byte [di+MXD],0
    mov [MXP],di
    mov [MXPD],al
    mov ax,[0x40a]
    mov [MXPT],ax
    ret
MXREST:             ; main loop, each pass: the destination waiting, once its control has rested
    cmp word [MXP],0xffff
    jz .r
    mov ax,[0x40a]
    sub ax,[MXPT]
    cmp ax,25000
    jb .r
.go: mov di,0xffff
    xchg di,[MXP]
    cmp di,0xffff
    jz .r
    mov al,[MXPD]
    jmp ..@MXDCOM
.r: ret
