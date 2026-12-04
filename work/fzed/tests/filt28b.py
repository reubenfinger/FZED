# RH28b: FILTER is render-only, its render loaded from the filter overlay (sector 69). The render must be word for word
# what the resident filter (RH28 and before) gave: plain voice and a voice with a sustain loop, three types. Live FX
# with FILTER chosen is refused (render only).
#   python3 filt28b.py OLD_BUILD NEW_BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
OLD, NEW = sys.argv[1], sys.argv[2]
src = open(os.path.join(T, 'ext41.py')).read()
def run(build, typ, cut, res, loop):
    sys.argv = [sys.argv[0], build]
    g0 = {'__name__': 'x', '__file__': os.path.join(T, 'ext41.py')}
    exec(src.split('ok = True')[0], g0)
    i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j], g0)
    g = g0['boot'](); c = g['c']; g0['winread'](c); EV = c.rd16(0xe04)
    for w in range(g['S'], g['E']):
        v = (w * 2654435761 >> 9) & 0x7fff
        v = (v - 0x4000) & 0xffff
        c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
    if loop:                                    # sustain loop 0: words S+1000 .. S+3000
        c.m[EV + 0x12] = 0
        c.wr16(EV + 0x14, g['S'] + 1000); c.wr16(EV + 0x16, 0); c.wr16(EV + 0x34, g['S'] + 3000); c.wr16(EV + 0x36, 0)
    cc = g0['cc']
    cc(g, 112, 100); cc(g, 94, typ); cc(g, 115, cut); cc(g, 116, res); cc(g, 117, 127)
    L0 = len(g0['lcds'](g))
    cc(g, 119, 127); g['run'](c, g['u'], 500000)
    live = c.m[0x8344]
    cc(g, 119, 0); g['run'](c, g['u'], 500000)
    g0['render'](g)
    return g0['words'](g), live, [x.rstrip() for x in g0['lcds'](g)[L0:]]
ok = True
for typ, cut, res, loop in ((10, 40, 30, False), (64, 70, 100, False), (110, 90, 60, True), (10, 20, 120, True)):
    a, la, ma = run(OLD, typ, cut, res, loop)
    b, lb, mb = run(NEW, typ, cut, res, loop)
    same = a == b and a != []
    print(('PASS ' if same else 'FAIL ') + 'type %d cutoff %d resonance %d%s: the render is word for word as before (%d words)' % (typ, cut, res, ' loop' if loop else '', len(a)))
    ok = ok and same
    r = lb == 0
    print(('PASS ' if r else 'FAIL ') + 'live FX with FILTER refused (LVON %d; %r)' % (lb, [m for m in mb if 'LIVE' in m or 'RENDER' in m][:3]))
    ok = ok and r
print('ALL PASS' if ok else 'SOME FAIL')
