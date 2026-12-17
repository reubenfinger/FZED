; ---------- RH45c: SEQ MOD A / B (FZED 66 / 67), called by the sequencer each pass (fx/ov28.asm): always loaded, for room
SQMODS:             ; SEQ MOD A follows FX MIX (CC117), B FX PARAMETER (CC94): knob and matrix routes to them
    mov al,[FXMIX]
    mov bl,[SQP+14]
    call .m
    mov al,[FXRF]
    mov bl,[SQP+15]
.m: shr bl,3
    jz .r
    cmp bl,9
    jz .r
    cmp bl,14
    jae .r
    xor bh,bh
    mov [bx+SQP],al
.r: ret

