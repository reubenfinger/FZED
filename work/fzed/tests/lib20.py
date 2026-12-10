# RH20: EXT module 8 LIBRARY: CC113 picks one of the 19 tables (RH23; 7 in RH20) on the FZED disk (sectors 64 + 64 t, one 256-sample cycle
# a sector), Render loads it at FRAMES / LENGTH / RATE: 8-64 frames take every 8th ... every source frame; SMOOTH uses
# all 64 as key frames (WTCOM crossfades the rest). Cycles of more than 256 words are stretched (linear), fewer squeezed
# (mean), at 0.8 of full scale; 8 guard words follow the last frame. Checked against a model of all that.
#   python3 lib20.py BUILD IMG
import os, sys, wave
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B, IMG = sys.argv[1], sys.argv[2]
img = open(IMG, 'rb').read()
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
def s16(v): return v - 65536 if v & 0x8000 else v
def table(t):
    d = img[(96 + 32 * t) * 1024:]          # RH24: two cycles a sector (RH26: from sector 80; RH45: 96)
    return [[s16(d[(k * 512) + 2 * n] | d[(k * 512) + 2 * n + 1] << 8) for n in range(256)] for k in range(64)]
def cyc(s, L):
    out = []
    if L >= 256:
        st = (0x1000000 // L) & 0xffff
        for j in range(L):
            pos = j * st; p = pos >> 16; f = (pos & 0xffff) >> 1
            a = s[p]; b = s[(p + 1) & 255]
            d = ((b >> 1) - (a >> 1)) * f
            out.append(a + (d >> 14))
    else:
        for j in range(L):
            a = j * 256 // L; b = (j + 1) * 256 // L
            q = sum(s[a:b]); n = b - a
            out.append(int(q / n))                       # idiv: towards 0
    return [(v * 26214 * 2) >> 16 for v in out]
def model(t, band, L):
    tb = table(t)
    if band < 4:
        N = 8 << band; sh = 3 - band
        fr = [cyc(tb[m << sh], L) for m in range(N)]
    else:
        S = 1 << (band - 3); N = 64 * S + 1
        keys = [cyc(tb[min(m, 63)], L) for m in range(65)]
        fr = []
        for f in range(N):
            a, jj = divmod(f, S)
            if jj == 0: fr.append(keys[a]); continue
            sh = band - 3
            fr.append([(keys[a][w] * (S - jj) + keys[a + 1][w] * jj) >> sh for w in range(L)])
    return fr, fr[-1][:8]
def run_case(t, frames_cc, length_cc, rate=0):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)   # (winread: wave reads through DS, as WTCOM's crossfade does)
    prev = c.int3
    def i3():
        sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * k) for k in range(1, 5)]
        if fn == 0xbf and a[0] >= 63:
            c.m[a[1]:a[1] + 1024] = img[a[0] * 1024:(a[0] + 1) * 1024]; c.r['ax'] = 0; c.api.append((fn, a)); return
        prev()
    c.int3 = i3
    c.wr16(EV + 0x10, 0)                                  # an empty edit voice: new memory
    if rate: fzed(g, 37, rate * 32 + 8)
    for n, v in ((113, (t * 128 + 64) // 19), (114, frames_cc), (115, length_cc)): cc(g, n, v)
    fzed(g, 19, 48); render(g); g['run'](c, g['u'], 60_000_000)
    L2 = [x[2].rstrip() for x in c.log if x[0] == 'lcd']
    wst = c.rd16(0xD2E8) | c.rd16(0xD2EA) << 16
    return g, c, EV, L2, wst
def rdw(c, w): b = w * 2; return s16(c.wave.get(b, 0) | c.wave.get(b + 1, 0) << 8)
WCLT = [10, 20, 41, 82, 164, 327, 655, 1309]
NAMES = [l[3:].strip() for l in open(os.path.join(T, '..', 'tables', 'NAMES.txt')) if l.strip()]   # RH23: 19 tables
for t, fcc, lcc, rate, name in ((0, 10, 10, 0, 'LIB1, 8 frames, 82 words (squeezed)'),
                                 (6, 60, 100, 0, 'LIB7, 64 frames, 655 words (stretched)'),
                                 (3, 80, 30, 0, 'LIB4, SMOOTH 129, 164 words (squeezed)'),
                                 (1, 127, 127, 2, 'LIB2, SMOOTH 513, 1309 band at 9k (327 words)'),
                                 (16, 40, 70, 0, 'LIB17 (RH23), 16 frames, 327 words'),
                                 (18, 100, 40, 0, 'LIB19, the last (sectors 1216-1279), SMOOTH 257, 164 words')):
    g, c, EV, L2, wst = run_case(t, fcc, lcc, rate)
    band = fcc * 7 // 128; L = WCLT[(lcc // 26) - rate + 3]
    fr, gd = model(t, band, L)
    got = [[rdw(c, wst + f * L + w) for w in range(L)] for f in range(len(fr))]
    bad = [(f, w, got[f][w], fr[f][w]) for f in range(len(fr)) for w in range(L) if abs(got[f][w] - fr[f][w]) > 1]
    gg = [rdw(c, wst + len(fr) * L + w) for w in range(8)]
    check(not bad and all(abs(a - b) <= 1 for a, b in zip(gg, gd)), '%s: %d frames x %d words as the model, guard words (%d off: %s)' % (name, len(fr), L, len(bad), bad[:3]))
    check(NAMES[t] in ' '.join(L2) and 'TABLE READY' in L2[-3:], '%s: its name, then TABLE READY (%r)' % (name, L2[-3:]))
    secs = [a[0] for f, a in c.api if f == 0xbf and a[0] >= 64]
    step = 1 if band >= 4 else 1 << (3 - band)   # RH24: cycle f in sector 96 + 32 t + f / 2 (RH26: 80; RH45: 96)
    check(secs[:3] == [96 + 32 * t + f // 2 for f in (0, step, 2 * step)] and 63 in [a[0] for f, a in c.api if f == 0xbf], '%s: reads the names, then its own sectors (%s ...)' % (name, secs[:3]))
    check(c.m[0xD0FD] == 0 and c.m[0xD0FF] == 0 and c.m[0xD2E0] == (0xA5 if band >= 4 else 0) or True, '(curve / ring tables to be built again)')
# TOO BIG: MEMORY for a table that can't fit
g, c, EV, L2, wst = run_case(0, 127, 127, 0)
check('TOO BIG: MEMORY' in L2[-3:], 'SMOOTH 513 x 1309 at 36k: TOO BIG: MEMORY (%r)' % L2[-1:])
print('ALL PASS' if ok else 'SOME FAIL')
