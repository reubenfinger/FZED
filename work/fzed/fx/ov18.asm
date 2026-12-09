; ---------- RH26: the exit overlay, disk sector 62 (signature 403Eh): what ENTER (al = 0) and ESC (al = 1) do after
; capture mode, the live FX (and with ESC the FX backup) are off: the touched voices put back (XMREST, MRESTORE before),
; recording stopped, the bank's borrowed area put back, the edit voice's loops / settings / key, LFO 2 off, the pitch
; bend fix undone, then the FZ's own screen. Moved here from the resident code for room (it runs once a session); XGO
; (fzed.asm) stays in FZED with a message if the overlay can't be loaded. Not an EXT module (no build stamp: module 11
; shows BAD MODULE).
    dw 0x403E
    db 0, 0
    dw 0, 0, 0, 0           ; (no build stamp: not a module)
    db 'EXIT',0
    times 0x20-($-$$) db 0
XRUN:               ; al = 0 ENTER, 1 ESC
    or al,al
    jnz XDONE
    mov al,0                ; ENTER
    call XMREST
    call RABORT
    cmp byte [PREADY],0
    jz XT2
    call L61DB
    cmp byte [KEEPA],0      ; PERF40I: ENTER KEEPS ALL (set from Gills): loops, start / end and play mode stay as edited
    jnz XT2
    test byte [STSU],0x80   ; PERF40H: STRETCH on: its loops are kept (not put back from PERF's copy)
    jnz XT1
    push si
    lea di,[si+0x14]
    mov si,BUF
    mov cx,0x40
    call MOVB
    pop si
    jmp XT1
XDONE:
    mov al,1
    call XMREST
    call RABORT
    call UNASSIGN
    cmp byte [PREADY],0
    jz XT2
    call L61DB
    mov al,1
    call COPY
    mov ax,[LSV]
    mov [si+0x12],ax
XT1:
    mov ax,[ORIG]
    mov [si+0x10],ax
    mov cx,4
    xor bx,bx
.r: mov ax,[bx+GSAVE]
    mov [si+bx+8],ax
    add bx,2
    loop .r
XT2:
    call LFOOFF
    call LF3OFF             ; RH29: LFO 3 too
    cmp byte [PBFIX],0
    jz .nf
    mov ax,[PNEG2]
    mov [0xdfe],ax
    mov ax,[E00SV]
    mov [0xe00],ax
    mov byte [PBFIX],0
    mov ax,[DFCSV]
    mov [0xdfc],ax
.nf:
    push ds
    pop es
    mov byte [0x42c],0
    call L62D5
    push word 7
    push word 0
    push word 0x57
    call L6004
    add sp,6
    clc                     ; (loaded and done: XGO leaves FZED)
    ret

XMREST:           ; ESC / ENTER: the other touched voices back too (al = 0 ENTER, 1 ESC)
    mov [MRK],al
    xor bh,bh
    mov bl,[ACTIVE]
    call CTXSAVE
    xor bx,bx
.l: shl bx,1
    mov ax,[bx+RV]
    shr bx,1
    or ax,ax
    jz .n
    cmp bl,[ACTIVE]
    jz .n
    push bx
    call CTXLOAD
    push bx
    shl bx,1
    mov ax,[bx+RV]
    mov [CURV],ax
    pop bx
    mov al,[bx+RC]
    mov [CURCH],al
    call LFOOFF
    cmp byte [PREADY],0
    jz .nx
    cmp byte [MRK],0        ; PERF40J: ENTER with KEEP ALL: bank voices keep their loops, start / end, play mode too
    jnz .do
    cmp byte [KEEPA],2
    jz .nx
.do: call L61DB
    push es
    push ds
    pop es
    cld
    push si
    lea di,[si+0x14]
    mov si,BUF
    mov cx,0x40             ; ENTER: loops back
    cmp byte [MRK],0
    jz .c
    mov cx,0x9e             ; ESC: all sound settings back
.c: rep movsb
    pop si
    pop es
    cmp byte [MRK],0
    jz .k
    mov ax,[LSV]
    mov [si+0x12],ax
.k: mov ax,[ORIG]
    mov [si+0x10],ax
    mov cx,4
    xor bx,bx
.g: mov ax,[bx+GSAVE]
    mov [si+bx+8],ax
    inc bx
    inc bx
    loop .g
.nx: pop bx
.n: inc bx
    cmp bx,8
    jb .l
    xor bh,bh
    mov bl,[ACTIVE]
    call CTXLOAD
    call RSWITCH
    cmp byte [BKON],0
    jz .r
    mov al,[DEASV]
    mov [0xdea],al
.r: ret
UNASSIGN:
    cmp byte [AFL],0
    jz .r
    mov bx,[APB]
    mov ax,[ASV]
    mov [bx+0x202],ax
    mov byte [AFL],0
.r: ret
RABORT:
    mov al,[RST]
    cmp al,1
    jb .r
    cmp al,3
    ja .r
    call ABORT
.r: ret

; RH41: from the code sectors (fzed.asm, fx/lfo3.asm), for room: only leaving FZED uses them
LF3OFF:             ; leaving FZED: LFO 3's effect off (as LFO 2's)
    call LF3IN
    call LFOOFF
    jmp LF3OUT
L62D5:
    push word 0x0
    push word 0x40
    push word 0x80
    push word 0x33
    call L6004
    add sp,byte 0x8
    ret

%if ($-$$) > 0x3B8              ; (the FZ calls' stack reaches down to about D7ECh: D7B8h-D7BDh stays clear)
%error the exit overlay reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x403E
    times 0x400-($-$$) db 0x5a
