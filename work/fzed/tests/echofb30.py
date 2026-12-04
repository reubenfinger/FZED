# RH30: ECHO / COMB with feedback (CC113 > 0, ONE ECHO): Render (through the live engine, one sweep from the start)
# against a model of the loop word for word: y = soft((x + g' (a + d (b - a)))), a = y[n-D], b = y[n-D-1].
# CC113 = 0 must still give the plain echo (y = x + g x[n-D]).
#   python3 echofb30.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]
src = open(os.path.join(T, 'ext41.py')).read()
s16 = lambda v: ((v + 0x8000) & 0xffff) - 0x8000
def model(x, v115, v116, v113):
    D = ((v115 ** 3) >> 8) + 1
    vg = v116 or 1
    EG = int((vg - 64) * 32767 / 63)
    y = []
    if v113 == 0:
        for n, xv in enumerate(x):
            dl = x[n - D] if n >= D else 0
            p = (dl * EG) << 1
            r = s16(p >> 16) + xv
            r = 32767 if r > 32767 else (-32768 if r < -32768 else r)
            y.append(r)
        return y
    EGF = EG - (EG >> 7); EDMP = v113 * 129   # RH32: x 127/128 (31/32 before)
    for n, xv in enumerate(x):
        a = y[n - D] if n >= D else 0
        b = y[n - D - 1] if n >= D + 1 else 0
        t = (b >> 1) - (a >> 1)
        fb = s16(a + ((t * EDMP) >> 14))
        h = (xv >> 1) + ((fb * EGF) >> 16)
        m = abs(h)
        if m > 8192: m = (((m - 8192) * 21846) >> 16) + 8192
        y.append(s16((m if h >= 0 else -m) << 1))
    return y
ok = True
for v115, v116, v113 in ((20, 120, 0), (20, 120, 1), (0, 110, 40), (30, 10, 90), (70, 100, 60), (12, 127, 127)):
    sys.argv = [sys.argv[0], B]
    g0 = {'__name__': 'x', '__file__': os.path.join(T, 'ext41.py')}
    exec(src.split('ok = True')[0], g0)
    i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j], g0)
    g = g0['boot'](); c = g['c']; g0['winread'](c)
    for w in range(g['S'], g['E']):
        v = (((w * 2654435761) >> 9) & 0x7fff) - 0x4000 if (w // 300) % 2 else 0
        v &= 0xffff
        c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
    x = [s16(w) for w in g0['words'](g)]
    cc = g0['cc']
    cc(g, 112, 64); cc(g, 114, 0); cc(g, 115, v115); cc(g, 116, v116); cc(g, 113, v113); cc(g, 117, 127)
    g0['render'](g)
    y = [s16(w) for w in g0['words'](g)]
    m = model(x, v115, v116, v113)
    bad = [k for k in range(len(m)) if m[k] != y[k]]
    good = not bad and y != x
    print(('PASS ' if good else 'FAIL ') + 'delay %d gain %d damping %d: %s' % (v115, v116, v113, 'the render as the model, word for word (%d words)' % len(y) if good else 'first differences %r' % [(k, x[k], m[k], y[k]) for k in bad[:4]]))
    ok = ok and good
print('ALL PASS' if ok else 'SOME FAIL')
