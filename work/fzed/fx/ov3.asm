; ---------- PERF40F tools overlay 2: disk sector 47, loaded into D400h by OVCALL like sector 46 (signature 402Fh at
; D400h and D7BEh). COPY VOICE (moved here from the resident code); PERF40L: STRETCH moved to tools overlay 4 (sector 49). Code that makes FZ calls comes first, so
; it stays below the FZ-call stack (DBFEh downwards).
    dw 0x402F
                            ; (strings used after FZ calls sit low: the FZ-call stack can reach this area's top)
S_DU: db 'UNUSED DELETED ',0
S_SHR: db 'VOICE IS SHARED',0
DELUN:              ; CC100 DELETE UNUSED (>= 120 once per arm; below 64 re-arms): the FZ cuts the wave to start..end
    cmp al,64
    jae .d1
    mov byte [DARM],0
    ret
.d1: cmp al,120
    jb .r
    cmp byte [DARM],0
    jnz .r
    mov byte [DARM],1
    call CHOK
    jc .r
    call SHARED             ; PERF40A: the FZ would cut the wave another voice plays
    jnz .d2
    mov bx,S_SHR
    jmp NMSG
.d2: push word 0
    push si
    APIC 170,4              ; FZ: delete unused part of this voice
    call L61DB
    call ADDREF
    mov bx,S_DU
    jmp NMSG
.r: ret

COPYV:              ; 126 COPY VOICE (rising edge to >= 120): the edit voice into the first empty voice, sharing its
    cmp al,64               ; wave memory as the FZ's own COPY VOICE does; the copy becomes the edit voice
    jae .h
    and byte [CPARM],0x80   ; (bit 7 is the per-slice mode)
    ret
.h: cmp al,120
    jb .r
    test byte [CPARM],1
    jnz .r
    or byte [CPARM],1
    cmp byte [BKON],0
    jnz .r
    call L61DB
    cmp word [si+0x10],0
    jnz .go
    mov bx,S_VE
    jmp NMSG
.go: push si
    mov byte [ADDV],0       ; NEW VOICE does the checks, the choice and the switch
    mov al,127
    call NEWVOICE
    pop di
    call L61DB
    cmp si,di
    jz .r                   ; not done (its message says why)
    push si
    push ds
    pop es
    cld
    xchg si,di
    mov cx,0xc0
    rep movsb
    pop si
    mov byte [RETN],1       ; keep the copied sound
    call PSETUP
    mov byte [RETN],0
    jmp STAT2               ; PERF40H: line 2 shows the copy
.r: ret

NVSCAN:             ; FZED41C (from NEWVOICE, fx4m.asm): first empty voice, then switch to it
    mov al,[RST]            ; RH18 (from NEWVOICE, for room): not while recording
    or al,al
    jz .s0
    cmp al,3                ; PERF39D: 4 = DONE (a finished recording) is not busy
    ja .s0
    mov bx,S_RS
    jmp NMSG
.s0: mov si,0x2288
    xor bx,bx
.scan: cmp word [si+0x10],0
    jz .found
    add si,0xc0
    inc bx
    cmp bx,64
    jb .scan
    mov bx,S_NEVF
    jmp NMSG
.found:
    push si
    call LVOFF              ; PERF39D: live FX released, slices stop, back to the voice
    mov byte [CHPLAY],0
    call VDIRECT
    pop si
    mov [0xe04],si
    mov word [0xe06],0
    mov [0xe02],bx
    mov [RV],si
    mov [CURV],si
    mov byte [RETN],0
    call PSETUP
    jmp STAT2               ; PERF40H: line 2 shows the new voice


STRET2:             ; PERF40L: STRETCH-style controls kept in this overlay (from tools overlay 4): 6 CHOP INTO, 7 CAPTURE ON,
    mov bl,[STSEL]          ; 10 slices' filter / envelopes / LFO 1
    cmp bl,10
    jz PERSL
    cmp bl,6
    jz CHINTO
    cmp bl,9
    jz STOFF
    cmp bl,7
    jz CAPIN
    ret
STOFF:              ; PERF40M (from tools overlay 4): STRETCH OFF: the loops as before STRETCH (loop points as edited,
    and byte [STSU],0x7f    ; loop times and sustain / end from PERF's copy), and its start if LEAD-IN CUT moved it
    call L61DB
    cmp byte [STMV],0
    jz .n
    mov byte [STMV],0
    mov ax,[si+8]
    cmp ax,[si+0x14]
    jnz .n
    mov al,[si+0xa]
    xor al,[si+0x16]
    and al,0x1f
    jnz .n
    mov ax,[STRS]
    mov [si+8],ax
    mov al,[STRSH]
    and byte [si+0xa],0xe0
    or [si+0xa],al
.n: push si
    lea di,[si+0x54]
    mov si,BUF+0x40
    mov cx,16
    call MOVB
    pop si
    call ..@ORGKEEP         ; as loop mode ORIGINAL (sustain / end loop, loop times, trace / skip) but the loop points
                            ; are the ones edited before STRETCH, not the voice's set-up copy
    mov bx,S_STO
    jmp NMSG
S_STO: db 'STRETCH OFF    ',0
PERSL:              ; PERF40G: >= 64 per slice (edits to filter / envelopes / LFO 1 go to the slice chosen with SLICE);
    cmp al,64               ; < 64 shared: the source's are copied to every slice again (start over)
    jb .sh
    or byte [CPARM],0x80
    mov bx,S_PSO
    jmp NMSG
.sh: test byte [CPARM],0x80
    jz .r
    and byte [CPARM],0x7f
    mov si,[CHOWN]
    or si,si
    jz .m
    call CHPROP
.m: mov bx,S_PSS
    jmp NMSG
.r: ret

CAPIN: cmp al,64           ; PERF40K: >= 64 capture mode. A jump, not a call: the capture overlay replaces this one in D400h
    jb .r
    jmp CAPGO
.r: ret
CHINTO:             ; PERF40J: < 64 new chops go into their own CHOP bank, >= 64 into the bank being built (target)
    xor ah,ah
    mov bx,S_CI0
    cmp al,64
    jb .s
    inc ah
    mov bx,S_CI1
.s: mov [CHTO],ah
    jmp NMSG

S_PSO: db 'SLICES: OWN F/E',0
S_CI0: db 'CHOP INTO: OWN  ',0
S_CI1: db 'CHOP INTO TARGET',0
S_PSS: db 'SLICES: SHARED ',0
; RH41: SLTOOL and its strings from tools overlay 1 (fx/ov2.asm), NOTE3 / NOTET (fx/tools40.asm) and S_NEVF (fx/multi.asm),
; for room: CHSLICE and CHFIN went to their own overlay (sector 72, fx/ov24.asm)
SLTOOL:             ; 122 SLICE, 123 move it, 124 its lowest key, 125 its highest key, 127 its output (bl), value al
    mov cl,[CHCNT]
    or cl,cl
    jz .r
    cmp bl,127
    jnz .k1
    call .sb                ; 127 SLICE OUTPUT: this slice only (OFF / 1-8, as parameter 121)
    push bx
    call OUTB
    pop bx
    mov [bx+0x182],ah
    mov al,[SLSEL]
    inc ax
    mov di,S_SO+2
    call DEC2
    mov bx,S_SO
    jmp OUTM
.k1:
    cmp bl,122
    jnz .k
    mov cl,[CHN]            ; 122 SLICE: 0-127 over the slice count asked for (CC99), as Gills shows it
    mul cl
    shl ax,1
    cmp ah,[CHCNT]
    jae .nm
    mov [SLSEL],ah
    jmp .show
.nm: mov al,ah              ; (a transient chop found fewer: that slice wasn't made)
    inc ax
    mov di,S_NM+2
    call DEC2
    mov bx,S_NM
    jmp NMSG
.k: mov dh,bl
    call .sb
    and al,0x7f
    mov dl,66               ; 125: highest = original + value (semitones)
    cmp dh,124
    jb .mv
    mov ah,[bx+0x102]       ; PERF40E: 124 / 125 are semitones from the original key (Gills sends 0-24)
    ja .hi
    neg al                  ; 124: lowest = original - value
    inc dx
.hi: add al,ah
    jmp .set
.mv: mov ah,al              ; 123: move the slice, keeping its width (original key = the value)
    sub ah,[bx+0x102]
    add [bx+2],ah
    add [bx+0x42],ah
    mov dl,68
.set: call BKKEY.set        ; store and keep lowest <= original <= highest, within 3 octaves
    shl di,1                ; the slice voice takes the same keys (the FZ ignores keys outside a voice's range)
    mov si,[di+CHV]
    mov al,[bx+2]
    mov [si+0xae],al
    mov al,[bx+0x42]
    mov [si+0xaf],al
    mov al,[bx+0x102]
    mov [si+0xb0],al
.show: call .sb             ; 'SL01 C_2-C_2-C_2' (PERF40H: note names): slice, lowest, original, highest (DEC3 uses bx)
    mov si,bx
    mov al,[SLSEL]
    inc ax
    mov di,S_SL+2
    call DEC2
    mov al,[si+0x42]
    mov di,S_SL+5
    call NOTE3
    mov al,[si+0x102]
    mov di,S_SL+9
    call NOTE3
    mov al,[si+2]
    mov di,S_SL+13
    call NOTE3
    mov bx,S_SL
    jmp NMSG
.r: ret
.sb: mov bl,[SLSEL]         ; bx = CHOP bank + slice, di = slice (kept inside the chop)
    xor bh,bh
    cmp bl,[CHCNT]
    jb .sb1
    mov bl,[CHCNT]
    dec bx
    mov [SLSEL],bl
.sb1: mov di,bx
    call ADDCB              ; (PERF40J: this chop's places)
    nop
    ret
S_SL:  db 'SL00 C_2-C_2-C_2',0
S_SO:  db 'SL00 ->OFF      ',0
S_NM:  db 'SL00 NOT MADE   ',0
NOTE3:              ; PERF40H: al = key -> 3 characters at [di]: 'C_2', 'C#2' (36 = C2, as Casio); octave -1 'C-1' / 'C#-'
    xor ah,ah
    mov bl,12
    div bl
    mov bl,ah
    xor bh,bh
    shl bx,1
    mov bx,[cs:bx+NOTET]
    mov [di],bx
    dec al
    js .m
    add al,'0'
    mov [di+2],al
    ret
.m: mov byte [di+2],'-'
    cmp bh,'_'
    jnz .r
    mov word [di+1],'-1'
.r: ret
NOTET: db 'C_C#D_D#E_F_F#G_G#A_A#B_'
S_NEVF: db 'NO EMPTY VOICE',0

%if ($-$$) > 0x3BE
%error tools overlay 2 reaches its end signature (D7BEh) (FZED41K: it keeps no scratch at D7A0h, so the code may go on to it)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x402F
    times 0x400-($-$$) db 0x5a
