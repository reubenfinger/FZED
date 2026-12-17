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
%macro SQSTEPM 2            ; prefix, 5 playing (sector 91) / 6 recording, editing (sector 92) / 7 making, deleting, clearing (93)
%1V: dd 0                   ; SEQ STEPS' first word (0: not found yet)
%1LEN: db 0                 ; its length, first note (FFh none yet)
%1BAS: db 0xff
%1B: times 6 db 0           ; a step: n0 n1 n2 n3 velocity flags
%1SR: db 0                  ; 1: SEQ STEPS looked for (once each time this sector is read)
%1NM: db 'SEQ STEPS   '
%if %2 == 5
%1TR: db 0                  ; the transposition (semitones)
%1NF: db 0                  ; the next step's flags
%endif
%if %2 >= 6
%1CAP: db 64                ; room for 64 steps (5153h) or 128 (5154h)
%endif
%if %2 == 6
%1CH: times 4 db 0xff       ; the chord being played, its notes, its velocity
%1CN: db 0
%1CV: db 0
%1Z6: db 0xff               ; P6, P8 zones and P7 as last seen (FFh: not yet)
%1Z8: db 0xff
%1P7: db 0xff
%1HT: dw 0xffff             ; P8 held at CLEAR since (40Ah), the thirds of a second counted
%1HS: db 0
%1S1: db 'STEP REC 000',0
%1S2: db 'STEP FULL',0
%1S3: db 'CLEAR 1',0
%endif
%if %2 == 7
%1S2: db 'NO ROOM',0
%1S6: db 'STEPS CLEARED',0
%endif
%if %2 == 8
%1S1: db 'STEP REC 000',0
%1S5: db 'REST',0,'TIE',0,0
%1NT: db 'C C#D D#E F F#G G#A A#B '
%1SD: times 20 db 0
%1S7: db 'STEP DELETED',0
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
    mov cx,[%1B]
    or cl,7
    cmp cx,0x5157           ; (5153h: room for 64 steps; RH46e 5154h: 128)
    jnz .e
%if %2 >= 6
    mov byte [%1CAP],64
    test byte [%1B],4
    jz .c
    mov byte [%1CAP],128
.c:
%endif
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
%1PASS:             ; every pass: STEP REC on: sector 92 next; SEQ STEPS looked for once; a key held transposes
    mov byte [SQRF],0
    cmp byte [SQP+17],64
    jb .p
    mov byte [SQRF],1
.p:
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
    call %1NOT
    pop ax
    pop si
    cmp byte [SQSN],0xff    ; the first note playing: the one whose gate counts down
    jnz .p
    mov [SQSN],al
    jmp short .nn
.p: mov [si+SQPN-1],al
    inc byte [%1NC]         ; (RH46g: its note off comes from SQPOFF, not counted there: counted now)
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
%endif
%if %2 >= 6
%1WR:               ; cx words from LVBUF to SEQ STEPS' word bx
    mov ax,[%1V]
    mov dx,[%1V+2]
    add ax,bx
    adc dx,0
    call LVWR
    push ds
    pop es
    ret
%1HEAD:             ; SEQ STEPS' first three words from %1LEN, %1BAS (5154h: room for 128 steps, 5153h: 64)
    mov ax,0x5153
    cmp byte [%1CAP],64
    jz .h
    inc ax
.h: mov [LVBUF],ax
    mov al,[%1LEN]
    xor ah,ah
    mov [LVBUF+2],ax
    mov al,[%1BAS]
    mov [LVBUF+4],ax
    xor bx,bx
    mov cx,3
    jmp %1WR
%endif
%if %2 == 6
%1PASS:             ; every pass while recording: P6 STEP TYPE (FZED 70), P7 POSITION (71), P8 DELETE (72); the chord played
    cmp byte [SQP+17],64
    jae .on
    mov word [LCDP],0       ; STEP REC off: playing (sector 91) next pass (no message left pointing in here)
    mov byte [SQRF],0
.r: ret
.on: cmp byte [%1SR],0       ; SEQ STEPS looked for once each time this sector is read
    jnz .k
    mov byte [%1SR],1
    call %1FIND
    jnc .sh
    mov word [LCDP],0       ; none: sector 93 makes it
    mov byte [SQRF],0x06
    ret
.sh: test byte [SQRF],0x10  ; (back from sector 93 / 94: their message stays)
    mov byte [SQRF],1
    jnz .k
    call %1MSG
.k: mov al,[SQP+18]         ; P6: REST below 16 / NOTE 48-79 / TIE 112 up, a rest or tie each time one is reached
    call %1ZN
    mov ah,[%1Z6]
    mov [%1Z6],al
    cmp al,ah
    jz .p7
    cmp ah,0xff
    jz .p7
    mov word [%1B],0xffff
    mov word [%1B+2],0xffff
    mov word [%1B+4],0x0200
    or al,al
    jz .pt
    cmp al,4
    jnz .m6
    mov byte [%1B+5],1
.pt: call %1PUT
    jmp .p7
.m6: call %1MSG              ; (any other change: the length shown again, over the setting's own line)
.p7: mov al,[SQP+19]         ; P7: the step (0-126) or END (127): shown when it changes (by sector 94)
    mov ah,[%1P7]
    mov [%1P7],al
    cmp al,ah
    jz .p8
    cmp ah,0xff
    jz .p8
    mov bl,0x07
    jmp .op
.p8: mov al,[SQP+20]         ; P8: DELETE below 16 (the step at P7, or the last); 112 up held 3 s: CLEAR
    call %1ZN
    mov ah,[%1Z8]
    mov [%1Z8],al
    cmp al,4
    jz .cl
    mov word [%1HT],0xffff  ; (not held: the count starts again)
    cmp al,ah
    jz .c
    cmp ah,0xff
    jz .c
    or al,al
    jnz .m8
    mov bl,0x0b             ; delete: sector 94
    jmp .op
.m8: call %1MSG
    jmp .c
.cl: cmp ah,0xff
    jnz .cl0
    mov word [%1HT],0xfffe  ; (still held after a sector read, a clear just done: let go first)
.cl0: cmp word [%1HT],0xfffe
    jz .c
    mov ax,[0x40a]           ; held: 'CLEAR 1', '2' after a second, '3' after two, cleared after three
    cmp word [%1HT],0xffff
    jnz .cl2
    mov [%1HT],ax
    mov byte [%1HS],0
    jmp short .sc
.cl2: sub ax,[%1HT]
    cmp ax,0x8000           ; (a third of a second: 32768 units)
    jb .c
    add word [%1HT],0x8000
    inc byte [%1HS]
    cmp byte [%1HS],9
    jae .clr
.sc: mov al,[%1HS]
    mov bl,3
    xor ah,ah
    div bl
    add al,'1'
    mov [%1S3+6],al
    mov bx,%1S3
    call NMSGD
    jmp .c
.clr: mov bl,0x0e            ; clear: sector 93
.op: mov word [LCDP],0
    mov [SQRF],bl
    ret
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
.up: cmp byte [%1CN],0      ; all let go: the chord is a step
    jz .r
    mov si,%1CH
    mov di,%1B
    push ds
    pop es
    movsw
    movsw
    mov al,[%1CV]
    mov ah,0
    stosw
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
%1PUT:              ; %1B at P7's step (then P7 moves on, END after the last) or after the last (P7 END); the message
    mov al,[SQP+19]
    cmp al,127
    jz .e
    cmp al,[%1LEN]
    jb .w
.e: mov al,[%1LEN]          ; (END: a new step, if there is room)
    cmp al,[%1CAP]
    jae %1MSG.f
    inc byte [%1LEN]
    mov byte [SQP+19],127
    jmp short .w2
.w: inc byte [SQP+19]
    mov ah,[SQP+19]
    cmp ah,[%1LEN]
    jb .w2
    mov byte [SQP+19],127
.w2: mov ah,[SQP+19]
    mov [%1P7],ah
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
    call %1HEAD
%1MSG:              ; 'STEP REC nnn' (the length)
    mov al,[%1LEN]
    mov di,%1S1+9
    call DEC3
    mov bx,%1S1
    jmp NMSGD
.f: mov bx,%1S2             ; 'STEP FULL'
    jmp NMSGD
%1ZN:               ; al (0-127) -> its zone 0-4 (below 16, 16-47, 48-79, 80-111, 112 up)
    add al,16
    mov cl,5
    shr al,cl
    ret
%1DO:
%1MODE: stc
    ret
%endif
%if %2 == 7
%1SET:              ; [bx] = dx:ax, its flags above bit 20 kept (keeps dx:ax, cx)
    push cx
    mov cx,[bx+2]
    and cx,0xffe0
    or cx,dx
    mov [bx],ax
    mov [bx+2],cx
    pop cx
    ret
%1PASS:             ; one job asked for by sector 92 (SQRF bits 2-3: 1 make SEQ STEPS, 3 clear), then
    mov al,[SQRF]           ; back to sector 92 (only while STEP REC is on)
    mov byte [SQRF],0x11    ; (back to 92, which leaves this message)
    cmp byte [SQP+17],64
    jae .j
    mov byte [SQRF],0
    ret
.j: shr al,1
    shr al,1
    and al,3
    push ax
    call %1FIND
    pop ax
    cmp al,1
    jz %1MAKE
    jc .r                   ; (no SEQ STEPS)
    cmp al,3
    jnz .r
    mov byte [%1LEN],0      ; clear
    mov byte [%1BAS],0xff
    mov byte [SQP+19],127
    call %1HEAD
    mov bx,%1S6
    jmp NMSG
.r: ret
%1MAKE:             ; a new SEQ STEPS, room for 128 steps: the edit voice's settings, 400 words of its own, named
    mov byte [%1CAP],128
    mov di,0x2288
    mov cx,64
.v: cmp word [di+0x10],0
    jz .g
    add di,0xc0
    loop .v
.nr: mov bx,%1S2
    jmp NMSG
.g: call L61DB              ; RH46d: the edit voice's sample start before: the FZ may move it to make room
    push word [si+8]
    push word [si+0xa]
    push di
    push word 0
    push word 400
    push word 0
    push di
    APIC 117,8
    pop di
    or bx,bx
    jz .a
    pop ax
    pop ax
    jmp short .nr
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
    lea bx,[di+8]           ; start, loops: the first word; end: the 392nd
    call %1SET
    lea bx,[di+0x14]
    mov cx,16
.s: call %1SET
    add bx,4
    loop .s
    add ax,391
    adc dx,0
    lea bx,[di+0xc]
    call %1SET
    mov si,%1NM
    lea di,[di+0xb2]
    mov cx,12
    rep movsb
    mov byte [%1LEN],0
    mov byte [%1BAS],0xff
    call %1HEAD
    call L61DB              ; RH46d: moved: FZED's copies of its addresses (Loop Mode Original, the window) refreshed, as
    pop dx                  ; live FX does
    pop ax
    cmp ax,[si+8]
    jnz .mv
    cmp dx,[si+0xa]
    jz .k
.mv: call ADDREF
.k: mov byte [SQRF],1       ; (92 shows STEP REC 000)
    ret
%1DO:
%1MODE: stc
    ret
%endif
%if %2 == 8
%1PASS:             ; one job asked for by sector 92 (SQRF bits 2-3: 1 show P7's step, 2 delete it), then back to 92
    mov al,[SQRF]
    mov byte [SQRF],0x11    ; (back to 92, which leaves this message)
    cmp byte [SQP+17],64
    jae .j
    mov byte [SQRF],0
    ret
.j: push ax
    call %1FIND
    pop ax
    jnc .k
    ret
.k: and al,0x0c
    cmp al,8
    jz %1DEL
    mov al,[SQP+19]
%1SHOW:             ; P7's step: 'nnn C4 E4 G4' / 'nnn REST' / 'nnn TIE'; END: 'STEP REC nnn' (the length)
    cmp al,127
    jz .en
    cmp al,[%1LEN]
    jb .s
.en: mov al,[%1LEN]          ; (END: the length)
    mov di,%1S1+9
    call DEC3
    mov bx,%1S1
    jmp NMSG
.s: push ax
    mov ah,3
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
    pop ax
    inc ax
    mov di,%1SD
    call DEC3
    mov byte [%1SD+3],' '
    mov di,%1SD+4
    mov si,%1S5             ; 'REST' / 'TIE'
    test byte [%1B+5],2
    jnz .t
    mov si,%1S5+5
    test byte [%1B+5],1
    jnz .t
    xor si,si
.n: mov al,[si+%1B]         ; each note: C .. B, # if sharp, the octave (60 = C4)
    cmp al,0xff
    jz .nn
    xor ah,ah
    mov bl,12
    div bl
    mov bl,ah
    xor bh,bh
    shl bx,1
    mov cx,[bx+%1NT]
    mov [di],cl
    inc di
    cmp ch,' '
    jz .o
    mov [di],ch
    inc di
.o: add al,'0'-1
    stosb
    mov byte [di],' '
    inc di
.nn: inc si
    cmp si,4
    jb .n
    mov byte [di],0
    jmp short .m
.t: movsw
    movsw
    movsb
.m: mov bx,%1SD
    jmp NMSG
%1DEL:              ; P7's step (END: the last) taken away, the steps after it closed up
    mov cl,[%1LEN]
    or cl,cl
    jz .r
    dec cl
    mov al,[SQP+19]
    cmp al,cl
    jb .a
    mov al,cl
    mov byte [SQP+19],127
.a: mov [%1LEN],cl
    sub cl,al               ; steps after it: cl, moved a step down, one at a time
    mov bl,al
.l: or cl,cl
    jz .d
    push cx
    push bx
    mov al,bl
    inc al
    mov ah,3
    mul ah
    add ax,3
    add ax,[%1V]
    mov dx,[%1V+2]
    adc dx,0
    mov cx,3
    mov di,LVBUF
    call LVRDX
    push ds
    pop es
    pop bx
    push bx
    mov al,bl
    mov ah,3
    mul ah
    add ax,3
    mov bx,ax
    mov cx,3
    call %1WR
    pop bx
    pop cx
    inc bl
    dec cl
    jmp short .l
.d: call %1HEAD
    mov bx,%1S7
    jmp NMSG
.r: ret
%1DO:
%1MODE: stc
    ret
%endif
%endmacro
