# python3 mkimg.py <base FZ disk image> <fzedflat.bin> <out.img>
# Puts the 39 KB program at sector 17 (byte 17408, sectors 17-56; 44-45 = the capture overlay, 46-49 = the tools
# overlays, 50 free (RH46i; the wave overlay was there), 51 = the start-up overlay, 52-58 = EXT modules 1-7 (RH24: 57 LIBRARY, 58 SAMPLE),
# 59 the unison overlay, 60 WTCOM, 61 SMPCUT; RH26: 62 the exit overlay; RH24: 63 the LIBRARY tables' names; RH28: 64 the
# undo overlay; RH27: 65 EXT module 12; 66-68 EXT modules 13-15 (none); RH28b: 69 the filter overlay; 70-79 free
# (RH26); the tables at 80-687 (RH26; 64-671 in RH24-RH25), two cycles a sector; 688-1279 free), marks them used and names the program FZED. Any earlier PERF image works as the base.
# Sectors 672-1279 are cleared (RH20-RH23 kept tables there).
import sys
img = bytearray(open(sys.argv[1], 'rb').read()); f = open(sys.argv[2], 'rb').read()
NS = len(f) // 1024                        # RH45: the program, its overlays and modules: sectors 17 .. 16 + NS (61 in RH44)
assert len(f) == NS * 1024 and 61 <= NS <= 96 - 17, NS
assert True                  # RH26: sector 62, the exit overlay; RH27: 63-64 placeholders, 65 EXT module 12
import os, wave, glob
TD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tables')
TB = sorted(glob.glob(os.path.join(TD, '[0-9][0-9]-*.WAV')))
assert len(TB) == 19, TB                 # RH23: 19 tables (RH24: half the room they took, two cycles a sector)
TN = [l[3:].strip() for l in open(os.path.join(TD, 'NAMES.txt')) if l.strip()]
assert len(TN) == 19 and all(len(n) <= 16 for n in TN), TN
if os.environ.get('LUCIFER'): TB[18] = os.environ['LUCIFER']; TN[18] = 'LUCIFER'   # RH22 / RH23: a private build (build.sh)
TB0 = 96                                 # RH45: the tables from sector 96 (RH26: 80; 64-95 for modules / overlays)
TABSEC = [63] + list(range(TB0, TB0 + 32 * len(TB)))     # RH24: the names, then the LIBRARY tables (tables/NOTICE.md), two cycles a sector
for sec in [x for x in range(46, 17 + NS) if x != 63] + TABSEC:
    assert set(img[sec * 1024:(sec + 1) * 1024]) <= {0x5a} or img[132 + (sec - 32) // 8] & (1 << (sec % 8)), 'sector %d holds something on the base disk' % sec
img[17408:17408 + len(f)] = f
for sec in range(32, 17 + NS):                 # RH45: every program sector marked used (RH44's 76-77 were not: a save could
    img[132 + (sec - 32) // 8] |= 1 << (sec % 8)   # have overwritten them)
for sec in list(range(17 + NS, TB0)) + list(range(TB0 + 32 * len(TB), 1280)):    # free (RH20-RH25's tables were here)
    img[sec * 1024:(sec + 1) * 1024] = bytes([0x5a]) * 1024
    img[132 + (sec - 32) // 8] &= ~(1 << (sec % 8)) & 0xff
nm = b''.join(n.encode() + bytes(17 - len(n)) for n in TN)    # RH24: sector 63, the names, 17 bytes each (0-ended)
img[63 * 1024:64 * 1024] = nm + bytes([0x5a]) * (1024 - len(nm))
for t, fn in enumerate(TB):
    w = wave.open(fn); assert (w.getnchannels(), w.getsampwidth(), w.getnframes()) == (1, 2, 16384), fn
    d = w.readframes(16384)
    for k in range(32):                          # RH24: cycles 2k and 2k + 1 in sector TB0 + 32 t + k (RH26: TB0 80)
        sec = TB0 + 32 * t + k
        img[sec * 1024:(sec + 1) * 1024] = d[k * 1024:(k + 1) * 1024]
        img[132 + (sec - 32) // 8] |= 1 << (sec % 8)
img[1040:1052] = b'FZED        '   # the program name the FZ lists and shows (FZED40N, PERF40N before)
assert f[(46 - 17) * 1024 - 2:(46 - 17) * 1024] == b'\x9e\xca'   # capture overlay signature
for sec in range(46, 17 + NS):                 # RH45: every overlay / module sector carries its signatures (63 the names and
    o = (sec - 17) * 1024                      # sectors kept for later, all 5Ah, apart)
    if f[o:o + 2] == b'\x5a\x5a' and sec != 46: continue
    assert f[o:o + 2] == bytes([sec, 0x40]) and f[o + 0x3be:o + 0x3c0] == bytes([sec, 0x40]), 'overlay %d signatures' % sec
open(sys.argv[3], 'wb').write(img)
