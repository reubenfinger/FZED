; RH45: STRETCH's settings and places, shared by its two halves (fx/ext14.asm, sector 68; fx/ext14b.asm, sector 85): in THT
TSA equ THT                 ; 128 words: the grain fading in (and LOCK's look ahead)
TSB equ THT+0x100           ; 128 words: the grain fading out
TSSRC equ THT+0x390         ; the edit voice, the new voice's slot
TSDST equ THT+0x392
TSG0 equ THT+0x394          ; dd: the sound's first word, its words
TSN equ THT+0x398
TSM equ THT+0x39C           ; dd: the new voice's words
TSNEW equ THT+0x3A0         ; dd: its first word
TSO equ THT+0x3A4           ; dd: the output place (k Ho)
TSQ equ THT+0x3A8           ; dd: k Ho / LENGTH, whole words; TSQR the remainder (of F)
TSQR equ THT+0x3AC
TSP equ THT+0x3AE           ; dd: p(k-1)
TSFL equ THT+0x3B2          ; dd: LOCK: no grain before this
TSF equ THT+0x3B6           ; LENGTH, Q8
TSHO equ THT+0x3B8          ; the hop
TSHI equ THT+0x3BA          ; Ho / LENGTH: whole words, remainder
TSHR equ THT+0x3BC
TSWS equ THT+0x3BE          ; 32768 / Ho
TSLK equ THT+0x3C0          ; LOCK's level (0: off)
TSHC equ THT+0x3C2          ; 1 = this hop starts at an attack (no fade)
TSJ equ THT+0x3C4           ; the place in the hop; TSCN the words this chunk; TSHN the hop's words
TSCN equ THT+0x3C6
TSHN equ THT+0x3C8
TSPA equ THT+0x3CA          ; LOCK: the block before's level
TSX equ THT+0x3CC           ; dd: scratch place
