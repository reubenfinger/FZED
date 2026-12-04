# RH31: WAVEFOLDER BIAS (CC114 64-127). CC114 < 64 renders exactly as before (RH30); with a bias the render differs,
# and silent words stay silent (fold(0 + b) - fold(b) = 0).
#   python3 wfb31.py OLD_BUILD NEW_BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
OLD, NEW = sys.argv[1], sys.argv[2]
src = open(os.path.join(T, 'ext41.py')).read()
s16 = lambda v: ((v + 0x8000) & 0xffff) - 0x8000
def run(b, v114, live=False):
    sys.argv = [sys.argv[0], b]
    g0 = {'__name__': 'x', '__file__': os.path.join(T, 'ext41.py')}
    exec(src.split('ok = True')[0], g0)
    i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j], g0)
    g = g0['boot'](); c = g['c']; g0['winread'](c)
    for w in range(g['S'], g['E']):
        v = (((w * 2654435761) >> 9) & 0x7fff) - 0x4000 if (w // 300) % 2 else 0
        v &= 0xffff; c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
    x = [s16(w) for w in g0['words'](g)]
    cc = g0['cc']
    cc(g, 112, 12); cc(g, 114, v114); cc(g, 115, 100); cc(g, 116, 120); cc(g, 117, 127)
    g0['render'](g)
    return x, [s16(w) for w in g0['words'](g)]
ok = True
x, a = run(OLD, 0); _, b = run(NEW, 0)
r = a == b and a != x; print(('PASS ' if r else 'FAIL ') + 'CC114 0 (no bias): the render word for word as RH30'); ok = ok and r
_, c = run(NEW, 110)
sil = all(c[k] == 0 for k in range(len(x)) if x[k] == 0)
r = c != b and sil; print(('PASS ' if r else 'FAIL ') + 'CC114 110: a different fold, silence still silent (%d silent words)' % sum(1 for v in x if v == 0)); ok = ok and r
print('ALL PASS' if ok else 'SOME FAIL')
