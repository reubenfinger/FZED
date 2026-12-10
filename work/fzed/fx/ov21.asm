; ---------- RH28b: the filter overlay, disk sector 69 (signature 4045h at D400h and D7BEh), loaded into D400h-D7BFh through
; OVCALL from FXONE: FILTER (FX mode 8) is render-only now (its live engine, the chase / sweep map and its matrix mapping
; went, for room: about 2 KB of the code sectors at DC00h). What is here is PERF38's render, unchanged:
; ---------- PERF38: state-variable filter (FX mode 8 = CC112 94-110)
; Chamberlin SVF after the Ksoloti object filter/multimode svf m; fixed point as tested in work/perf_build/svf_test.
; CC94 type (0-42 low-pass, 43-85 band-pass, 86-127 high-pass), CC115 cutoff, CC116 resonance, CC117 mix.
SVF equ 0xC360              ; f (= 2 x f/2), Q15
SVD equ 0xC362              ; damping, Q15
SVIN equ 0xC364             ; input gain, Q15 (band-pass: damping; low/high-pass: sqrt(2 damping)/2)
SVT equ 0xC366              ; 0 low-pass, 1 band-pass, 2 high-pass
SVLL equ 0xC368             ; low  fraction (integer part SVLH)
SVBL equ 0xC36A             ; band fraction (integer part SVBH)
SVLH equ 0xC36C
SVBH equ 0xC36E
SVDRY equ 0xC392
SVTMP equ 0xC3DA            ; 4 bytes
SVA equ 0xDBF0              ; range: from (dword)
SVE equ 0xDBF4              ;        to (dword)
SVWF equ 0xDBF8             ; 1 = write the result back
SVN equ 0xDBFA
SVLS equ 0xDBFC             ; (spare)

%macro SVSAT32 2
    jno %%ok
    or %2,%2
    js %%pos
    mov %2,0x8000
    mov word %1,0
    jmp %%ok
%%pos: mov %2,0x7fff
    mov word %1,0xffff
%%ok:
%endmacro
%macro SVSAT16 1
    jno %%ok
    or %1,%1
    js %%pos
    mov %1,0x8000
    jmp %%ok
%%pos: mov %1,0x7fff
%%ok:
%endmacro

    dw 0x4045
SVGO:               ; FXONE: voice si through the filter with the CC settings now
    push si                 ; RH46: the cutoff table (sector 87) into THT (BE00h; SVFT = BE02h): the live FX curve and the
    push word 0             ; sequencer's second part are built / read again when next needed
    push word 0xbe00
    push word 87
    APIC 0xbf,6
    pop si
    mov byte [CVAL],0
    mov byte [RSHC],0
    mov al,[FXDF]           ; RH45b: CC114 MODEL 32-127: a character filter's sector (82 LADDER, 83 MS-20, 84 SEM;
    and al,0x60             ; fx/chflt.asm), its entry at +20h
    jz .sv
    mov cl,5
    shr al,cl
    add al,81
    mov ah,0x40
    push word 0xD420
    push ax
    jmp OVCALL
.sv: push si
    call SVPAR
    pop si
    jmp SVRONE
SVK8:               ; cx words at es:si through the filter (state SVLL/SVBL/SVLH/SVBH), mix with CC117
    mov al,[SVT]            ; the loop is patched for this call: output (low / band / high) and mix on / off
    mov ah,0xc7             ; mov ax,di
    cmp al,1
    jb .tp
    mov ah,0xc5             ; mov ax,bp
    jz .tp
    mov ah,0xc3             ; mov ax,bx
.tp: mov [cs:.ty+1],ah
    mov ax,0x9090           ; mix: fall into it
    cmp word [FXW],16384
    jnz .tm
    mov ax,((.st-.mx-2)<<8)|0xeb   ; no mix: jmp short .st
.tm: mov [cs:.mx],ax
    mov di,[SVLH]
    mov bp,[SVBH]
    jmp short .l
.l: mov ax,[es:si]
    mov [SVDRY],ax
    imul word [SVIN]
    shl ax,1
    rcl dx,1
    mov bx,dx               ; scaled input (6 dB headroom included)
    mov ax,bp
    imul word [SVD]
    shl ax,1
    rcl dx,1                ; dx = damping * band
    sub bx,dx               ; notch = in - 2 * damping * band (saturating)
    SVSAT16 bx
    sub bx,dx
    SVSAT16 bx
    mov ax,bp
    imul word [SVF]         ; SVF = 2f/2 (Q15): one doubling here
    shl ax,1
    rcl dx,1
    add [SVLL],ax           ; low += 2f * band
    adc di,dx
    SVSAT32 [SVLL],di
    sub bx,di               ; high = notch - low
    SVSAT16 bx
    mov ax,bx
    imul word [SVF]
    shl ax,1
    rcl dx,1
    add [SVBL],ax           ; band += 2f * high
    adc bp,dx
    SVSAT32 [SVBL],bp
.ty: db 0x8b,0xc7           ; mov ax,di (patched: 8B C7 di, C5 bp, C3 bx)
    add ax,ax               ; undo the headroom
    SVSAT16 ax
.mx: dw 0x9090              ; (patched: nop nop / jmp short .st)
    mov bx,[SVDRY]          ; out = dry + ((wet - dry) * FXW >> 14)
    sub ax,bx
    jo .o
    imul word [FXW]
.j: shl ax,1
    rcl dx,1
    shl ax,1
    rcl dx,1
    add dx,bx
    mov ax,dx
.st: mov [es:si],ax
    add si,2
    dec cx
    jz .x
    jmp .l
.x: mov [SVLH],di
    mov [SVBH],bp
    ret
.o: call MIXOV
    jmp .j

SVPAR:              ; coefficients from CC94 (type), CC115 (cutoff), CC116 (resonance)
    mov bl,[FXIN]
    and bx,0x7f
    shl bx,1
    mov ax,[cs:bx+SVFT]
    add ax,ax               ; stored doubled (max 26656)
    mov [SVF],ax
    mov al,[FXOUT]          ; A = 0.837 - 0.708 r/127 (Q15): damping A^2 runs Q 0.7 ... Q 30
    and ax,0x7f
    mov cx,23200
    mul cx
    mov cx,127
    div cx
    mov cx,27427
    sub cx,ax
    mov ax,cx
    mul cx
    shl ax,1
    rcl dx,1
    mov [SVD],dx
    mov ax,cx               ; sqrt(2 damping)/2 = A * 0.7071
    mov dx,23170
    mul dx
    shl ax,1
    rcl dx,1
    mov bx,dx
    mov al,[FXRF]
    mov ah,2
    cmp al,86
    jae .t
    mov ah,1
    mov bx,[SVD]
    cmp al,43
    jae .t
    mov ah,0
    mov ax,cx
    mov dx,23170
    mul dx
    shl ax,1
    rcl dx,1
    mov bx,dx
    mov ah,0
.t: mov [SVT],ah
    mov [SVIN],bx
    ret

SVCLR:              ; filter state = 0
    xor ax,ax
    mov [SVLL],ax
    mov [SVBL],ax
    mov [SVLH],ax
    mov [SVBH],ax
    ret

SVRANGE:            ; words SVA..SVE of the wave through the filter, 128 at a time (written back when SVWF)
.c: mov ax,[SVE]
    mov dx,[SVE+2]
    sub ax,[SVA]
    sbb dx,[SVA+2]
    jc .x
    mov cx,ax
    or ax,dx
    jz .x
    or dx,dx
    jnz .big
    cmp cx,128
    jbe .n
.big: mov cx,128
.n: mov [SVN],cx
    mov ax,[SVA]
    mov dx,[SVA+2]
    mov di,LVBUF
    call LVRDX
    push es
    push ds
    pop es
    mov si,LVBUF
    mov cx,[SVN]
    call SVK8
    pop es
    cmp byte [SVWF],0
    jz .nw
    mov ax,[SVA]
    mov dx,[SVA+2]
    mov cx,[SVN]
    call LVWR
    mov ax,[SVN]
    add [FXN],ax
    adc word [FXN+2],0
    call FXTICK
.nw: mov ax,[SVN]
    add [SVA],ax
    adc word [SVA+2],0
    jmp .c
.x: push ds
    pop es
    ret

SVLOOP:             ; voice si: CF=0 and SVA..SVE = its sustain loop when it plays one inside start..end
    mov bl,[si+0x12]
    cmp bl,8
    jae .no
    xor bh,bh
    shl bx,2
    mov ax,[bx+si+0x14]
    mov dx,[bx+si+0x16]
    and dx,0x1f
    mov [SVA],ax
    mov [SVA+2],dx
    mov ax,[bx+si+0x34]
    mov dx,[bx+si+0x36]
    and dx,0x1f
    mov [SVE],ax
    mov [SVE+2],dx
    sub ax,[SVA]            ; end > start
    sbb dx,[SVA+2]
    jc .no
    or ax,dx
    jz .no
    mov ax,[SVA]            ; start >= voice start
    mov dx,[SVA+2]
    mov cx,[si+0xa]
    and cx,0x1f
    sub ax,[si+8]
    sbb dx,cx
    jc .no
    mov ax,[si+0xc]         ; voice end >= end
    mov dx,[si+0xe]
    and dx,0x1f
    sub ax,[SVE]
    sbb dx,[SVE+2]
    jc .no
    clc
    ret
.no: stc
    ret

SVRONE:             ; render voice si: start..loop from silence, loop settled twice, loop..end from the settled state
    call SVCLR
    push si
    call SVLOOP
    pop si
    jc .plain
    push word [SVA]         ; loop start / end
    push word [SVA+2]
    push word [SVE]
    push word [SVE+2]
    mov ax,[SVA]            ; 1: start..loop start, written
    mov dx,[SVA+2]
    mov [SVE],ax
    mov [SVE+2],dx
    mov ax,[si+8]
    mov dx,[si+0xa]
    and dx,0x1f
    mov [SVA],ax
    mov [SVA+2],dx
    mov byte [SVWF],1
    push si
    call SVRANGE
    pop si
    pop word [SVE+2]
    pop word [SVE]
    pop word [SVA+2]
    pop word [SVA]
    mov byte [SVWF],0       ; 2: run round the loop twice (not written) so its end meets its start
    mov cx,2
.st: push cx
    push word [SVA]
    push word [SVA+2]
    push si
    call SVRANGE
    pop si
    pop word [SVA+2]
    pop word [SVA]
    pop cx
    loop .st
    mov ax,[si+0xc]         ; 3: loop start..end, written
    mov dx,[si+0xe]
    and dx,0x1f
    mov [SVE],ax
    mov [SVE+2],dx
    mov byte [SVWF],1
    jmp SVRANGE
.plain: mov ax,[si+8]
    mov dx,[si+0xa]
    and dx,0x1f
    mov [SVA],ax
    mov [SVA+2],dx
    mov ax,[si+0xc]
    mov dx,[si+0xe]
    and dx,0x1f
    mov [SVE],ax
    mov [SVE+2],dx
    mov byte [SVWF],1
    jmp SVRANGE

SVFT equ 0xBE02          ; RH46: the cutoff table, read from sector 87 into THT by SVGO (fx/svft87.asm)

%if ($-$$) > 0x3A0
%error the filter overlay reaches the top of its sector (keep D7A0h-D7BDh clear for the FZ-call stack margin)
%endif
    times 0x3BE-($-$$) db 0
    dw 0x4045
    times 0x400-($-$$) db 0x5a
