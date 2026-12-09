# RH43: RATE CONVERT (FZED 49). The edit voice is copied into a new voice at another rate: down, each 2^k words become
# their average (each word / 2^k, summed); up, straight lines between the words (the last one held). Start, end and the
# loops land on the same place; settings copied; the name 'XXXXXXX 9K  '; the source untouched; refused for the same
# rate, an empty voice, while recording; armed again only below 64.
#   python3 rate43.py BUILD
import os, sys, random
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
g = boot(); c = g['c']; winread(c); run = lambda n: g['run'](c, g['u'], n)   # (winread: DS = 1000h reads the wave, as LVRD does)
CURV = 0x83C4                                       # (fx/multi.asm: the voice the CCs edit)
s16 = lambda v: ((v + 0x8000) & 0xffff) - 0x8000
def d32(a): return c.rd16(a) | (c.rd16(a + 2) << 16)
def w32(a, v): c.wr16(a, v & 0xffff); c.wr16(a + 2, (v >> 16) & 0xffff)
def wword(w, v): c.wave[2 * w] = v & 0xff; c.wave[2 * w + 1] = (v >> 8) & 0xff
def rword(w): return c.wave.get(2 * w, 0) | (c.wave.get(2 * w + 1, 0) << 8)
V = lambda n: 0x2288 + 0xc0 * n
for n in range(64): c.m[V(n):V(n) + 0xc0] = bytes(0xc0)
SV = V(3); c.wr16(CURV, SV)
A0, N = 0x1000, 1003                                    # an odd length: the last average is short
rnd = random.Random(7)
words = [rnd.randrange(65536) for _ in range(N)]
for i, v in enumerate(words): wword(A0 + i, v)
def mkvoice(v, a0, n, rate, name):
    w32(v + 0, a0); w32(v + 4, a0 + n); w32(v + 8, a0 + 10 | 0x200000); w32(v + 0xc, a0 + n - 20)
    for k in range(8): w32(v + 0x14 + 4 * k, a0 + 100 + k); w32(v + 0x34 + 4 * k, a0 + n - 50 - k)
    c.wr16(v + 0x10, 0x1d7); c.m[v + 0x12] = 0; c.m[v + 0x13] = 0
    for i in range(0x54, 0xb1): c.m[v + i] = (i * 5) & 0x7f
    c.m[v + 0xb1] = rate; c.m[v + 0xb2:v + 0xbe] = name.ljust(12).encode()
mkvoice(SV, A0, N, 0, 'BREAKBEAT')
before = bytes(c.m[SV:SV + 0xc0])
def conv(val):
    n0 = len(lcds(g)); fzed(g, 49, 0); fzed(g, 49, val); run(3_000_000)
    return lcds(g)[n0:]
def newvoices(): return [V(n) for n in range(64) if V(n) != SV and c.rd16(V(n) + 0x10)]
def model_down(x, k):
    out = []; i = 0; n = len(x); D = 1 << k
    while i < n:
        acc = 0
        for j in range(D): acc += s16(x[min(i + j, n - 1)]) >> k
        out.append(acc & 0xffff); i += D
    return out
def model_up(x, k):
    out = []; n = len(x)
    for i in range(n):
        a = s16(x[i]); b = s16(x[i + 1] if i + 1 < n else x[i]); st = (b - a) >> k
        v = a
        for m in range(1 << k): out.append(v & 0xffff); v += st
    return out
# down: 36K -> 9K (k = 2)
msg = conv(100)
nv = newvoices()
check(len(nv) == 1, 'one new voice (%d) %r' % (len(nv), msg[-1:]))
v = nv[0]; a1 = d32(v) & 0x1fffff; n1 = (d32(v + 4) & 0x1fffff) - a1
want = model_down(words, 2)
got = [rword(a1 + i) for i in range(n1)]
check(c.m[v + 0xb1] == 2 and n1 == (N + 3) // 4 and got == want, '36K -> 9K: %d words, every average as the model (rate code %d)' % (n1, c.m[v + 0xb1]))
mp = lambda old, k, up: min(((old - A0) << k) if up else ((old - A0) >> k), n1 - 1) + a1
check((d32(v + 8) & 0x1fffff) == mp(A0 + 10, 2, 0) and d32(v + 8) >> 21 == 1 and (d32(v + 0xc) & 0x1fffff) == mp(A0 + N - 20, 2, 0)
      and all((d32(v + 0x14 + 4 * k) & 0x1fffff) == mp(A0 + 100 + k, 2, 0) and (d32(v + 0x34 + 4 * k) & 0x1fffff) == mp(A0 + N - 50 - k, 2, 0) for k in range(8)),
      'start, end, the 8 loops in the same place (flags kept)')
check(bytes(c.m[v + 0x54:v + 0xb1]) == before[0x54:0xb1] and bytes(c.m[v + 0xb2:v + 0xbe]) == b'BREAKBE 9K  ', 'settings copied, named %r' % bytes(c.m[v + 0xb2:v + 0xbe]))
check(bytes(c.m[SV:SV + 0xc0]) == before and [rword(A0 + i) for i in range(N)] == words, 'the source untouched')
vn = (v - 0x2288) // 0xc0 + 1
check(any(x.startswith('RATE 9K  : V%02d' % vn) for x in msg), 'the message %r' % msg[-1:])
# armed again only below 64
n0 = len(newvoices()); fzed(g, 49, 120); run(1_000_000)
check(len(newvoices()) == n0, 'a second value above 64 without going below does nothing')
# up: the 9K voice -> 36K (k = 2)
c.wr16(CURV, v); w9 = got
msg = conv(64)
nv2 = [x for x in newvoices() if x != v]
check(len(nv2) == 1, 'up: one new voice %r' % msg[-1:])
u = nv2[0]; a2 = d32(u) & 0x1fffff; n2 = (d32(u + 4) & 0x1fffff) - a2
got2 = [rword(a2 + i) for i in range(n2)]
check(c.m[u + 0xb1] == 0 and n2 == n1 * 4 and got2 == model_up(w9, 2), '9K -> 36K: %d words in straight lines, as the model' % n2)
# refusals
c.wr16(CURV, SV); msg = conv(64)
check(any('RATE: SAME' in x for x in msg), 'same rate refused %r' % msg[-1:])
c.wr16(CURV, V(40)); msg = conv(80)
check(any('RATE: EMPTY' in x for x in msg), 'an empty voice refused %r' % msg[-1:])
print('ALL PASS' if ok else 'SOME FAIL')
