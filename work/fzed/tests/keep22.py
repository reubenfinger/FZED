# RH22: a table made in an edit voice whose wave another voice shares (unison's layers, COPY VOICE) goes into new
# memory, as before, but the voice keeps its envelopes, filter and the rest (RH21 set them up as for an empty voice:
# INIT, so a long release was lost). An edit voice that really was empty is still set up from INIT. Checked for
# WAVETABLE (module 3), WAVETABLE 2 (4) and LIBRARY (8).
#   python3 keep22.py BUILD [IMG]
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; IMG = sys.argv[2] if len(sys.argv) > 2 else os.path.join(B, 'FZ1_FZED.img')
img = open(IMG, 'rb').read()
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
ENV = [0x78, 0x79, 0x7a, 0x7b, 0x7c, 0x82, 0x83, 0x84, 0x8a, 0x8b, 0x8c, 0x8d, 0x8e, 0x94, 0x95, 0x96, 0x76]
def case(mod, shared, empty=False):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
    prev = c.int3
    def i3():
        sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * k) for k in range(1, 5)]
        if fn == 0xbf and a[0] >= 63:
            c.m[a[1]:a[1] + 1024] = img[a[0] * 1024:(a[0] + 1) * 1024]; c.r['ax'] = 0; return
        prev()
    c.int3 = i3
    for k, o in enumerate(ENV): c.m[EV + o] = 0x21 + k             # its own envelopes / filter (not INIT's)
    if empty: c.wr16(EV + 0x10, 0)
    if shared:                                                    # another voice on the same wave (a unison layer)
        ov = 0x2288 + 0xc0 * 9
        c.m[ov:ov + 0xc0] = c.m[EV:EV + 0xc0]
    st0 = c.rd16(EV) | c.rd16(EV + 2) << 16
    for n, v in ((113, 40), (114, 40), (115, 127 if mod == 64 else 70)): cc(g, n, v)
    fzed(g, 19, mod); render(g); g['run'](c, g['u'], 60_000_000)
    L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    st1 = c.rd16(EV) | c.rd16(EV + 2) << 16
    kept = [c.m[EV + o] for o in ENV] == [0x21 + k for k in range(len(ENV))]
    return L2, st0, st1, kept, c.rd16(EV + 0x10)
for mod, name in ((24, 'WAVETABLE'), (32, 'WAVETABLE 2'), (48, 'LIBRARY')):
    L2, st0, st1, kept, mode = case(mod, True)
    check('TABLE READY' in L2[-3:] and st1 != st0 and kept and mode != 0, '%s, wave shared: new memory (%05X -> %05X), envelopes / filter kept, mode %04X (%r)' % (name, st0, st1, mode, L2[-2:]))
    L2, st0, st1, kept, mode = case(mod, False, empty=True)
    check('TABLE READY' in L2[-3:] and not kept and mode == 0x1d7, '%s, empty voice: set up from INIT as before (mode %04X)' % (name, mode))
print('ALL PASS' if ok else 'SOME FAIL')
