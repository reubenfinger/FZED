# RH26: ESC through the exit overlay (sector 62): every sound setting put back (cutoff too), loops, start and play mode
# as they were, and FZED left. With the overlay missing (sector 62 blanked), FZED stays and says so, nothing put back.
import os, sys
V = os.environ.get('VER', 'fzed')
exec(open('romfix.py').read())
src = romfix(open('cap_t.py').read()).replace('perf38t', V)
exec(src.split("cc(102, 64); cc(103, 5 * 8)")[0])
def m(*b): midi(c, *b); run(c, u, 250000)
def res(name, ok, info=''): print(('PASS ' if ok else 'FAIL ') + name, info)
ok = True
si = c.rd16(0xe04)
st0 = (c.rd16(si + 8), c.rd16(si + 0x14)); mode0 = c.rd16(si + 0x10); cut0 = c.m[si + 0x76]
m(0xb0, 76, 40); m(0xb0, 87, 30); m(0xb0, 70, 70); m(0xb0, 74, 22)
edited = (c.rd16(si + 8), c.rd16(si + 0x14)); mode1 = c.rd16(si + 0x10)
MISSING = len(sys.argv) > 1 and sys.argv[1] == 'missing'
if MISSING:                 # the disk read of sector 62 brings back no overlay (another disk in the drive)
    prev3 = c.int3
    def i3m():
        sp = c.r['sp']
        if c.rd16(sp) == 0xbf and c.rd16(sp + 2) == 62:
            c.m[0xD400:0xD800] = bytes([0x5a]) * 1024; c.r['ax'] = 0; return
        prev3()
    c.int3 = i3m
c.keyq = [0x15]; run(c, u, 500000)
after = (c.rd16(si + 8), c.rd16(si + 0x14)); mode2 = c.rd16(si + 0x10)
if MISSING:
    L = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    res('ESC, exit overlay missing: FZED stays (%s), the edits not half put back' % L[-2:], not c.exited and after == edited and mode2 == mode1 and c.m[si + 0x76] == 22 and 'TOOLS NOT LOADED' in L[-3:])
    c.int3 = prev3; c.keyq = [0x15]; run(c, u, 500000)
    after = (c.rd16(si + 8), c.rd16(si + 0x14)); mode2 = c.rd16(si + 0x10)
res('ESC: cutoff, start, loop start and play mode put back, FZED left', c.exited and after == st0 and mode2 == mode0 and c.m[si + 0x76] == cut0 and edited != st0 and c.m[si + 0x76] != 22,
    'before %s edited %s after %s mode %x/%x/%x cutoff %d' % (st0, edited, after, mode0, mode1, mode2, c.m[si + 0x76]))
