; ---------- RH27: EXT module 12: BAND TEST, disk sector 65, tool. FZED 19 = 96-103 picks it; Render (CC118) runs it.
; A trial of a band-pass made by the FZ's own filters: the edit voice is copied into the first empty voice as
; BACKUP does, with every word's polarity turned over (-x), that copy is picked (Voice Pick) and Unison is set to DUAL
; (the unison overlay), so every note plays the voice and its inverted copy: with the same cutoff and resonance they
; cancel (near silence); the band is what lies between the two cutoffs. The copy keeps the cutoff and resonance it had
; when it was made; the edit voice's filter moves on its own. Its message: BAND TEST V05 (the copy), then DUAL.
;
; (BACKUP, EXT module 2, the code this is made from:)
; Copies the edit voice into the first empty voice WITH ITS OWN COPY OF THE SAMPLE (Copy Voice shares the sample, so a
; render changes both). The edit voice stays the edit voice: render on it, and if the result is no good, pick the
; backup with Voice Select. The FZ shows BACKUP IN V05 (the backup's voice number), or why there is none.
; The copied range is the one live FX and Render work on: the sample start to end as FZED took the voice (GSAVE to AE),
; and its last word. The backup's voice data (start, end, the eight loops, envelopes and the rest) is the edit voice's
; as it is now, with every address that lies in that range moved to the copy; any outside it are left as they are.
; Uses the FZ's allocate call (117) as live FX do; the copy goes through LVBUF 128 words at a time.
    dw 0x4041
    db 1, 2                 ; ABI 1, tool
    dw LOWEND,HIGHEND,LVEND,XTEND
    db 'EXT BAND TEST',0
    times 0x20-($-$$) db 0
    clc                     ; +20h init: nothing to check
    ret
    nop
    jmp near BTRUN          ; +23h
BTSRC: dw 0                 ; the edit voice
BTDST: dw 0                 ; the backup's voice slot
BTG0: dd 0                  ; the range's first word (GSAVE, 21-bit)
BTLEN: dd 0                 ; words copied (AE - GSAVE + 1)
BTNEW: dd 0                 ; the copy's first word
BTCP: dd 0                  ; words copied so far
S_BTE: db 'BAND: NO VOICE',0
S_BTF: db 'BAND: NO SLOT',0
S_BTM: db 'BAND: NO MEMORY',0
S_BTD: db 'BAND TEST V00',0
BTRUN:              ; si = the edit voice
    cld
    mov bx,S_BTE
    cmp word [si+0x10],0
    jnz .h
.m: jmp NMSG
.h: mov [BTSRC],si
    mov ax,[GSAVE]
    mov dx,[GSAVE+2]
    and dx,0x1f
    mov [BTG0],ax
    mov [BTG0+2],dx
    mov cx,[AEL]
    mov bx,[AEH]
    and bx,0x1f
    sub cx,ax
    sbb bx,dx
    jnc .ok
    mov bx,S_BTE            ; (end before start: nothing sensible to copy)
    jmp NMSG
.ok: add cx,1
    adc bx,0
    mov [BTLEN],cx
    mov [BTLEN+2],bx
    mov di,0x2288           ; the first empty voice slot
    mov cx,64
.fv: cmp word [di+0x10],0
    jz .got
    add di,0xc0
    loop .fv
    mov bx,S_BTF
    jmp NMSG
.got: mov [BTDST],di
    mov ax,[BTLEN]
    mov dx,[BTLEN+2]
    add ax,8                ; + 8 guard words, as the wave overlay allocates
    adc dx,0
    push di
    push dx
    push ax
    push word 0
    push di
    APIC 117,8
    pop di
    or bx,bx
    jz .al
    mov bx,S_BTM
    jmp NMSG
.al: mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [BTNEW],ax
    mov [BTNEW+2],dx
    xor ax,ax
    mov [BTCP],ax
    mov [BTCP+2],ax
.cl: mov ax,[BTLEN]         ; the sample, 128 words at a time
    mov dx,[BTLEN+2]
    sub ax,[BTCP]
    sbb dx,[BTCP+2]
    mov cx,128
    or dx,dx
    jnz .c
    cmp ax,cx
    jae .c
    mov cx,ax
.c: jcxz .rec
    push cx
    mov ax,[BTG0]
    mov dx,[BTG0+2]
    add ax,[BTCP]
    adc dx,[BTCP+2]
    call LVRD
    pop cx
    push cx
    mov di,LVBUF            ; every word turned over: -x (-32768, which has no opposite, becomes 32767)
.iv: neg word [di]
    jno .in
    dec word [di]
.in: inc di
    inc di
    loop .iv
    pop cx
    push cx
    mov ax,[BTNEW]
    mov dx,[BTNEW+2]
    add ax,[BTCP]
    adc dx,[BTCP+2]
    call LVWR
    push ds
    pop es
    pop cx
    add [BTCP],cx
    adc word [BTCP+2],0
    jmp .cl
.rec: mov si,[BTSRC]        ; the voice data after the allocation's own first 8 bytes
    mov di,[BTDST]
    add si,8
    add di,8
    mov cx,0xb8
    push ds
    pop es
    cld
    rep movsb
    mov di,[BTDST]          ; start, end and the eight loops' starts and ends: moved to the copy
    lea bx,[di+8]
    call BTADJ
    lea bx,[di+0xc]
    call BTADJ
    lea bx,[di+0x14]
    mov cx,16
.lp: call BTADJ
    add bx,4
    loop .lp
    mov ax,di               ; BACKUP IN Vnn
    sub ax,0x2288
    mov bl,0xc0
    div bl
    inc al
    dec al
    mov [VPICK],al          ; the copy is the picked voice (DUAL's second layer)
    inc al
    mov di,S_BTD+11
    call DEC2
    mov bx,S_BTD
    call NMSG
    mov byte [UNBD],0xff    ; (so UNBLD builds DUAL again even if it was on)
    mov bl,15               ; FZED 35 UNISON = 13: DUAL (the unison overlay, sector 59)
    mov al,13
    push word UNSET
    push word 0x403B
    jmp OVCALL
BTADJ:              ; the address dword at [bx] (21 bits, flags above): if in BTG0 .. BTG0 + BTLEN - 1, moved by BTNEW - BTG0
    push cx
    mov ax,[bx]
    mov dx,[bx+2]
    mov cx,dx
    and dx,0x1f
    sub ax,[BTG0]
    sbb dx,[BTG0+2]
    jc .r                   ; before the range
    cmp dx,[BTLEN+2]
    jb .in
    ja .r
    cmp ax,[BTLEN]
    jae .r                  ; after it
.in: add ax,[BTNEW]
    adc dx,[BTNEW+2]
    and dx,0x1f
    and cx,0xffe0           ; the flags kept
    or dx,cx
    mov [bx],ax
    mov [bx+2],dx
.r: pop cx
    ret

%if ($-$$) > 0x3A0
%error EXT module 12 reaches the top of its sector
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4041
    times 0x400-($-$$) db 0x5a
