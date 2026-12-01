# python3 mkimg.py <base FZ disk image> <fzedflat.bin> <out.img>
# Puts the 39 KB program at sector 17 (byte 17408, sectors 17-56; 44-45 = the capture overlay, 46-49 = the tools
# overlays, 50 = the wave overlay, 51 = the start-up overlay, 52-56 = EXT modules 1-5, 57 the unison overlay, 58 WTCOM,
# 59 LIBRARY, 60 SAMPLE, 61 SMPCUT; RH20: the LIBRARY tables at 64-511), marks them used and names the program FZED. Any earlier PERF image works as the base.
import sys
img = bytearray(open(sys.argv[1], 'rb').read()); f = open(sys.argv[2], 'rb').read()
assert len(f) == 45 * 1024
import os, wave, glob
TD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tables')
TB = sorted(glob.glob(os.path.join(TD, '[0-9][0-9]-*.WAV')))
assert len(TB) == 19, TB                 # RH23: 19 tables fill the disk to its last sector (1279)
TN = [l[3:].strip() for l in open(os.path.join(TD, 'NAMES.txt')) if l.strip()]
assert len(TN) == 19 and all(len(n) <= 16 for n in TN), TN
if os.environ.get('LUCIFER'): TB[18] = os.environ['LUCIFER']; TN[18] = 'LUCIFER'   # RH22 / RH23: a private build (build.sh)
TABSEC = range(64, 64 + 64 * len(TB))     # RH20: the LIBRARY tables (tables/NOTICE.md), one cycle a sector
for sec in (46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61) + tuple(TABSEC):
    assert set(img[sec * 1024:(sec + 1) * 1024]) <= {0x5a} or img[132 + (sec - 32) // 8] & (1 << (sec % 8)), 'sector %d holds something on the base disk' % sec
img[17408:17408 + len(f)] = f
img[132] = 0xff; img[133] = 0xff; img[134] |= 0xff; img[135] |= 0x3f   # (RH4: 56 = EXT module 5; RH7: 57 = the unison overlay; RH14: 58 = WTCOM; RH20: 59 = LIBRARY; RH21: 60 = SAMPLE, 61 = SMPCUT)
for t, fn in enumerate(TB):
    w = wave.open(fn); assert (w.getnchannels(), w.getsampwidth(), w.getnframes()) == (1, 2, 16384), fn
    d = w.readframes(16384)
    for k in range(64):
        sec = 64 + 64 * t + k
        tail = (TN[t].encode() + bytes(17 - len(TN[t]))) if k == 0 else b''   # RH23: the name after the first cycle
        img[sec * 1024:(sec + 1) * 1024] = d[k * 512:(k + 1) * 512] + tail + bytes([0x5a]) * (512 - len(tail))
        img[132 + (sec - 32) // 8] |= 1 << (sec % 8)
img[1040:1052] = b'FZED        '   # the program name the FZ lists and shows (FZED40N, PERF40N before)
assert f[(46 - 17) * 1024 - 2:(46 - 17) * 1024] == b'\x9e\xca'   # capture overlay signature
for sec in (46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61):
    o = (sec - 17) * 1024
    assert f[o:o + 2] == bytes([sec, 0x40]) and f[o + 0x3be:o + 0x3c0] == bytes([sec, 0x40]), 'overlay %d signatures' % sec
open(sys.argv[3], 'wb').write(img)
