; ---------- RH43: AUTO ROOT, the overlay, disk sector 74 (signature 404Ah at D400h and D7BEh), loaded through OVCALL by
; FZED 50 (fx/tools40.asm). The edit voice's pitch is found and its original key (+B0h) set to the nearest note, so it
; plays in tune across the keyboard. The part looked at: the sustain loop if it has one, else from an eighth of the
; way in (the attack left out); taken down to 4.5 kHz (each 8, 4 or 2 words averaged), 256 samples (57 ms) at 8 bits
; (scaled to its loudest). Pitch: the average difference with itself one period later (AMDF), the first period where
; that falls below a fifth of its running mean (as YIN does), 35 Hz to 1.1 kHz, refined between samples. A sound with no
; clear pitch (drums, noise) is left alone: 'ROOT: NO PITCH'. The LCD shows the note found, 'ROOT: C#3' (the FZ's
; original key is a whole note; at high notes the period is only a few samples here, so cents would not be reliable).
;   FZED 50 AUTO ROOT: below 64 arms; 64-127 finds the root once.
; FZ calls run on the stack at DBFEh, which reaches down to about D7ECh: keep the top of the sector empty.
RTX equ THT                 ; the 256 samples (signed bytes)

    dw 0x404A
RTGO:
    mov bx,S_RTR
    mov al,[RST]            ; not while armed / waiting / recording
    dec al
    cmp al,3
    jb .m
    call L61DB
    mov bx,S_RTE
    cmp word [si+0x10],0
    jz .m
    mov cl,3                ; RTK = log2 of the words averaged: 36K 3, 18K 2, 9K 1, 4.5K 0
    mov al,[si+0xb1]
    and al,3
    sub cl,al
    mov [RTK],cl
    mov ax,[si+0xc]         ; the end
    mov dx,[si+0xe]
    and dx,0x1f
    mov [RTE],ax
    mov [RTE+2],dx
    mov ax,[si+8]           ; from: the start, or the sustain loop's start, or an eighth of the way in
    mov dx,[si+0xa]
    and dx,0x1f
    mov bl,[si+0x12]
    cmp bl,8
    jae .ns
    xor bh,bh
    shl bx,2
    mov ax,[si+bx+0x14]
    mov dx,[si+bx+0x16]
    and dx,0x1f
    jmp short .fr
.ns: mov cx,[RTE]
    mov bx,[RTE+2]
    sub cx,ax
    sbb bx,dx
    jc .fr
    mov di,3
.e8: shr bx,1
    rcr cx,1
    dec di
    jnz .e8
    add ax,cx
    adc dx,bx
.fr: mov [RTS],ax
    mov [RTS+2],dx
    call RTAV               ; ax = the samples there are (at most 256); with a late start too few: from the start
    cmp ax,256
    jae .ok
    mov ax,[si+8]
    mov dx,[si+0xa]
    and dx,0x1f
    mov [RTS],ax
    mov [RTS+2],dx
    call RTAV
.ok: mov bx,S_RTT
    cmp ax,192
    jb .m
    mov [RTW],ax
    sub ax,129              ; the longest period: the samples past the 128 compared
    cmp ax,127
    jbe .tm
    mov ax,127
.tm: mov [RTM],ax
    mov word [RTPK],1       ; pass 1: the loudest; pass 2: the samples, scaled to it
    mov byte [RTP],0
    call RTRD
    mov cl,0
.sc: mov ax,[RTPK]
    shr ax,cl
    cmp ax,127
    jbe .sd
    inc cl
    jmp .sc
.sd: mov [RTSH],cl
    mov byte [RTP],1
    call RTRD
    push ds
    pop es
    call RTAMDF
    call RTPICK             ; ax = period x 16, or CF=1 none
    mov bx,S_RTN
    jc .m
    call RTNOTE             ; al = note
    call L61DB
    mov [si+0xb0],al
    mov bl,12
    xor ah,ah
    div bl                  ; al = octave + 1 (as Casio: 36 = C2), ah = note in the octave
    mov bl,ah
    xor bh,bh
    shl bx,1
    mov dx,[cs:bx+RTNN]
    mov [S_RTF+6],dx
    dec al
    add al,'0'
    mov [S_RTF+8],al
    mov bx,S_RTF
.m: jmp NMSG

RTAV:               ; ax = the 4.5 kHz samples between RTS and RTE (at most 256)
    mov ax,[RTE]
    mov dx,[RTE+2]
    sub ax,[RTS]
    sbb dx,[RTS+2]
    jc .z
    mov cl,[RTK]
    or cl,cl
    jz .s
.r: shr dx,1
    rcr ax,1
    dec cl
    jnz .r
.s: or dx,dx
    jnz .f
    cmp ax,256
    jbe .x
.f: mov ax,256
.x: ret
.z: xor ax,ax
    ret

RTRD:               ; RTW samples from RTS: pass 0 finds the loudest (RTPK), pass 1 stores them as bytes (>> RTSH)
    mov ax,[RTS]
    mov dx,[RTS+2]
    mov [RTA],ax
    mov [RTA+2],dx
    xor bx,bx               ; samples done
.ch: cmp bx,[RTW]
    jae .r
    push bx
    mov cx,128              ; a chunk: 128 words, or what is left
    mov ax,[RTW]
    sub ax,bx
    mov bl,[RTK]
    xchg cl,bl
    shl ax,cl
    xchg cl,bl
    cmp ax,cx
    jae .n
    mov cx,ax
.n: push cx
    mov ax,[RTA]
    mov dx,[RTA+2]
    call LVRD
    push ds
    pop es
    pop cx
    add [RTA],cx
    adc word [RTA+2],0
    pop bx
    mov si,LVBUF
.s: mov dl,[RTK]            ; one sample: the average of 2^RTK words (each shifted first)
    mov dh,1
    xchg cl,dl
    shl dh,cl
    xchg cl,dl
    xor bp,bp
.w: mov ax,[si]
    push cx
    mov cl,[RTK]
    sar ax,cl
    pop cx
    add bp,ax
    add si,2
    dec cx
    dec dh
    jnz .w
    cmp byte [RTP],0
    jnz .st
    mov ax,bp               ; pass 0: the loudest
    or ax,ax
    jns .ab
    neg ax
.ab: cmp ax,[RTPK]
    jbe .nx
    mov [RTPK],ax
    jmp short .nx
.st: push cx                ; pass 1: the byte
    mov cl,[RTSH]
    sar bp,cl
    pop cx
    mov ax,bp
    mov [bx+RTX],al
.nx: inc bx
    or cx,cx
    jnz .s
    jmp .ch
.r: ret

RTAMDF:             ; RTD[t] = sum over i 0..127 of |x[i] - x[i + t]|, t = 1 .. RTM
    mov bx,1
.t: xor bp,bp
    xor si,si
.i: mov al,[si+RTX]
    cbw
    mov dx,ax
    mov al,[si+bx+RTX]
    cbw
    sub ax,dx
    jns .p
    neg ax
.p: add bp,ax
    inc si
    cmp si,128
    jb .i
    mov di,bx
    shl di,1
    mov [di+RTD],bp
    inc bx
    cmp bx,[RTM]
    jbe .t
    ret

RTPICK:             ; the first period t (4 .. RTM-1) where 5 d(t) t < sum d(1..t) and d(t) <= d(t+1): ax = t x 16 refined
    xor ax,ax
    mov [RTSUM],ax
    mov [RTSUM+2],ax
    mov bx,1
.s: mov di,bx
    shl di,1
    mov ax,[di+RTD]
    add [RTSUM],ax
    adc word [RTSUM+2],0
    cmp bx,4
    jb .n
    mul bx                  ; dx:ax = d t, then x 5
    mov si,ax
    mov bp,dx
    shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    add ax,si
    adc dx,bp
    cmp dx,[RTSUM+2]
    jb .lo
    ja .n
    cmp ax,[RTSUM]
    jae .n
.lo: mov ax,[di+RTD]        ; and a local minimum
    cmp ax,[di+RTD+2]
    ja .n
    jmp short .got
.n: inc bx
    cmp bx,[RTM]
    jb .s
    stc
    ret
.got: xor ax,ax             ; between samples: t + (d- - d+) / (2 (d- - 2d + d+)), in sixteenths, when d is the lowest
    mov dx,[di+RTD]         ; of the three (else the whole sample)
    cmp dx,[di+RTD-2]
    ja .c
    mov ax,[di+RTD-2]
    sub ax,[di+RTD+2]
    mov cx,[di+RTD-2]
    add cx,[di+RTD+2]
    jc .w
    sub cx,dx
    sub cx,dx
    jbe .w                  ; (flat)
    cmp cx,0x7fff
    ja .w
    mov dx,8
    imul dx                 ; dx:ax = 8 (d- - d+)
    idiv cx                 ; (|8 (d- - d+)| <= 8 x this: no overflow)
    cmp ax,8
    jle .a
    mov ax,8
.a: cmp ax,-8
    jge .c
    mov ax,-8
    jmp short .c
.w: xor ax,ax
.c: shl bx,4
    add ax,bx
    clc
    ret

RTNOTE:             ; ax = period x 16 at 4.5 kHz -> al = the nearest note (25 .. 86)
    shl ax,1                ; (in 64ths, as the table)
    shl ax,1
    mov cx,ax
    mov bx,25
.l: cmp bx,86
    jae .d
    call RTTN               ; the boundary with the next note: halfway (near enough to the geometric mean here)
    push ax
    inc bx
    call RTTN
    dec bx
    pop dx
    add ax,dx
    rcr ax,1
    cmp cx,ax
    jae .d
    inc bx
    jmp .l
.d: mov al,bl
    ret
RTTN:               ; bx = note 25 .. 86 -> ax = its period in 64ths of a sample at 4.5 kHz (an octave lower: twice)
    push bx
    push cx
    xor cl,cl
.o: cmp bx,75
    jae .t
    add bx,12
    inc cl
    jmp .o
.t: sub bx,75
    shl bx,1
    mov ax,[cs:bx+RTT]
    shl ax,cl
    pop cx
    pop bx
    ret

RTK: db 0
RTP: db 0
RTSH: db 0
RTW: dw 0
RTM: dw 0
RTPK: dw 0
RTS: dd 0
RTE: dd 0
RTA: dd 0
RTSUM: dd 0
RTT: dw 463,437,412,389,367,347,327,309,292,275,260,245   ; notes 75 .. 86: the period in 64ths of a sample at 4.5 kHz
RTNN: db 'C_C#D_D#E_F_F#G_G#A_A#B_'
S_RTR: db 'ROOT: REC',0
S_RTE: db 'ROOT: EMPTY',0
S_RTT: db 'ROOT: SHORT',0
S_RTN: db 'ROOT: NO PITCH',0
S_RTF: db 'ROOT: C_2',0
RTD equ LVBUF               ; d(t), t = 0 .. 127 (LVBUF is free once the samples are read)

%if ($-$$) > 0x3A0
%error the AUTO ROOT overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x404A
    times 0x400-($-$$) db 0x5a
