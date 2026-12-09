; ---------- RH44: the sequencer's settings, FZED 52-63 (the rest of its always-loaded part: fx/seq.asm)
SQSET:              ; bx = 0-11, al = value
    mov ah,[bx+SQP]
    mov [bx+SQP],al
    or bx,bx
    jz .md
    cmp bl,2
    jnz .r6
    mov byte [SQEXT],0      ; TEMPO turned: its own tempo (until a MIDI clock comes)
.r6: cmp bl,6
    jnz .r9
    mov word [SQWR],0       ; ROTATE: WOLFRAM seeds again
.r9: cmp bl,9
    jnz .ms
    xor ah,al
    test ah,0x4f
    jz .ms                  ; (RH44b: START/STOP alone keeps them)
    mov word [SQHN],0       ; SEQ IN (channel, LATCH): the notes held let go (SQHN, SQPR)
.ms: push ax                ; 'SEQ 53 048': the setting and its value (the editor names them)
    mov al,bl
    add al,52
    mov di,S_SQV+4
    call DEC2
    pop ax
    mov di,S_SQV+7
    call DEC3
    mov bx,S_SQV
    jmp NMSGD               ; (paced; no CC echo after it)
.md: cmp al,16
    jb .off
    mov cl,al
    xor cl,ah
    and cl,0xf0
    jz .r                   ; (the same mode)
    mov byte [SQLM],0       ; a mode: the engine sets itself up (and names it)
    cmp ah,16
    jae .r
    jmp LVOFF               ; from off: live FX off (D400h is the engine's now)
.off: cmp ah,16
    jb .r
    call SQSTOP
    mov bx,S_SQOF
    jmp NMSGD
.r: ret
S_SQOF: db 'SEQ OFF',0
S_SQV: db 'SEQ 00 000',0
