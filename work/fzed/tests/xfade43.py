# RH43: LOOP XFADE (FZED 51). After the undo copy (A/B), the last X words of the loop are blended, little by little, into
# the X words before its start: word for word as the model; nothing else changes; X = the longest that fits (half the loop,
# no more than there is before its start) x the amount; the end loop if there is no sustain loop; no loop: refused.
#   python3 xfade43.py BUILD
import os, sys, random
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']; winread(c); run = lambda n: g['run'](c, g['u'], n)
CURV = 0x83C4
s16 = lambda v: ((v + 0x8000) & 0xffff) - 0x8000
def w32(a, v): c.wr16(a, v & 0xffff); c.wr16(a + 2, (v >> 16) & 0xffff)
def wword(w, v): c.wave[2 * w] = v & 0xff; c.wave[2 * w + 1] = (v >> 8) & 0xff
def rword(w): return c.wave.get(2 * w, 0) | (c.wave.get(2 * w + 1, 0) << 8)
V = lambda n: 0x2288 + 0xc0 * n
for n in range(64): c.m[V(n):V(n) + 0xc0] = bytes(0xc0)
SV = V(3); c.wr16(CURV, SV)
A0, N = 0x1000, 6000
rnd = random.Random(11)
def setup(ls, le, sus=0, endl=8):
    words = [rnd.randrange(65536) for _ in range(N)]
    for i, v in enumerate(words): wword(A0 + i, v)
    w32(SV, A0); w32(SV + 4, A0 + N); w32(SV + 8, A0); w32(SV + 0xc, A0 + N - 8)
    c.wr16(SV + 0x10, 0x1d7); c.m[SV + 0x12] = sus; c.m[SV + 0x13] = endl
    for k in range(8): w32(SV + 0x14 + 4 * k, A0 + 300); w32(SV + 0x34 + 4 * k, A0 + 400)
    k = sus if sus < 8 else endl
    if k < 8: w32(SV + 0x14 + 4 * k, A0 + ls | 0x200000); w32(SV + 0x34 + 4 * k, A0 + le)
    return words
def model(words, ls, le, amt):
    half = min((le - ls + 1) >> 1, 0x7fff); X = min(half, ls) * (amt - 63) >> 6
    hi, rem = divmod(0x8000, X + 1); lo = (rem << 16) // (X + 1); inc = (hi << 16) | lo
    out = list(words); acc = 0
    for i in range(X):
        acc = (acc + inc) & 0xffffffff; w = acc >> 16
        e = le - X + 1 + i; p = ls - X + i
        s = s16(words[e]) * (0x8000 - w) + s16(words[p]) * w
        out[e] = (s >> 15) & 0xffff
    return out, X
def xf(amt):
    n0 = len(lcds(g)); fzed(g, 51, 0); fzed(g, 51, amt); run(4_000_000)
    return (lcds(g)[n0:] or [''])[-1]
ls, le = 2000, 5000
words = setup(ls, le)
msg = xf(127)
want, X = model(words, ls, le, 127)
got = [rword(A0 + i) for i in range(N)]
d = [i for i in range(N) if got[i] != want[i]]
check(not d and X == 1500, 'sustain loop 2000..5000, all: %d words blended, word for word (%d differ%s) %r' % (X, len(d), ' first %d' % d[0] if d else '', msg))
check(msg.startswith('XFADE 01500 W'), 'the message %r' % msg)
undo = [v for v in (V(n) for n in range(64)) if v != SV and bytes(c.m[v + 0xb2:v + 0xb6]) == b'UNDO']
check(len(undo) == 1, 'the undo copy made first (A/B): %d' % len(undo))
for v in undo: c.m[v:v + 0xc0] = bytes(0xc0)
ls, le = 600, 5000                                     # little before the start: X = what there is x amount
words = setup(ls, le, sus=8, endl=2)
msg = xf(95)
want, X = model(words, ls, le, 95)
got = [rword(A0 + i) for i in range(N)]
check(got == want and X == 600 * 32 >> 6, 'the end loop, 600 words before its start, half the amount: %d words, as the model %r' % (X, msg))
for v in [v for v in (V(n) for n in range(64)) if v != SV]: c.m[v:v + 0xc0] = bytes(0xc0)
words = setup(ls, le, sus=8, endl=8)
msg = xf(127)
check('NO LOOP' in msg and [rword(A0 + i) for i in range(N)] == words, 'no loop: refused, nothing changed %r' % msg)
words = setup(10, 5000)
msg = xf(127)
check('SHORT' in msg and [rword(A0 + i) for i in range(N)] == words, 'too little before the loop: refused %r' % msg)
print('ALL PASS' if ok else 'SOME FAIL')
