# RH45: EXT module 15 STRETCH (fx/ext14.asm, sector 68, and its second half fx/ext14b.asm, sector 80) against a model:
# the new voice's every word (each LENGTH, GRAIN, LOCK tried), its start / end / loops, its name; the edit voice untouched.
#   python3 ts45.py BUILD [length,grain,lock ...]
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


FT = [128, 160, 192, 205, 224, 240, 256, 288, 320, 341, 384, 448, 512, 640, 768, 1024]
def stretch_model(x, rc, length, grain, lock):
    F = FT[length >> 3]; N = len(x); M = (N * F) >> 8
    Ho = max(16, (64 + 8 * grain) >> rc); Hi, Hr = divmod(Ho * 256, F); ws = 32768 // Ho
    LK = 0 if lock == 0 else (128 - lock) << 7
    X = lambda i: x[i] if 0 <= i < N else 0
    mean = lambda p: sum(abs(X(p + i)) for i in range(32)) >> 5
    out = []; O = q = qr = P = FL = 0; locks = []
    while O < M:
        hn = min(Ho, M - O)
        if O == 0: hard = True; p = 0
        else:
            hard = False; q += Hi; qr += Hr
            if qr >= F: qr -= F; q += 1
            p = max(q, FL)
            if LK:
                pa = mean(p - 32) if p >= 32 else 0; off = 0
                while off < Hi:
                    A = mean(p + off); prev = pa; pa = A
                    if A > LK and 2 * prev < 65536 and A > 2 * prev:
                        p += off; hard = True; FL = p + Ho; locks.append(p); break
                    off += 32
        for j in range(hn):
            a = X(p + j)
            if hard: y = a
            else:
                b = X(P + Ho + j); r = j * ws
                y = b if r == 0 else (a * r + b * (32768 - r)) >> 15
            out.append(y & 0xffff)
        P = p; O += hn
    return out, M, locks

def rd32(c, a): return c.rd16(a) | (c.rd16(a + 2) << 16)
for sets in [tuple(map(int, a.split(','))) for a in ARGS] or [(96, 40, 0), (16, 10, 0), (112, 60, 100), (48, 127, 0), (56, 20, 127)]:
    g = boot(); c = g['c']; winread(c)
    S, E = g['S'], g['E']
    for i in range(E - S):                                   # a beat: hits every 1000 words, each a click and a tone
        k = i % 1000
        v = int((28000 if k < 8 else 20000) * math.exp(-k / 300.0) * math.sin(k * 0.13)) + ((i * 29) % 17 - 8)
        c.wave[(S + i) * 2] = v & 0xff; c.wave[(S + i) * 2 + 1] = (v >> 8) & 0xff
    EVr = g['EV']; before = words(g)
    for n_, v in zip((113, 114, 115), sets): cc(g, n_, v)
    fzed(g, 19, 124); render(g); g['run'](c, g['u'], 40_000_000)
    G0 = rd32(c, 0x80E8) & 0x1fffff; AE = (c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)) & 0x1fffff
    x = [s16(g['wv'](G0 + i)) for i in range(AE - G0 + 1)]
    rc = c.m[EVr + 0xb1] & 3
    exp, M, locks = stretch_model(x, rc, *sets)
    slot = next((0x2288 + k * 0xc0 for k in range(64) if bytes(c.m[0x2288 + k * 0xc0 + 0xb9:0x2288 + k * 0xc0 + 0xbd]) == b' STR'), None)
    lc = [x_[2] for x_ in c.log if x_[0] == 'lcd'][-2:]
    check(slot is not None, 'STRETCH %s: a new voice named ... STR (%r)' % (sets, lc))
    if slot is None: continue
    st = rd32(c, slot + 8) & 0x1fffff; en = rd32(c, slot + 0xc) & 0x1fffff
    got = [g['wv'](st + i) for i in range(M)]
    d = [i for i, (a, b) in enumerate(zip(got, exp)) if a != b]
    check(not d and en - st == M - 1, 'STRETCH length/grain/lock %s: %d words for %d (x %.3f), every word as the model (%d differ%s); %d attacks locked' % (sets, M, len(x), FT[sets[0] >> 3] / 256, len(d),
          (' first at %d: got %04X want %04X' % (d[0], got[d[0]], exp[d[0]])) if d else '', len(locks)))
    check(words(g) == before, 'the edit voice\'s words untouched')
    if sets[2]: check(len(locks) >= 2, 'LOCK %d: the hits found (%r)' % (sets[2], locks[:6]))
    m = lc[-1].rstrip()
    check(m == 'STRETCH IN V%02d' % ((slot - 0x2288) // 0xc0 + 1), 'the FZ shows %r' % m)
print('ALL PASS' if ok else 'SOME FAIL')
