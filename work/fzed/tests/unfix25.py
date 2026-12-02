# RH25: a table made in the edit voice while a unison stack built from it is on (WAVETABLE, LIBRARY ...): the stack's
# bank areas follow the voice's new original key and key range (UNFIX, fx/ext10.asm, from WTCOM's end). Before, they
# kept the old voice's centre and range, so the layers were transposed by the difference and the upper layers (SUB,
# 5TH ...) clamped or lost. DUAL's picked voice keeps its own area as it was.
#   python3 unfix25.py BUILD [IMG]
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
UNN, UNBK, UNCH, UNE = (MAP[k] for k in ('UNN', 'UNBK', 'UNCH', 'UNE'))
def case(uv, mod, dual=False, empty=False):
    g = boot(); c = g['c']; winread(c)
    r16 = lambda a: c.m[a] | c.m[a + 1] << 8
    prev = c.int3
    def i3():
        sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * k) for k in range(1, 5)]
        if fn == 0xbf and a[0] >= 63:
            c.m[a[1]:a[1] + 1024] = img[a[0] * 1024:(a[0] + 1) * 1024]; c.r['ax'] = 0; return
        prev()
    c.int3 = i3
    loop = lambda: g['run'](c, g['u'], 400000)
    E = r16(0xe04); P = None
    if empty: c.wr16(E + 0x10, 0)                # (the emulator's memory: a voice with sound needs a new one)
    if dual:
        for n in range(63, 0, -1):
            if r16(0x2288 + n * 0xc0 + 0x10) == 0: P = 0x2288 + n * 0xc0; break
        c.m[P:P + 0xc0] = c.m[E:E + 0xc0]; c.m[P + 0xb0] = 60; c.m[0x8004] = (P - 0x2288) // 0xc0
    fzed(g, 35, uv); loop()
    def areas():
        if c.m[UNN] < 2: return []
        Bk = r16(UNBK)
        return [(c.m[Bk + 2 + k], c.m[Bk + 0x42 + k], c.m[Bk + 0x102 + k], r16(Bk + 0x202 + 2 * k)) for k in range(r16(Bk)) if c.m[Bk + 0x142 + k] == c.m[UNCH]]
    a0 = areas()
    for n, v in ((113, 40), (114, 40), (115, 70)): cc(g, n, v)
    fzed(g, 19, mod); render(g); g['run'](c, g['u'], 60_000_000); loop()
    L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    return a0, areas(), c.m[E + 0xb0], c.m[E + 0xae], c.m[E + 0xaf], L2, P, E
for uv, name, iv in ((81, '4 SUB', -12), (115, '4 OCT', 12), (89, '4 5TH', 7), (64, '2', 0)):
    for mod, mn in ((48, 'LIBRARY'), (24, 'WAVETABLE')):
        if mn == 'WAVETABLE' and uv != 81: continue
        a0, a1, K, hi, lo, L2, _, E = case(uv, mod)
        n = len(a1); want = [(hi, lo, K, None)] * (n // 2) + [(hi, lo, K - iv, None)] * (n - n // 2) if iv else [(hi, lo, K, None)] * n
        check('TABLE READY' in L2[-3:] and [x[:3] for x in a1] == [w[:3] for w in want] and a1[0][3] == E,
              '%s, %s: the areas follow the table (key %d, range %d-%d): %s (before %s)' % (name, mn, K, lo, hi, [x[:3] for x in a1], [x[:3] for x in a0]))
a0, a1, K, hi, lo, L2, P, E = case(21, 48, dual=True)
check('TABLE READY' in L2[-3:] and a1[0][:3] == (hi, lo, K) and a1[1] == a0[1] and a1[1][3] == P,
      'DUAL SUB, LIBRARY: the edit voice\'s area follows (%s), the picked voice\'s is kept (%s)' % (a1[0][:3], a1[1][:3]))
a0, a1, K, hi, lo, L2, P, E = case(0, 48, empty=True)
check('TABLE READY' in L2[-3:] and a1 == [], 'unison OFF: TABLE READY, no areas touched (%s, %s)' % (L2[-3:], a1))
print('ALL PASS' if ok else 'SOME FAIL')
