; ---------- RH46: LOOP TIME's display, always loaded (RH42: the CHOP slices overlay; RH44c: the sequencer's first part): a
; look never reads the disk or moves anything out. (Room from the filter's cutoff table, now on the disk: sector 87.)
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
