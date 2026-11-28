; ---------- FZED overlay: disk sector 50 (signature 4032h at D400h and D7BEh), loaded into D400h-D7BFh through OVCALL.
; RH16: the preset waves (CC111 / CC9, WVLOAD and its seven waves) are gone: the wavetables (MORPH, PWM, ADDITIVE) make
; them. Left here: CHOP's last message (CHOPMSG, from tools overlay 2, fx/ov3.asm).
    dw 0x4032
CHOPMSG:            ; FZED41K / 41P: CHOP's last step after tools overlay 2's finish: 'CHOP nn/nn ...' and live FX back on
    mov al,[CHCNT]
    mov di,S_CO+5
    call DEC2
    mov al,[CHN]
    mov di,S_CO+8
    call DEC2
    mov si,S_CK             ; reason when fewer slices than asked for
    mov al,[CHCNT]
    cmp al,[CHN]
    jae .w0
    mov si,S_CKH            ; (transient mode found fewer hits)
.w0: mov bx,[CHWHY]
    cmp bx,S_CM
    jnz .w1
    mov si,S_CKM
.w1: cmp bx,S_CV
    jnz .w2
    mov si,S_CKV
.w2: mov ax,[si]
    mov [S_CO+11],ax
    mov ax,[si+2]
    mov [S_CO+13],ax
    mov byte [CHSBV],1      ; slices know where they came from (live FX on slices)
    mov ax,[GSAVE]
    mov [CHG0],ax
    mov ax,[GSAVE+2]
    mov [CHG0+2],ax
    mov bx,S_CO
    call NMSG
    cmp byte [LVWAS],0
    jz .r
    mov byte [LVWAS],0
    mov al,127
    jmp LVCC
.r: ret
S_CO: db 'CHOP 00/00 OK  ',0   ; (+10..+13 are written: keep the length)
S_CK: db ' OK '
S_CKM: db ' MEM'
S_CKH: db ' HIT'
S_CKV: db ' VOI'
%if ($-$$) > 0x3A0
%error wave overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4032
    times 0x400-($-$$) db 0x5a
