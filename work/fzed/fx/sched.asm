; ---------- RH42: timing. The main loop's longest pass, and how long a MIDI clock byte waits before the main loop takes
; it: FZED 48 LOOP TIME shows both on the LCD (LPSHOW, fx/ov28.asm) and starts again. The clock bytes are noted the
; moment they arrive by a short handler chained on the FZ's timer interrupt (vector 20h, about 3,240 ticks a second;
; work/ghidra/FZ1_ROM_filter_timer_recording.md), the start of the scheduler: in while FZED runs (SCHON at start-up,
; SCHOFF before leaving, again if leaving fails), it only reads, then goes on to the FZ's own handler.
SCHT equ 64                 ; RH46h: a tick this many counts past 0 or more is late (20 us); fewer: on time
SCHU equ 16                 ; RH46h: about the usual: a late tick gives back its counts but these (5 us)
LPT: dw 0                   ; [40Ah] at this pass's start (40Ah counts the FZ's timer ticks x 20h)
LPMX: dw 0                  ; the longest pass since the last look, same units
SCHOLD: dw 0,0              ; the FZ's own timer handler while ours is in (offset, segment)
SCHRI: db 0                 ; the handler's read place in the MIDI in ring (8D6h, the FZ writes at [9D8h])
SCHCI: dw 0xffff            ; the place of the last clock byte the handler saw (FFFFh: taken already)
SCHCT: dw 0                 ; [40Ah] when it saw it
SCHLM: dw 0                 ; the longest wait between that and the main loop taking it

LPMEAS:             ; main loop: the time since LPT (this pass's work) into LPMX if longer; LPT = now
    mov ax,[0x40a]
    mov dx,ax
    sub ax,[LPT]
    mov [LPT],dx
    cmp ax,[LPMX]
    jbe .r
    mov [LPMX],ax
.r: ret
LPRST:              ; after a wait that is not work (the idle delay, the armed poll): the pass starts now
    mov ax,[0x40a]
    mov [LPT],ax
    ret

SCHISR:             ; the FZ's timer interrupt: note any clock byte (F8h) that has come in, then the FZ's own handler
    push ax
    push bx
    xor al,al               ; RH46h: how late this tick is. The FZ's timer (counter 0, port C0h) counts 1000 down and
    out 0xc6,al             ; interrupts at 0 (mode 0), and the FZ's handler starts it again; while the FZ's own
    in al,0xc0              ; routines hold the interrupt up (a note started or stopped, a screen line, its sound
    mov ah,al               ; work) those moments were lost to 40Ah, and the sequencer's own tempo, the free LFOs and
    in al,0xc0              ; Pattern ran slow. Mode 0 counts on past 0, so the count now (latched: control 00h)
    xchg al,ah              ; is how late: given back to 40Ah (20h a tick of 1000 counts: counts / 31.25),
    neg ax                  ; when more than SCHT (less SCHU, the usual few, already in the tick's own time). Over
    sub ax,SCHT             ; 59,000 counts (18 ms; or a count not past 0): nothing (as before; a long disk read is
    cmp ax,59000            ; clamped where it matters anyway).
    jae .l
    add ax,SCHT-SCHU        ; (given back: all but SCHU, the usual)
    shr ax,5                ; (/ 32, then x 1.0234: / 31.25 as near as this room allows)
    mov bx,ax
    shr bx,6
    add ax,bx
    shr bx,1
    add ax,bx
    add [cs:0x40a],ax
.l: mov bl,[cs:SCHRI]
    cmp bl,[cs:0x9d8]
    jz .x
    inc byte [cs:SCHRI]
    xor bh,bh
    cmp byte [cs:bx+0x8d6],0xf8
    jnz .l
    mov [cs:SCHCI],bx
    mov ax,[cs:0x40a]
    mov [cs:SCHCT],ax
    jmp short .l
.x: pop bx
    pop ax
    jmp far [cs:SCHOLD]

SCHON:              ; start-up (and after a failed leave): our handler in front of the FZ's (once only)
    cmp word [0x80],SCHISR
    jz .r
    cli
    mov ax,[0x80]
    mov [SCHOLD],ax
    mov ax,[0x82]
    mov [SCHOLD+2],ax
    mov al,[0x9d8]
    mov [SCHRI],al
    mov word [0x80],SCHISR
    mov word [0x82],0
    sti
.r: ret
SCHOFF:             ; leaving: the FZ's handler back (keeps every register: XGO needs al)
    pusha
    call SQSTOP             ; RH44: first the sequencer off (its note off, the play mode back)
    popa
    cmp word [0x80],SCHISR
    jnz .r
    push ax
    cli
    mov ax,[SCHOLD]
    mov [0x80],ax
    mov ax,[SCHOLD+2]
    mov [0x82],ax
    sti
    pop ax
.r: ret
SCHLATE:            ; RTSCAN, the clock byte at place bx: its wait into SCHLM if longer (keeps all but flags)
    cmp bx,[SCHCI]
    jnz .r
    push ax
    mov ax,[0x40a]
    sub ax,[SCHCT]
    cmp ax,[SCHLM]
    jbe .n
    mov [SCHLM],ax
.n: mov word [SCHCI],0xffff
    pop ax
.r: ret
