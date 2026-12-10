; ---------- RH46b: MIDI in while a knob turns (always loaded; RTSQ, the clock bytes before each sequencer pass, is in
; fx/matrixz.asm beside RTONLY)
CCNEW:              ; PARSE has a CC (ah = number, al = value, bl = channel): if a later value of the same controller on the
    cmp ah,50               ; same channel is already in the ring, this one is dropped and PARSE goes on (a knob turned faster
    jb .r                   ; than FZED takes CCs: only the newest counts, so a sweep never queues up behind itself). Only the
    cmp ah,117              ; controls that set a value: CC50-95 and CC113-117 (never CC10 / CC11, buttons or modes). A CC10-16
    ja .r                   ; or CC112 before the later one stops the look (they change what the next ones mean). Keeps ax, bx.
    cmp ah,96
    jb .k
    cmp ah,113
    jb .r
.k: push bx
    mov dh,[RSTAT]          ; dh = the status in force; dl = 1 after a controller message's first data byte
    xor dl,dl
    mov bx,[0x8016]         ; (PARSE's read place, the bytes after this CC; its high byte is 0, as L6331 uses it)
.l: cmp bl,[0x9d8]
    jz .no
    mov cl,[bx+0x8d6]
    inc bl
    cmp cl,0xf8
    jae .l                  ; realtime: anywhere, no effect
    cmp cl,0x80
    jb .d
    mov dh,cl
    xor dl,dl
    cmp cl,0xf0
    jb .l
    mov dh,dl               ; system common / SysEx: its data bytes belong to no channel message
    jmp short .l
.d: mov ch,dh               ; data: only a controller message's count
    and ch,0xf0
    cmp ch,0xb0
    jnz .l
    xor dl,1
    jz .l                   ; (its value)
    cmp cl,ah
    jz .s
    sub cl,10
    cmp cl,7
    jb .no                  ; CC10-16
    cmp cl,102
    jz .no                  ; CC112
    jmp short .l
.s: cmp dh,[RSTAT]          ; the same controller on the same channel: this one goes (if the later one's value is still on
    jnz .l                  ; its way, PARSE waits for it as for any message)
    pop bx
    pop cx                  ; (the call's return)
    jmp PARSE
.no: pop bx
.r: ret
