; ---------- RH43: AUTO-NAMING. A finished take (RECORD) is named 'TAKE001 36K ' (a count since FZED started, and its
; rate) unless the voice already has a name of its own (not blank, not an earlier TAKE...); CHOP's slices are named
; after their source and their number, 'BREAK 03' (SLNAME, fx/ov24.asm). Names are the voice's 12 characters at +B2h.
TKN: dw 0                   ; takes named since FZED started
TKNAME:             ; NEWTK's end, si = the voice (keeps si)
    lea di,[si+0xb2]
    cmp word [di],'TA'
    jnz .own
    cmp word [di+2],'KE'
    jz .go
.own: mov cx,12
    mov bx,di
.b: cmp byte [bx],' '
    ja .r                   ; a name of its own: kept
    inc bx
    loop .b
.go: inc word [TKN]
    push di
    mov word [di],'TA'
    mov word [di+2],'KE'
    mov ax,[TKN]
    cmp ax,999
    jbe .n
    mov ax,999
.n: xor dx,dx
    add di,6
    mov cx,3
    call DECN               ; the count, 3 digits at +4 .. +6
    pop di
    mov byte [di+7],' '
    mov bl,[si+0xb1]        ; the rate, as RECORD shows it: '36K ', '18K ', '9K  ', '4.5K'
    and bx,3
    shl bx,2
    mov ax,[cs:bx+RATT]
    mov [di+8],ax
    mov ax,[cs:bx+RATT+2]
    mov [di+10],ax
.r: ret
