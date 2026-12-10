# RH45: EXT module 8 PING-PONG (fx/ext15.asm, sector 78): the new voice is the sound then the sound backwards, every
# word; its start / end and loop 1 over the whole; its name; the edit voice untouched.
#   python3 pp45.py BUILD
import os, sys, math
T_ = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; ARGS = sys.argv[2:]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T_, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and bool(c_)
def winread(c):     # DS = 1000h reads the sample window, as LVRD does (ext41.py)
    o8 = c.rd8
    def rd8(x):
        if c.ds == 0x1000 and c.pfx is None: return c.wave.get(c.wa(x), 0)
        return o8(x)
    c.rd8 = rd8
    c.rd16 = lambda x: rd8(x) | (rd8(x + 1) << 8)
def s16(v): return ((v + 0x8000) & 0xffff) - 0x8000
def sat(v, lo=-32768, hi=32767): return hi if v > hi else (lo if v < lo else v)



def rd32(c, a): return c.rd16(a) | (c.rd16(a + 2) << 16)
g = boot(); c = g['c']; winread(c)
S, E = g['S'], g['E']
for i in range(E - S):
    v = int(20000 * math.sin(i * 0.05) * (1 - i / (E - S))) + ((i * 29) % 17 - 8)
    c.wave[(S + i) * 2] = v & 0xff; c.wave[(S + i) * 2 + 1] = (v >> 8) & 0xff
EVr = g['EV']; before = words(g)
fzed(g, 19, 68); render(g); g['run'](c, g['u'], 20_000_000)
G0 = rd32(c, 0x80E8) & 0x1fffff; AE = (c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)) & 0x1fffff
x = [g['wv'](G0 + i) for i in range(AE - G0 + 1)]
slot = next((0x2288 + k * 0xc0 for k in range(64) if bytes(c.m[0x2288 + k * 0xc0 + 0xb9:0x2288 + k * 0xc0 + 0xbd]) == b' PP '), None)
lc = [x_[2] for x_ in c.log if x_[0] == 'lcd'][-2:]
check(slot is not None, 'PING-PONG: a new voice named ... PP (%r)' % lc)
if slot is not None:
    st = rd32(c, slot + 8) & 0x1fffff; en = rd32(c, slot + 0xc) & 0x1fffff
    got = [g['wv'](st + i) for i in range(2 * len(x))]
    check(got == x + x[::-1], 'the sound (%d words), then the sound backwards: every word' % len(x))
    check(en - st == 2 * len(x) - 1, 'start and end on the whole (%d words)' % (en - st + 1))
    check((rd32(c, slot + 0x14) & 0x1fffff) == st and (rd32(c, slot + 0x34) & 0x1fffff) == en, 'loop 1 over the whole')
    check(words(g) == before, 'the edit voice\'s words untouched')
    check(lc[-1].rstrip() == 'PINGPONG IN V%02d' % ((slot - 0x2288) // 0xc0 + 1), 'the FZ shows %r' % lc[-1])
print('ALL PASS' if ok else 'SOME FAIL')
