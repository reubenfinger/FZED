# RH45b: the character filters (fx/chflt.asm: LADDER sector 82, MS-20 83, SEM 84), chosen by CC114 MODEL with FILTER
# (CC112 94-110), against models of them: every word of a plain voice, each output type, some cutoffs / resonances /
# drives; MODEL 0-31 still the SVF (word for word as before, by filt28b's own model test elsewhere: here only that it is
# not one of these).
#   python3 filt45.py BUILD
import os, sys, math
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; ARGS = sys.argv[2:]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and bool(c_)
def s16(v): return ((v + 0x8000) & 0xffff) - 0x8000
def S16(v): return 32767 if v > 32767 else (-32768 if v < -32768 else v)
def cl(v, a, b): return a if v < a else (b if v > b else v)
def q12(a, b): return S16((a * b) >> 12)
def m15(a, b): return (a * b) >> 15
def SAT(v):
    c_ = cl(v, -24576, 24576); c2 = (c_ * c_) >> 15; c3 = (c_ * c2) >> 14
    return cl(c_ - ((c3 * 9710) >> 15), -16383, 16383)
def model(src_, mdl, typ, G, r, drv):
    DV = 4096 + 96 * drv
    K = [0, r << 7, r * 80, (32767 - 242 * r)][mdl]
    y = [0, 0, 0, 0]; out = []
    for w in src_:
        x = q12(s16(w) >> 1, DV)
        if mdl == 1:
            u = SAT(S16(x - q12(y[3], K)))
            a = u
            for k in range(4): y[k] += m15(a - y[k], G); a = y[k]
            if typ < 43: o = y[3] + ((y[3] * K) >> 14)
            elif typ < 86: o = 2 * y[1] - 4 * y[2] + 2 * y[3]
            else: o = u - 4 * y[0] + 6 * y[1] - 4 * y[2] + y[3]
        elif mdl == 2:
            u = SAT(S16(x + q12(y[0] - y[1], K)))
            y[0] += m15(u - y[0], G); y[1] += m15(y[0] - y[1], G)
            o = y[1] if typ < 43 else (2 * y[0] - 2 * y[1] if typ < 86 else u - 2 * y[0] + y[1])
        else:
            low, band = y[0], y[1]
            high = S16(x - low - ((band * K) >> 14))
            band = SAT(S16(m15(SAT(high), G) + band))
            low = S16(low + m15(band, G))
            y[0], y[1] = low, band
            o = ((high * typ) >> 6) + low if typ < 64 else ((low * (127 - typ)) >> 6) + high
        out.append(S16(o * 2) & 0xffff)
    return out

def run(mdl, typ, cut, res, drv):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
    S, E = g['S'], g['E']
    for w in range(S, E):                                   # a saw with a little noise: plenty for a filter to work on
        v = int(((w % 200) - 100) * 140) + ((w * 2654435761 >> 9) & 0x3ff) - 512
        c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = (v >> 8) & 0xff
    c.m[EV + 0x12] = 8                                      # no sustain loop: one pass, start to end
    before = words(g)
    cc(g, 112, 100); cc(g, 114, [0, 40, 70, 110][mdl]); cc(g, 94, typ); cc(g, 115, cut); cc(g, 116, res); cc(g, 113, drv); cc(g, 117, 127)
    render(g); g['run'](c, g['u'], 20_000_000)
    G = 2 * c.rd16(0xBE02 + 2 * cut)        # RH46: the table, read into THT from sector 87 by the render
    return before, words(g), G, c.rd16(0x8318)

names = {1: 'LADDER', 2: 'MS-20', 3: 'SEM'}
cases = [tuple(map(int, a.split(','))) for a in ARGS] or [(1, 10, 50, 60, 0), (1, 64, 70, 100, 30), (1, 110, 40, 127, 60),
         (2, 10, 60, 90, 0), (2, 64, 50, 127, 64), (2, 110, 80, 40, 20), (3, 0, 50, 60, 0), (3, 64, 70, 110, 30), (3, 127, 40, 20, 90)]
for mdl, typ, cut, res, drv in cases:
    before, after, G, fxw = run(mdl, typ, cut, res, drv)
    exp = model(before, mdl, typ, G, res, drv)
    d = [k for k, (a, b) in enumerate(zip(after, exp)) if a != b]
    check(fxw == 16384 and not d and after != before, '%s CC94 %d cutoff %d resonance %d drive %d: every word as the model (%d words, %d differ%s)' % (
        names[mdl], typ, cut, res, drv, len(after), len(d), (' first at %d: got %04X want %04X' % (d[0], after[d[0]], exp[d[0]])) if d else ''))
    pk = max(abs(s16(w)) for w in after[200:])
    check(pk > 500, '... and it makes sound (peak %d)' % pk)
print('ALL PASS' if ok else 'SOME FAIL')
