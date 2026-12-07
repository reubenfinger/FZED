; ---------- RH33: FAST MIDI SEND. FZED 45 (>= 120, again after < 64) sends the edit voice to MIDI OUT as FZED's own
; System Exclusive (manufacturer 7Dh, non-commercial), for the browser editor, which saves it as a WAV and an FZED voice
; file. About twice the FZ's own MIDI dump: 7 data bytes in 8 MIDI bytes and no answer to wait for (the FZ's own stops for
; one after every 64 bytes). It runs in the background, a few bytes each pass of FZED's main loop, so the FZ keeps
; playing; STATUS OUT waits until it is done, and anything the FZ itself would send to MIDI OUT meanwhile (its keyboard)
; is dropped. Not while armed / recording. A press while sending cancels it (the message going out is finished first).
;   F0 7D 46 5A 01 01 n0 n1 n2 <voice record, C0h bytes + 4 zeros, packed> ck F7     header (n: the words, 21 bits)
;   F0 7D 46 5A 02 q0 q1 <49 words, low byte first, packed> ck F7                   data, q = 0, 1, 2 ... (14 bits)
;   F0 7D 46 5A 03 q0 q1 s F7                                                         end: q messages; s 0 done, 1 cancelled
; Packed: each 7 bytes as 8: the first holds their top bits (bit i = byte i's), then the 7 bytes' low 7 bits. ck = the
; sum of the bytes after the type, before ck, & 7Fh. The words are the voice's memory area (voice +0 .. +4, one past),
; so its start, end and loops (absolute in the record) stay meaningful against the area's start (record +0). The last
; data message is padded with zero words.
MDS: db 0                   ; 0 idle, 1 header, 2 data, 3 end
MDK: dw 0                   ; the next byte's place in the message
MDCK: db 0
MDQ: dw 0                   ; data messages sent
MDA: dd 0                   ; the next word to read
MDN: dd 0                   ; words still to read
MDT: dd 0                   ; the area's words
MDV: dw 0                   ; the voice record
MDARM: db 0
MDWH: db 0                  ; RH40: FZED 47 SEND WHICH: 0 the edit voice, 1-64 that voice (for the next MIDI SEND only)
MDC: db 0                   ; cancel asked
MDFM: dw 0                  ; the message when done
MW: times 98 db 0           ; this data message's 49 words

MDCC:               ; STRP: FZED 45, al = value
    cmp al,64
    jae .h
    mov byte [MDARM],0
.r: ret
.h: cmp al,120
    jb .r
    cmp byte [MDARM],0
    jnz .r
    mov byte [MDARM],1
    cmp byte [MDS],0
    jz .st
    mov byte [MDC],1        ; sending: cancel at the end of this message
    ret
.st: mov al,[RST]           ; not while armed / waiting / recording
    dec al
    cmp al,3
    mov bx,S_MDR
    jb .m
    call L61DB
    mov al,[MDWH]           ; RH40: SEND WHICH: that voice instead of the edit voice (once)
    mov byte [MDWH],0
    dec al
    cmp al,64
    jae .ev
    mov ah,0xc0
    mul ah
    add ax,0x2288
    mov si,ax
.ev: mov bx,S_MDE
    cmp word [si+0x10],0
    jz .m
    mov [MDV],si
    mov ax,[si]             ; the area: +0 .. +4 (21 bits)
    mov dx,[si+2]
    and dx,0x1f
    mov [MDA],ax
    mov [MDA+2],dx
    mov cx,[si+4]
    mov di,[si+6]
    and di,0x1f
    sub cx,ax
    sbb di,dx
    jc .m                   ; (upside down: nothing to send)
    mov ax,cx
    or ax,di
    jz .m
    mov [MDN],cx
    mov [MDN+2],di
    mov [MDT],cx
    mov [MDT+2],di
    xor ax,ax
    mov [MDK],ax
    mov [MDQ],ax
    mov [MDC],al
    mov byte [MDS],1
    mov bx,S_MDS
.m: jmp NMSG

MDRUN:              ; STSTAT, while MDS > 0: whole messages into the FZ's own MIDI OUT queue (9DAh, 256 bytes), as many
    pusha                   ; as fit; the FZ's MIDI interrupt sends them, a byte as soon as the 8251 takes one, so the
.l: mov cx,235              ; main loop never waits. Whole messages only: anything the FZ queues itself goes between them.
    mov al,[MDS]
    cmp al,2
    jb .f
    mov cx,121
    jz .f
    mov cx,235              ; (5: a voice table record)
    cmp al,5
    jz .f
    mov cx,9
.f: mov al,[0xada]          ; room: read - write - 1
    sub al,[0xadc]
    dec al
    xor ah,ah
    cmp ax,cx
    jb .x
.b: push cx
    call MDBYTE
    cli
    mov bl,[0xadc]
    xor bh,bh
    mov [bx+0x9da],al
    inc byte [0xadc]
    sti
    pop cx
    loop .b
    in al,0xd6              ; the 8251's send interrupt on (as the FZ's own MIDI call)
    and al,1
    out 0xd6,al
    cmp byte [MDS],0
    jnz .l
    mov bx,[MDFM]           ; the end message is queued: done
    call NMSG
.x: popa
    ret

MDBYTE:             ; al = the message's next byte; on to the next message at its end
    mov bx,[MDK]
    inc word [MDK]
    cmp bx,5
    jae .b
    or bx,bx
    jnz .h
    mov byte [MDCK],0
    cmp byte [MDS],5
    jnz .h0
    call MDTREC             ; RH37: a voice table record starts: which voice
.h0: cmp byte [MDS],2
    jnz .h
    call MDLOAD             ; a data message starts: its words
.h: mov al,[bx+MDHD]
    cmp bx,4
    jnz .r
    mov al,[MDS]
.r: ret
.b: mov al,[MDS]
    cmp al,5
    jz .hd
    cmp al,2
    jz .dat
    ja .end
.hd: cmp bx,9               ; header (and a voice table record: the same, type 5, the voice in the version byte)
    jae .hp
    mov al,[MDQ]            ; a voice table record: the voice in the version byte
    cmp byte [MDS],5
    jz .vn
    mov ax,[MDV]            ; RH40: the header: 40h + the voice's number - 1 (version 1; editors before RH40 ignore it)
    sub ax,0x2288
    mov cl,0xc0
    div cl
    or al,0x40
.vn: cmp bx,5
    jz .ck
    mov si,MDT              ; the words, 7 bits at a time
    mov cx,bx
    sub cx,6                ; (0, 1, 2 -> shift 0, 7, 14)
    mov ax,cx
    shl cx,3
    sub cx,ax
    mov ax,[si]
    mov dx,[si+2]
.sh: jcxz .s7
    shr dx,1
    rcr ax,1
    loop .sh
.s7: and al,0x7f
    jmp short .ck
.hp: sub bx,9
    cmp bx,224
    jb .hpk
    jz .sum
    jmp .last
.hpk: mov si,[MDV]
    mov cx,0xc0
    jmp short .pk
.dat: cmp bx,7
    jae .dp
    mov si,MDQ
    cmp bx,5
    jz .q0
    mov ax,[si]
    shl ax,1
    mov al,ah
    jmp short .q7
.q0: mov al,[si]
.q7: and al,0x7f
    jmp short .ck
.dp: sub bx,7
    cmp bx,112
    jb .dpk
    jz .sum
    jmp short .last
.dpk: mov si,MW
    mov cx,98
.pk: call MDPK
.ck: add [MDCK],al
    ret
.sum: mov al,[MDCK]
    and al,0x7f
    ret
.end: cmp bx,8
    jae .fin
    cmp bx,7
    jz .cs
    mov si,MDQ
    cmp bx,5
    jz .q0
    mov ax,[si]
    shl ax,1
    mov al,ah
    jmp short .q7
.cs: mov al,[MDC]
    ret
.fin: mov byte [MDS],0      ; the last byte (MDRUN then says so)
    mov word [MDFM],S_MDD
    cmp byte [MDC],0
    jz .f7
    mov word [MDFM],S_MDT
    cmp byte [MDC],2
    jz .f7
    mov word [MDFM],S_MDX
    jmp short .f7
.last: mov word [MDK],0     ; the message's F7; then the next
    mov al,[MDS]
    cmp al,5
    jnz .l2
    inc word [MDQ]          ; RH37: the voice table: 64 records, then the end (status 2)
    cmp word [MDQ],64
    jb .f7
    mov byte [MDC],2
    jmp short .ne
.l2: cmp al,2
    jnz .nx
    inc word [MDQ]
    cmp byte [MDC],0
    jnz .ne
    mov ax,[MDN]
    or ax,[MDN+2]
    jnz .f7
.ne: mov byte [MDS],3
    jmp short .f7
.nx: mov byte [MDS],2       ; (after the header)
    cmp byte [MDC],0
    jnz .ne
.f7: mov al,0xf7
    ret

MDPK:               ; al = packed byte bx (0 ..) of the bytes at si (cx of them; zeros after)
    mov ax,bx
    shr ax,3
    mov dx,ax
    shl ax,3
    sub ax,dx               ; the group's first byte (group x 7)
    and bx,7
    jz .top
    dec bx
    add bx,ax
    xor al,al
    cmp bx,cx
    jae .r
    mov al,[si+bx]
    and al,0x7f
.r: ret
.top: mov bx,ax             ; the group's top bits
    xor dx,dx
    mov ah,1
.t: cmp bx,cx
    jae .tn
    test byte [si+bx],0x80
    jz .tn
    or dl,ah
.tn: inc bx
    shl ah,1
    cmp ah,0x80
    jb .t
    mov al,dl
    ret

MDLOAD:             ; MW = the next 49 words (fewer at the end: zeros after)
    push bx
    push ds
    pop es
    cld
    mov di,MW
    mov cx,49
    xor ax,ax
    rep stosw
    mov cx,49
    cmp word [MDN+2],0
    jnz .n
    cmp [MDN],cx
    jae .n
    mov cx,[MDN]
.n: jcxz .r
    sub [MDN],cx
    sbb word [MDN+2],0
    mov ax,[MDA]
    mov dx,[MDA+2]
    add [MDA],cx
    adc word [MDA+2],0
    mov di,MW
    call LVRDX
    push ds
    pop es
.r: pop bx
    ret

MDHD: db 0xf0,0x7d,0x46,0x5a,0
S_MDS: db 'MIDI SEND...',0
S_MDD: db 'MIDI SEND: DONE',0
S_MDX: db 'MIDI SEND: CANCEL',0
S_MDR: db 'MIDI SEND: REC ON',0
S_MDE: db 'MIDI SEND: EMPTY',0
S_MDT: db 'VOICE TABLE SENT',0
MDTCC:              ; RH37: STRP: FZED 46 VOICE TABLE (>= 120, again after < 64): the 64 voice records to MIDI OUT
    cmp al,64
    jae .h
    mov byte [MDTA],0
.r: ret
.h: cmp al,120
    jb .r
    cmp byte [MDTA],0
    jnz .r
    mov byte [MDTA],1
    cmp byte [MDS],0
    jnz .r
    xor ax,ax
    mov [MDQ],ax
    mov [MDK],ax
    mov [MDC],al
    mov byte [MDS],5
    ret
MDTA: db 0
MDTREC:             ; MDV = voice MDQ's record, MDT = its area's words (0 if none)
    mov ax,[MDQ]
    mov cx,0xc0
    mul cx
    add ax,0x2288
    mov si,ax
    mov [MDV],ax
    mov ax,[si+4]
    mov dx,[si+6]
    and dx,0x1f
    mov cx,[si+2]
    and cx,0x1f
    sub ax,[si]
    sbb dx,cx
    jnc .s
    xor ax,ax
    xor dx,dx
.s: mov [MDT],ax
    mov [MDT+2],dx
    ret
