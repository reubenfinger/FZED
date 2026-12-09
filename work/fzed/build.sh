#!/bin/sh
# Build FZED from this folder: needs nasm and python3. LVMEASURE=1 sh build.sh makes the measurement build. Makes fzed.bin (as assembled), fzedflat.bin (the 39 KB that
# goes on disk at sector 17), fzed.map and, given a base FZ disk image (any earlier PERF / FZED image), FZ1_FZED.img.
# RH22: LUCIFER=/path/to/a.wav sh build.sh base.img makes a private build with that table as LIBRARY's 8th (never
# published: no licence). This is the FZED checkpoint (the FZED40N code, named FZED); later versions start from here.
set -e
cd "$(dirname "$0")"
nasm -Werror ${LVMEASURE:+-DLVMEASURE} ${LUCIFER:+-DLUCIFER} -I fx/ -f bin fzed.asm -o fzed.bin -l fzed.lst   # RH43: warnings stop the build (a short jump out of reach once went through as a warning)
python3 -c "b=open('fzed.bin','rb').read(); open('fzedflat.bin','wb').write(b[:0x2000]+b[0x2400:])"
if [ -n "$1" ]; then python3 mkimg.py "$1" fzedflat.bin FZ1_FZED.img; fi
(echo "[map symbols fzed.map]"; cat fzed.asm) > _m.asm && nasm ${LVMEASURE:+-DLVMEASURE} ${LUCIFER:+-DLUCIFER} -I fx/ -f bin _m.asm -o /dev/null && rm _m.asm
