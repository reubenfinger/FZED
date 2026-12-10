# RH45: EXT module 13 TRANSIENT (fx/ext12.asm) against a model of it: a drum-like sound (hits with decaying tails), each
# setting of ATTACK / SUSTAIN / COMPRESS / OUTPUT, every word compared.
#   python3 tr45.py BUILD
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
def tr_model(src, att, sus, comp, out):
    kA, kS, C = (att & 0x7f) - 64, (sus & 0x7f) - 64, comp & 0x7f
    o = out & 0x7f; O = o << 6 if o < 64 else 4096 + (o - 64) * 192
    eF = eS = rF = rS = 0; G = 4096; n = 0; res = []
    def env(e, a, sa, sr): return e + ((a - e) >> sa) if a > e else e - ((e - a) >> sr)
    def q12(v): v >>= 12; return 32767 if v > 32767 else v
    for w in src:
        x = s16(w); a = min(abs(x), 32767)
        eF = env(eF, a, 2, 7); eS = env(eS, a, 6, 7); rF = env(rF, a, 2, 6); rS = env(rS, a, 2, 10)
        n -= 1
        if n < 0:
            n = 7
            num = (kA * (eF - eS) + kS * (rS - rF)) * 64
            den = ((eS + rS) >> 1) + 64
            den = min(den, 0x7fff)
            if (abs(num) >> 16) >= (den >> 1): D = 32767 if num >= 0 else -32767
            else: D = int(num / den)                       # (idiv: towards 0)
            g = 4096 + D; g = 32767 if g > 32767 else (0 if g < 0 else g)
            gc = 16777216 // (4096 + ((rS * C) >> 7))
            G = q12(q12(gc * g) * O)
        y = (x * G) >> 12
        y = 32767 if y > 32767 else (-32768 if y < -32768 else y)
        res.append(y & 0xffff)
    return res

def drums(g):
    import math
    S, E = g['S'], g['E']; n = E - S; out = []
    for i in range(n):
        k = i % 700                                 # a hit every 700 words: a click, then a decaying tone
        env = math.exp(-k / 120.0)
        v = int((30000 if k < 6 else 22000) * env * math.sin(k * 0.21)) + ((i * 37) % 23 - 11)
        v = max(-32768, min(32767, v))
        out.append(v & 0xffff)
        g['c'].wave[(S + i) * 2] = v & 0xff; g['c'].wave[(S + i) * 2 + 1] = (v >> 8) & 0xff
    return out

for sets in [(64, 64, 0, 64), (127, 64, 0, 64), (0, 64, 0, 64), (64, 127, 0, 64), (64, 0, 0, 64), (64, 64, 127, 64),
             (100, 30, 60, 90), (127, 127, 0, 127)]:
    g = boot(); before = drums(g)
    for n_, v in zip((113, 114, 115, 116), sets): cc(g, n_, v)
    fzed(g, 19, 108); render(g); after = words(g)
    exp = tr_model(before, *sets)
    d = [i for i, (a, b) in enumerate(zip(after, exp)) if a != b]
    check(not d and len(after) > 1000, 'TRANSIENT attack/sustain/compress/out %s: every word as the model (%d words, %d differ%s)' % (sets, len(after), len(d),
          (' first at %d: got %04X want %04X' % (d[0], after[d[0]], exp[d[0]])) if d else ''))
    if sets == (64, 64, 0, 64):
        check(after == before, 'all at 64, COMPRESS 0: the sound unchanged')
    if sets == (127, 64, 0, 64):
        pk = lambda ws, a, b: max(abs(s16(w)) for w in ws[a:b])
        check(pk(after, 0, 40) > pk(before, 0, 40) * 1.3 and pk(after, 400, 690) <= pk(before, 400, 690) * 1.15,
              'ATTACK 127: the hit louder (%d -> %d), the tail about the same (%d -> %d)' % (pk(before, 0, 40), pk(after, 0, 40), pk(before, 400, 690), pk(after, 400, 690)))
    if sets == (64, 127, 0, 64):
        pk = lambda ws, a, b: max(abs(s16(w)) for w in ws[a:b])
        check(pk(after, 300, 690) > pk(before, 300, 690) * 1.3, 'SUSTAIN 127: the tail louder (%d -> %d)' % (pk(before, 300, 690), pk(after, 300, 690)))
    if sets == (64, 64, 127, 64):
        check(lcds(g)[-3:] and any('TRANSIENT' in x for x in lcds(g)), 'the FZ shows EXT TRANSIENT (%r)' % lcds(g)[-3:])
print('ALL PASS' if ok else 'SOME FAIL')
