; ---------- RH46: STEP, the sequencer's fifth mode (MODE 80-95; its sector 91, fx/seqp2.mac): a step sequencer in the
; manner of the SH-101 and the KeyStep. Up to 64 steps of up to 4 notes each, recorded from the keyboard on SEQ IN and kept
; in a small voice of their own named SEQ STEPS (so they are saved and loaded with the bank). Playing is sector 91,
; recording sector 92 (the first part reads 92 while STEP REC is on): one sector would not hold both.
;   FZED 69 STEP REC: 64-127 records (turned on: a new sequence), below 64 plays. Recording: the notes held together make
;           a step when the last is let go (LATCH off), the notes heard as they are played; FZED 70 REST (rising past 64) adds a rest, FZED 71 TIE a step that
;           carries the one before on, FZED 72 BACK takes the last step away. The FZ shows STEP REC nn.
;   Playing: the steps in turn at RATE, each chord for GATE; a key held on SEQ IN transposes the sequence (from its first
;           note), and the last transposition stays when the key is let go. VELOCITY 0: as recorded. HUMAN VEL / TIME,
;           SEQ MOD, SEQ OUT (each step's place in the sequence) as the other modes; OUTPUT CUE / REVERSE do not apply.
; SEQ STEPS' words: 5153h ('SQ'), the length (0-64), the first note; then each step's three words: notes n0 n1 n2 n3 (FFh
; none), velocity, flags (1 tie, 2 rest).
%macro SQSTEPM 2            ; prefix, 5 playing (sector 91) / 6 recording (sector 92)
%1V: dd 0                   ; SEQ STEPS' first word (0: not found yet)
%1LEN: db 0                 ; its length, first note (FFh none yet)
%1BAS: db 0xff
%1B: times 6 db 0           ; a step: n0 n1 n2 n3 velocity flags
%1SR: db 0                  ; 1: SEQ STEPS looked for (once each time this sector is read)
%1NM: db 'SEQ STEPS   '
%if %2 == 5
%1TR: db 0                  ; the transposition (semitones)
%1NF: db 0                  ; the next step's flags
%else
%1CH: times 4 db 0xff       ; the chord being played, its notes, its velocity
%1CN: db 0
%1CV: db 0
%1PV: times 3 db 0xff       ; REST, TIE, BACK as last seen (FFh: not yet)
%1S1: db 'STEP REC 00',0
%1S2: db 'NO ROOM',0
%endif
%1FIND:             ; %1V = SEQ STEPS' first word (CF=1: there is none, %1V 0); %1LEN, %1BAS from its words
    xor ax,ax
    mov [%1V],ax
    mov [%1V+2],ax
    mov [%1LEN],al
    mov byte [%1BAS],0xff
    mov di,0x2288
    mov cx,64
.v: cmp word [di+0x10],0
    jz .n
    push di
    push cx
    lea si,[di+0xb2]
    mov di,%1NM
    mov cx,12
    push ds
    pop es
    repe cmpsb
    pop cx
    pop di
    jz .f
.n: add di,0xc0
    loop .v
    stc
    ret
.f: mov ax,[di+8]
    mov dx,[di+0xa]
    and dx,0x1f
    mov [%1V],ax
    mov [%1V+2],dx
    mov cx,3                ; the first three words
    mov di,%1B
    call LVRDX
    push ds
    pop es
    xor al,al
    mov ah,0xff
    cmp word [%1B],0x5153
    jnz .e
    mov al,[%1B+2]
    mov ah,[%1B+4]
.e: mov [%1LEN],al
    mov [%1BAS],ah
    clc
    ret

%if %2 == 5
%1RD:               ; step al into %1B (CF=1: no SEQ STEPS)
    cmp word [%1V],0
    jnz .h
    cmp word [%1V+2],0
    jnz .h
    stc
    ret
.h: mov ah,3
    mul ah
    add ax,3
    add ax,[%1V]
    mov dx,[%1V+2]
    adc dx,0
    mov cx,3
    mov di,%1B
    call LVRDX
    push ds
    pop es
    clc
    ret
%1PASS:             ; every pass: not recording; SEQ STEPS looked for once; a key held transposes from the first note
    mov byte [SQRF],0
    cmp byte [%1SR],0
    jnz .k
    mov byte [%1SR],1
    call %1FIND
.k: cmp byte [SQHN],0
    jz .r
    cmp byte [%1BAS],0xff
    jz .r
    mov al,[SQHK]
    mov cl,[SQHN]
    xor ch,ch
    mov si,SQHK
.lo: cmp al,[si]
    jbe .l1
    mov al,[si]
.l1: inc si
    loop .lo
    sub al,[%1BAS]
    mov [%1TR],al
.r: ret
%1DO:               ; a step: the chord, transposed (not while recording)
    cmp byte [SQP+17],64
    jae .r
    cmp byte [SQAI],0       ; the first step: SEQ STEPS looked for again (another bank may have been loaded)
    jnz .f
    call %1FIND
.f: mov cl,[%1LEN]
    or cl,cl
    jz .r
    mov al,[SQAI]           ; the step, and the one after it
    cmp al,cl
    jb .i
    xor al,al
.i: push ax
    mov ah,al
    inc ah
    cmp ah,cl
    jb .i2
    xor ah,ah
.i2: mov [SQAI],ah
    push ax                 ; (QV: this step's place in the sequence, for SEQ OUT)
    xor ah,ah
    shl ax,7
    div cl
    mov [QV],al
    pop ax
    mov al,ah               ; the next step's flags: a tie, so this step's notes carry on
    call %1RD
    pop ax
    jc .r
    mov dl,[%1B+5]          ; (kept apart: SQNOFF, SQMSG and the reads use bx)
    mov [%1NF],dl
    call %1RD
    test byte [%1B+5],1     ; a tie: the notes sounding carry on (no new gate unless the next is no tie)
    jnz .gt
    call SQNOFF
    test byte [%1B+5],2
    jnz .r
    xor si,si
.n: mov dl,[si+%1B]
    cmp dl,0xff
    jz .nn
    mov al,[%1TR]           ; + the transposition (a note past 0-127: left out)
    cbw
    xor dh,dh
    add ax,dx
    cmp ax,127
    ja .nn
    mov cl,[SQP+11]
    or cl,cl
    jnz .v
    mov cl,[%1B+4]
.v: push si
    call %1HV
    mov ah,0x90
    push ax
    call SQMSG
    pop ax
    pop si
    cmp byte [SQSN],0xff    ; the first note playing: the one whose gate counts down
    jnz .p
    mov [SQSN],al
    jmp short .nn
.p: mov [si+SQPN-1],al
.nn: inc si
    cmp si,4
    jb .n
.gt: call SQSTEP.gt
    test byte [%1NF],1
    jz .r
    mov word [SQOFC],0x7fff
.r: ret
%1MODE: stc
    ret
%else
%1MAKE:             ; a new SEQ STEPS: the edit voice's data, 200 words of its own, named; CF=1: no slot or memory
    mov di,0x2288
    mov cx,64
.v: cmp word [di+0x10],0
    jz .g
    add di,0xc0
    loop .v
    stc
    ret
.g: call L61DB              ; RH46d: the edit voice's sample start before: the FZ may move it to make room
    push word [si+8]
    push word [si+0xa]
    push di
    push word 0
    push word 208
    push word 0
    push di
    APIC 117,8
    pop di
    or bx,bx
    jz .a
    pop ax
    pop ax
    stc
    ret
.a: push word [di+8]        ; (the allocation's first word)
    push word [di+0xa]
    call L61DB
    add si,8
    push di
    add di,8
    mov cx,0xb8
    push ds
    pop es
    cld
    rep movsb
    pop di
    pop dx
    pop ax
    cmp word [di+0x10],0    ; (an empty edit voice: marked in use all the same)
    jnz .u
    mov word [di+0x10],0x1d7
.u: and dx,0x1f
    mov [%1V],ax
    mov [%1V+2],dx
    lea bx,[di+8]           ; start, loops: the first word; end: the 200th
    call %1SET
    lea bx,[di+0x14]
    mov cx,16
.s: call %1SET
    add bx,4
    loop .s
    add ax,199
    adc dx,0
    lea bx,[di+0xc]
    call %1SET
    mov si,%1NM
    lea di,[di+0xb2]
    mov cx,12
    rep movsb
    call L61DB              ; RH46d: moved: FZED's copies of its addresses (Loop Mode Original, the window) refreshed, as
    pop dx                  ; live FX does
    pop ax
    cmp ax,[si+8]
    jnz .mv
    cmp dx,[si+0xa]
    jz .k
.mv: call ADDREF
.k: clc
    ret
%1SET:              ; [bx] = dx:ax, its flags above bit 20 kept (keeps dx:ax, cx)
    push cx
    mov cx,[bx+2]
    and cx,0xffe0
    or cx,dx
    mov [bx],ax
    mov [bx+2],cx
    pop cx
    ret

%1WR:               ; cx words from LVBUF to SEQ STEPS' word bx
    mov ax,[%1V]
    mov dx,[%1V+2]
    add ax,bx
    adc dx,0
    call LVWR
    push ds
    pop es
    ret
%1HEAD:             ; SEQ STEPS' first three words from %1LEN, %1BAS
    mov word [LVBUF],0x5153
    mov al,[%1LEN]
    xor ah,ah
    mov [LVBUF+2],ax
    mov al,[%1BAS]
    mov [LVBUF+4],ax
    xor bx,bx
    mov cx,3
    jmp %1WR
%1ADD:              ; %1B as the next step (at most 64); then the length and the message
    mov al,[%1LEN]
    cmp al,64
    jae .m
    mov ah,3
    mul ah
    add ax,3
    mov bx,ax
    mov si,%1B
    mov di,LVBUF
    mov cx,6
    push ds
    pop es
    cld
    rep movsb
    mov cx,3
    call %1WR
    inc byte [%1LEN]
    call %1HEAD
.m: mov al,[%1LEN]
    mov di,%1S1+9
    call DEC2
    mov bx,%1S1
    jmp NMSGD

%1PASS:             ; every pass while recording: a new sequence when it starts; REST, TIE, BACK; the chord played
    mov si,SQP+18
    mov di,%1PV
    xor bx,bx               ; bl: the rises (bit 0 REST, 1 TIE, 2 BACK: from below 64 to 64 or more)
    mov cx,3
.e: lodsb
    mov ah,[di]
    mov [di],al
    inc di
    cmp ah,0xff
    jz .x
    cmp al,ah
    jz .x
    mov bh,1                ; (any change: STEP REC nn shown again, after the setting's own line)
    cmp al,64
    jb .x
    cmp ah,64
    jae .x
    or bl,0x08
.x: shr bl,1
    loop .e
    cmp byte [%1SR],0       ; SEQ STEPS looked for once each time this sector is read
    jnz .k
    mov byte [%1SR],1
    push bx
    call %1FIND
    pop bx
.k: cmp byte [SQRF],0       ; recording just started: a new sequence (a new SEQ STEPS if there is none)
    jnz .re
    mov byte [SQRF],1
    push bx
    call %1FIND             ; (looked for again: another bank may have been loaded)
    jnc .nw
    call %1MAKE
    jnc .nw
    pop bx
    mov bx,%1S2
    jmp NMSGD
.r: ret
.nw: mov byte [%1LEN],0
    mov byte [%1BAS],0xff
    mov byte [%1CN],0
    mov word [%1CH],0xffff
    mov word [%1CH+2],0xffff
    call %1HEAD
    call %1ADD.m
    pop bx
.re: mov ax,[%1V]
    or ax,[%1V+2]
    jz .r
    or bh,bh
    jz .rs
    push bx
    call %1ADD.m
    pop bx
.rs: test bl,1               ; REST
    jz .t
    push bx
    mov word [%1B],0xffff
    mov word [%1B+2],0xffff
    mov word [%1B+4],0x0200
    call %1ADD
    pop bx
.t: test bl,2               ; TIE
    jz .b
    push bx
    mov word [%1B],0xffff
    mov word [%1B+2],0xffff
    mov word [%1B+4],0x0100
    call %1ADD
    pop bx
.b: test bl,4               ; BACK
    jz .c
    cmp byte [%1LEN],0
    jz .c
    dec byte [%1LEN]
    call %1HEAD
    call %1ADD.m
.c: mov cl,[SQHN]           ; the chord: every key held since the last time none was, up to 4
    or cl,cl
    jz .up
    xor ch,ch
    mov si,SQHK
.h: lodsb
    mov di,%1CH
    push cx
    mov cx,4
    push ds
    pop es
    repne scasb
    pop cx
    jz .hn
    mov bl,[%1CN]
    cmp bl,4
    jae .hn
    xor bh,bh
    mov [bx+%1CH],al
    mov [bx+SQSN],al        ; heard while it is recorded (SQNOFF lets it go)
    push cx
    push si
    mov cl,[SQLV]
    mov ah,0x90
    call SQMSG
    pop si
    pop cx
    mov word [SQOFC],0x7fff
    inc byte [%1CN]
.hn: loop .h
    mov al,[SQLV]
    mov [%1CV],al
    ret
.up: cmp byte [%1CN],0      ; all let go: the chord is the next step
    jz .r
    mov ax,[%1CH]
    mov [%1B],ax
    mov ax,[%1CH+2]
    mov [%1B+2],ax
    mov al,[%1CV]
    mov ah,0
    mov [%1B+4],ax
    cmp byte [%1BAS],0xff   ; the first note: the lowest of the first chord
    jnz .ad
    mov al,0xff
    mov si,%1CH
    mov cx,4
.lw: cmp al,[si]
    jbe .lw1
    mov al,[si]
.lw1: inc si
    loop .lw
    mov [%1BAS],al
.ad: mov byte [%1CN],0
    mov word [%1CH],0xffff
    mov word [%1CH+2],0xffff
    call SQNOFF
    jmp %1ADD

%1DO:
%1MODE: stc
    ret
%endif
%endmacro
