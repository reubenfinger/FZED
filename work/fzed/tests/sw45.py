# RH45: EXT module 14 SWELL (fx/ext13.asm, sector 67, and its second half fx/ext13b.asm, sector 81) against a model:
# the new voice's every word, its start / end / loops, its name; the edit voice untouched.
#   python3 sw45.py BUILD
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

def swell_model(x, rc, tail, size, damp, decay, mix):
    N = len(x); T = ((tail + 1) << 9) >> rc; L = N + T
    D = max(128, (256 + 64 * size) >> rc); K = 32767 - 192 * damp; G = 16384 + 120 * decay; M = mix
    a1, a2 = [0] * 113, [0] * 211; ix = [0, 0]
    def ap(buf, k, v):
        d = buf[ix[k]]; y = sat(d - (v >> 1)); buf[ix[k]] = sat(v + (y >> 1)); ix[k] = (ix[k] + 1) % len(buf); return y
    w = [0] * L; lp = 0
    for n in range(L):
        u = x[N - 1 - n] if n < N else 0
        e = ap(a2, 1, ap(a1, 0, u >> 1)) >> 1
        wd = w[n - D] if n >= D else 0
        lp += ((wd - lp) * K) >> 15
        w[n] = sat(e + ((lp * G) >> 15), -16384, 16383)
    out = []
    for p in range(L):
        v = sat((w[L - 1 - p] * M) >> 5)
        if p >= T: v = sat(v + x[p - T])
        out.append(v & 0xffff)
    return out, T, L

def voice_words(g, a, n): return [g['wv'](a + i) for i in range(n)]
def rd32(c, a): return c.rd16(a) | (c.rd16(a + 2) << 16)

for sets in [tuple(map(int, a.split(','))) for a in ARGS] or [(7, 20, 30, 100, 64), (3, 0, 0, 0, 127), (15, 60, 100, 127, 32)]:
    g = boot(); c = g['c']; winread(c)
    S, E = g['S'], g['E']
    for i in range(E - S):                                   # a plucked note: a click, then a decaying tone
        v = int(26000 * math.exp(-i / 900.0) * math.sin(i * 0.17)) + ((i * 29) % 17 - 8)
        c.wave[(S + i) * 2] = v & 0xff; c.wave[(S + i) * 2 + 1] = (v >> 8) & 0xff
    EVr = g['EV']; before = words(g); rec0 = bytes(c.m[EVr:EVr + 0xc0])
    for n_, v in zip((113, 114, 115, 116, 117), sets): cc(g, n_, v)
    fzed(g, 19, 116); render(g); g['run'](c, g['u'], 30_000_000)
    G0 = rd32(c, MAP.get('GSAVE', 0x80E8)) & 0x1fffff; AE = (c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)) & 0x1fffff
    x = [s16(g['wv'](G0 + i)) for i in range(AE - G0 + 1)]
    rc = c.m[EVr + 0xb1] & 3
    exp, TT, L = swell_model(x, rc, *sets)
    slot = next((0x2288 + k * 0xc0 for k in range(64) if bytes(c.m[0x2288 + k * 0xc0 + 0xb9:0x2288 + k * 0xc0 + 0xbd]) == b' SWL'), None)
    check(slot is not None, 'SWELL %s: a new voice named ... SWL (%r)' % (sets, [x_[2] for x_ in c.log if x_[0] == 'lcd'][-2:]))
    if slot is None: continue
    st = rd32(c, slot + 8) & 0x1fffff; en = rd32(c, slot + 0xc) & 0x1fffff
    got = voice_words(g, st, L)
    d = [i for i, (a, b) in enumerate(zip(got, exp)) if a != b]
    if os.environ.get('SWDBG'): print('got', [hex(v) for v in got[:8]], 'exp', [hex(v) for v in exp[:8]], 'got@T', [hex(v) for v in got[TT:TT+6]], 'exp@T', [hex(v) for v in exp[TT:TT+6]], 'x', [hex(v & 0xffff) for v in x[:6]], 'G0', hex(G0), 'AE', hex(AE), 'st', hex(st))
    check(not d, 'SWELL tail/size/damp/decay/mix %s: %d words (swell %d), every word as the model (%d differ%s)' % (sets, L, TT, len(d),
          (' first at %d: got %04X want %04X' % (d[0], got[d[0]], exp[d[0]])) if d else ''))
    check(en - st == L - 1, 'the new voice ends where the sound ends (%d words)' % (en - st + 1))
    ls0 = rd32(c, EVr + 0x14) & 0x1fffff; ls1 = rd32(c, slot + 0x14) & 0x1fffff
    check(not (G0 <= ls0 <= AE) or ls1 - st == ls0 - G0 + TT, 'its first loop start moved with the sound (+%d)' % TT)
    check(words(g) == before, 'the edit voice\'s words untouched')
    pre = [abs(s16(w)) for w in got[:TT]]
    if sets[4] >= 64 and sets[0] >= 7:
        check(max(pre[TT // 2:]) > max(pre[:TT // 4] or [0]), 'the swell rises towards the sound (%d .. %d)' % (max(pre[:TT // 4] or [0]), max(pre[TT // 2:])))
    m = [x_[2] for x_ in c.log if x_[0] == 'lcd'][-1].rstrip()
    check(m == 'SWELL IN V%02d' % ((slot - 0x2288) // 0xc0 + 1), 'the FZ shows %r' % m)
print('ALL PASS' if ok else 'SOME FAIL')
