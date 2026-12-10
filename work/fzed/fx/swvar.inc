; RH45: SWELL's settings and places, shared by its two halves (fx/ext13.asm, sector 67; fx/ext13b.asm, sector 81): in THT
SWC equ THT                 ; 128 words: the reversed sound, then the dry words
SWA1 equ THT+0x100          ; allpass 1, 113 words
SWA2 equ THT+0x1E2          ; allpass 2, 211 words (to C188h)
SWG0 equ THT+0x390          ; dd: the sound's first word (GSAVE)
SWN equ THT+0x394           ; dd: its words
SWT equ THT+0x398           ; dd: the swell's words
SWL equ THT+0x39C           ; dd: the new voice's words (N + T)
SWNEW equ THT+0x3A0         ; dd: the new voice's first word
SWP equ THT+0x3A4           ; dd: the word being made
SWB equ THT+0x3A8           ; this block's words (1-128)
SWM equ THT+0x3AA           ; MIX 0-127
SWDST equ THT+0x3AC         ; the new voice's slot
SWCU equ THT+0x3AE          ; words read into SWC (the reversed sound; then where the sound starts)
SWSRC equ THT+0x3B0         ; the edit voice
