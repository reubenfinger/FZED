# python3 mkimg.py <base FZ disk image> <fzedflat.bin> <out.img>
# Puts the 39 KB program at sector 17 (byte 17408, sectors 17-56; 44-45 = the capture overlay, 46-49 = the tools
# overlays, 50 = the wave overlay, 51 = the start-up overlay, 52-58 = EXT modules 1-7 (RH24: 57 LIBRARY, 58 SAMPLE),
# 59 the unison overlay, 60 WTCOM, 61 SMPCUT; RH26: 62 the exit overlay; RH24: 63 the LIBRARY tables' names; RH28: 64 the
# undo overlay; RH27: 65 EXT module 12; 66-68 EXT modules 13-15 (none); RH28b: 69 the filter overlay; 70-79 free
# (RH26); the tables at 80-687 (RH26; 64-671 in RH24-RH25), two cycles a sector; 688-1279 free), marks them used and names the program FZED. Any earlier PERF image works as the base.
# Sectors 672-1279 are cleared (RH20-RH23 kept tables there).
import sys
img = bytearray(open(sys.argv[1], 'rb').read()); f = open(sys.argv[2], 'rb').read()
assert len(f) == 61 * 1024                  # RH44: 76-77, the sequencer; RH34: sector 70, MIDI RECEIVE; RH38: 71, its bank; RH41: 72, CHOP's slices; RH43: 73, RATE CONVERT; 74, AUTO ROOT; 75, LOOP XFADE
assert True                  # RH26: sector 62, the exit overlay; RH27: 63-64 placeholders, 65 EXT module 12
import os, wave, glob
TD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tables')
TB = sorted(glob.glob(os.path.join(TD, '[0-9][0-9]-*.WAV')))
assert len(TB) == 19, TB                 # RH23: 19 tables (RH24: half the room they took, two cycles a sector)
TN = [l[3:].strip() for l in open(os.path.join(TD, 'NAMES.txt')) if l.strip()]
assert len(TN) == 19 and all(len(n) <= 16 for n in TN), TN
if os.environ.get('LUCIFER'): TB[18] = os.environ['LUCIFER']; TN[18] = 'LUCIFER'   # RH22 / RH23: a private build (build.sh)
TB0 = 80                                 # RH26: the tables from sector 80 (64-79 free for modules / overlays)
TABSEC = [63] + list(range(TB0, TB0 + 32 * len(TB)))     # RH24: the names, then the LIBRARY tables (tables/NOTICE.md), two cycles a sector
for sec in (46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 64, 65, 69, 70, 71, 72, 73, 74, 75, 76, 77) + tuple(TABSEC):
    assert set(img[sec * 1024:(sec + 1) * 1024]) <= {0x5a} or img[132 + (sec - 32) // 8] & (1 << (sec % 8)), 'sector %d holds something on the base disk' % sec
img[17408:17408 + len(f)] = f
img[132] = 0xff; img[133] = 0xff; img[134] |= 0xff; img[135] |= 0x7f   # (52-62: EXT modules, the unison overlay, WTCOM, SMPCUT, RH26: the exit overlay)
for sec in [x for x in range(66, TB0) if x not in (69, 70, 71, 72, 73, 74, 75, 76, 77)] + list(range(TB0 + 32 * len(TB), 1280)):    # RH24 / RH26: free (RH20-RH25's tables were here)
    img[sec * 1024:(sec + 1) * 1024] = bytes([0x5a]) * 1024
    img[132 + (sec - 32) // 8] &= ~(1 << (sec % 8)) & 0xff
nm = b''.join(n.encode() + bytes(17 - len(n)) for n in TN)    # RH24: sector 63, the names, 17 bytes each (0-ended)
img[63 * 1024:64 * 1024] = nm + bytes([0x5a]) * (1024 - len(nm))
img[132 + (63 - 32) // 8] |= 1 << (63 % 8)
img[132 + (64 - 32) // 8] |= 1 << (64 % 8)        # RH28: the undo overlay
img[132 + (65 - 32) // 8] |= 1 << (65 % 8)        # RH27: EXT module 12
img[132 + (69 - 32) // 8] |= 1 << (69 % 8)        # RH28b: the filter overlay
img[132 + (70 - 32) // 8] |= 1 << (70 % 8)        # RH34: the receive overlay
img[132 + (71 - 32) // 8] |= 1 << (71 % 8)        # RH38: its bank overlay
img[132 + (72 - 32) // 8] |= 1 << (72 % 8)        # RH41: CHOP's slices overlay
img[132 + (73 - 32) // 8] |= 1 << (73 % 8)        # RH43: RATE CONVERT
img[132 + (74 - 32) // 8] |= 1 << (74 % 8)        # RH43: AUTO ROOT
img[132 + (75 - 32) // 8] |= 1 << (75 % 8)        # RH43: LOOP XFADE
for t, fn in enumerate(TB):
    w = wave.open(fn); assert (w.getnchannels(), w.getsampwidth(), w.getnframes()) == (1, 2, 16384), fn
    d = w.readframes(16384)
    for k in range(32):                          # RH24: cycles 2k and 2k + 1 in sector TB0 + 32 t + k (RH26: TB0 80)
        sec = TB0 + 32 * t + k
        img[sec * 1024:(sec + 1) * 1024] = d[k * 1024:(k + 1) * 1024]
        img[132 + (sec - 32) // 8] |= 1 << (sec % 8)
img[1040:1052] = b'FZED        '   # the program name the FZ lists and shows (FZED40N, PERF40N before)
assert f[(46 - 17) * 1024 - 2:(46 - 17) * 1024] == b'\x9e\xca'   # capture overlay signature
for sec in (46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 64, 65, 69, 70, 71, 72, 73, 74, 75, 76, 77):
    o = (sec - 17) * 1024
    assert f[o:o + 2] == bytes([sec, 0x40]) and f[o + 0x3be:o + 0x3c0] == bytes([sec, 0x40]), 'overlay %d signatures' % sec
open(sys.argv[3], 'wb').write(img)
