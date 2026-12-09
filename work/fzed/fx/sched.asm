; ---------- RH42: timing. The main loop's longest pass, and how long a MIDI clock byte waits before the main loop takes
; it: FZED 48 LOOP TIME shows both on the LCD (LPSHOW, fx/ov24.asm) and starts again. The clock bytes are noted the
; moment they arrive by a short handler chained on the FZ's timer interrupt (vector 20h, about 3,240 ticks a second;
; work/ghidra/FZ1_ROM_filter_timer_recording.md), the start of the scheduler: in while FZED runs (SCHON at start-up,
; SCHOFF before leaving, again if leaving fails), it only reads, then goes on to the FZ's own handler.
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
