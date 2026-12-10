# RH45d: EXT module 9 REGION (fx/ext16.asm) and module 10 SATURATE (fx/ext17.asm) against models of them, every word.
#   python3 rs45.py BUILD
import os, sys
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and bool(c_)

def s16(v): return ((v + 0x8000) & 0xffff) - 0x8000

def S16(v): return 32767 if v > 32767 else (-32768 if v < -32768 else v)
def gain(o): return o << 6 if o < 64 else 4096 + (o - 64) * 192
def region_model(src, frm, to, act, gn):
    N = len(src); A = (N * frm) >> 7; B = (N * (to + 1)) >> 7; L = max(0, B - A); a = act >> 5
    T_ = 0 if a == 0 else gain(gn); s = 0
    while (L >> s) >= 32768: s += 1
    out = []
    for P, w in enumerate(src):
        d = P - A; x = s16(w)
        if 0 <= d < L:
            if a < 2:
                e = min(d, 32, L - 1 - d); g = 4096 + (((T_ - 4096) * e) >> 5)
            else:
                r = ((d >> s) << 12) // (L >> s); g = r if a == 2 else 4096 - r
            x = S16((x * g) >> 12)
        out.append(x & 0xffff)
    return out
def cub(c, lim, k):
    c = max(-lim, min(lim, c)); c2 = (c * c) >> 15; c3 = (c * c2) >> 14
    return max(-16383, min(16383, c - ((c3 * k) >> 15)))
def sat_model(src, shape, drv, ch, o):
    S = shape // 43; DV = 4096 + 224 * drv; K = 4096 + 32 * ch if S != 1 else 32767 - 240 * ch; O = gain(o); lp = 0; out = []
    q12 = lambda a, b: S16((a * b) >> 12)
    for w in src:
        x = q12(s16(w) >> 1, DV)
        if S == 2: y = cub(x, 23170, 10923)
        elif S == 0 and x < 0:
            y = cub(q12(x, K), 24576, 9710); y = int((y << 12) / K)          # idiv: towards 0
        else:
            y = cub(x, 24576, 9710)
            if S == 1: lp += ((y - lp) * K) >> 15; y = lp
        out.append(q12(S16(y * 2), O) & 0xffff)
    return out
def tone(g):
    S, E = g['S'], g['E']; out = []
    for i in range(E - S):
        v = int(21000 * math.sin(i * 0.07) + 6000 * math.sin(i * 0.53)) + ((i * 29) % 17 - 8)
        out.append(v & 0xffff); g['c'].wave[(S + i) * 2] = v & 0xff; g['c'].wave[(S + i) * 2 + 1] = (v >> 8) & 0xff
    return out
import math
for sets in [(20, 60, 0, 64), (40, 90, 40, 110), (0, 127, 70, 64), (64, 100, 120, 64), (90, 30, 10, 64)]:
    g = boot(); before = tone(g)
    for n_, v in zip((113, 114, 115, 116), sets): cc(g, n_, v)
    fzed(g, 19, 76); render(g); g['run'](g['c'], g['u'], 10_000_000); after = words(g)
    exp = region_model(before, *sets)
    d = [k for k, (a, b) in enumerate(zip(after, exp)) if a != b]
    check(not d, 'REGION from/to/action/gain %s (%s): every word as the model (%d differ%s)' % (sets, ['SILENCE', 'GAIN', 'FADE IN', 'FADE OUT'][sets[2] >> 5], len(d),
          (' first at %d: got %04X want %04X' % (d[0], after[d[0]], exp[d[0]])) if d else ''))
for sets in [(10, 40, 0, 64), (10, 100, 90, 64), (60, 60, 80, 70), (110, 80, 0, 64), (120, 127, 0, 40)]:
    g = boot(); before = tone(g)
    for n_, v in zip((113, 114, 115, 116), sets): cc(g, n_, v)
    fzed(g, 19, 84); render(g); g['run'](g['c'], g['u'], 10_000_000); after = words(g)
    exp = sat_model(before, *sets)
    d = [k for k, (a, b) in enumerate(zip(after, exp)) if a != b]
    check(not d and after != before, 'SATURATE shape/drive/character/out %s (%s): every word as the model (%d differ%s)' % (sets, ['TUBE', 'TAPE', 'CONSOLE'][sets[0] // 43], len(d),
          (' first at %d: got %04X want %04X' % (d[0], after[d[0]], exp[d[0]])) if d else ''))
print('ALL PASS' if ok else 'SOME FAIL')
