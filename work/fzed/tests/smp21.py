# RH21: EXT module 9 SAMPLE (sector 60) and its second half SMPCUT (sector 61): a wavetable from the edit voice's sample
# into the first empty voice, which becomes the edit voice; the sample's voice is kept. Frames: single cycles taken
# evenly along the sample, each from a rise through 0, resampled to LENGTH; the cycle from AUTO (average magnitude
# difference) or KEY (the original key and rate). Checked: AUTO finds a known period to a tenth of a word; KEY's cycle;
# every frame against a model using the cycle found; the old voice and its sample untouched; messages.
#   python3 smp21.py BUILD
import os, sys, math
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
def s16(v): return v - 65536 if v & 0x8000 else v
def wav(per, n):
    out = []
    for k in range(n):
        ph = (k / per) % 1.0; br = k / n                       # a saw turning to a sine along the sample
        v = (1 - br) * (2 * ph - 1) + br * math.sin(2 * math.pi * ph)
        out.append(int(round(20000 * v)))
    return out
def run(per, pitch_cc, frames_cc, length_cc, key=69, rate=0):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
    S, E = g['S'], g['E']; x = wav(per, E - S)
    for k, v in enumerate(x): w = S + k; c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = (v >> 8) & 0xff
    c.m[EV + 0xb0] = key; c.m[EV + 0xb1] = rate
    for n, v in ((113, pitch_cc), (114, frames_cc), (115, length_cc)): cc(g, n, v)
    before = bytes(c.m[EV:EV + 0xc0])
    fzed(g, 19, 56); render(g); g['run'](c, g['u'], 80_000_000)
    L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    return g, c, EV, x, L2, before
d32 = lambda c, a: c.rd16(a) | c.rd16(a + 2) << 16
def rdw(c, w): b = w * 2; return s16(c.wave.get(b, 0) | c.wave.get(b + 1, 0) << 8)
WCLT = [10, 20, 41, 82, 164, 327, 655, 1309]
def model(x, P16, band, L):
    if band < 4: N = 8 << band; K = N; S = 1
    else: S = 1 << (band - 2); N = 32 * S + 1; K = 33
    n = len(x); P = P16 >> 16
    q = ((n - (2 * P + 4)) << 16) // (K - 1)
    st = (P16 << 16) // L >> 16 if False else None
    st = ((P16 >> 16) << 16) // L * 0 + ((P16 // L))        # 16.16 cycle / L (as the module: high, then low)
    hi = (P16 >> 16) // L; lo = (((P16 >> 16) % L << 16) | (P16 & 0xffff)) // L; st = hi << 16 | lo
    frames = []; a = 0
    def X(i): return x[i] if 0 <= i < n else 0
    for m in range(K):
        ai = a >> 16; z = ai
        for k in range(P):
            if X(ai + k) < 0 <= X(ai + k + 1): z = ai + k; break
        cyc = []; pos = 0
        for j in range(L):
            p = z + (pos >> 16); f = (pos & 0xffff) >> 1
            x0 = X(p); x1 = X(p + 1)
            d = ((x1 >> 1) - (x0 >> 1)) * f
            cyc.append(((d >> 14) + ((x0 >> 1) << 1)))
            pos += st
        frames.append(cyc); a += q
    return frames, S, K, N
for per, name in ((100.5, 'AUTO, a cycle of 100.5 words'), (163.636, 'KEY 57 (A3): 163.64 words')):
    auto = name.startswith('AUTO')
    g, c, EV, x, L2, before = run(per, 10 if auto else 100, 10, 70, key=57)
    P16 = d32(c, 0xBF08); NEV = c.rd16(0xe04)
    check(abs(P16 / 65536 - per) < (0.1 if auto else 0.002), '%s: the cycle found is %.3f words' % (name, P16 / 65536))
    check(NEV != EV and c.rd16(NEV + 0x10) != 0 and bytes(c.m[EV:EV + 0xc0]) == before and all(rdw(c, g['S'] + k) == x[k] for k in range(0, len(x), 97)),
          '%s: the table is a new voice (V%02d), now the edit voice; the sample\'s voice and its sample untouched' % (name, c.rd16(0xe02) + 1))
    band = 10 * 7 // 128; L = WCLT[70 // 26 + 3]
    fr, S, K, N = model(x, P16, band, L)
    wst = d32(c, 0xD2E8)
    bad = [(m, w, rdw(c, wst + m * S * L + w), fr[m][w]) for m in range(K) for w in range(L) if abs(rdw(c, wst + m * S * L + w) - fr[m][w]) > 2]
    check(not bad, '%s: %d frames of %d words as the model (%d off: %s)' % (name, N, L, len(bad), bad[:3]))
    check('TABLE READY' in L2[-3:], '%s: TABLE READY (%r)' % (name, L2[-3:]))
# AUTO on silence: NO PITCH
g = boot(); c = g['c']; winread(c)
for w in range(g['S'], g['E']): c.wave[w * 2] = 0; c.wave[w * 2 + 1] = 0
EV = c.rd16(0xe04)
for n, v in ((113, 10), (114, 10), (115, 70)): cc(g, n, v)
fzed(g, 19, 56); render(g); g['run'](c, g['u'], 40_000_000)
L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
check(c.rd16(0xe04) == EV, 'silence: no new voice (%r)' % L2[-3:])
print('ALL PASS' if ok else 'SOME FAIL')
