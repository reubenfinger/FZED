# RH14: SMOOTH frames (CC114 / FZED 32 bands 4-6: 129 / 257 / 513 frames, 33 key frames, the rest crossfaded by WTCOM,
# sector 58), FZED 37 RATE (36k / 18k / 9k / 4.5k: the frame's words halved for each step, the same original key, the
# voice's rate and a pitch word for the rounding) and ADDITIVE's PARTIALS shape.
#   python3 smooth.py BUILD   (a folder holding fzedflat.bin and fzed.map)
import os, sys, math
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
sys.argv = [sys.argv[0], sys.argv[1]]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
i = src.index('FL = open(os.path.join(BUILD'); j = src.index('for ty, fr, ln, sw, label in'); exec(src[i:j])   # the WAVETABLE model (table())
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
s16 = lambda v: v - 65536 if v & 0x8000 else v
def make(module, ccs, fz=(), rate=0, run=20_000_000):
    g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
    c.wr16(EV + 0x10, 0)                    # an empty edit voice: new memory
    c.wr16(EV + 0x74, 0x0123)               # a pitch left from before (WTCOM sets its own)
    fzed(g, 37, rate * 32 + 8)
    for n, v in ccs: cc(g, n, v)
    for k, v in fz: fzed(g, k, v)
    fzed(g, 19, module * 8)
    c.log.clear(); render(g); g['run'](c, g['u'], run)
    d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)
    st = d32(EV + 8) & 0x1fffff; pe = d32(EV + 0xc) & 0x1fffff; L = (d32(EV + 0x34) & 0x1fffff) - (d32(EV + 0x14) & 0x1fffff)
    fr = lambda k: [s16(g['wv'](st + k * L + i)) for i in range(L)]
    lcd = [x[2].strip() for x in c.log if x[0] == 'lcd']
    return g, c, EV, st, pe, L, fr, lcd
def blend(a, b, j, sh):
    S = 1 << sh
    return [((x * (S - j) + y * j) >> sh) for x, y in zip(a, b)]

# 1. WAVETABLE MORPH, SMOOTH 129 (FRAMES 82: band 4), 327 words
g, c, EV, st, pe, L, fr, lcd = make(3, ((113, 3 * 32 + 8), (114, 82), (115, 60), (116, 127)))
model = table(3, 129, 327, 127)
mf = lambda k: [s16(x) for x in model[k * 327:(k + 1) * 327]]
keys_ok = all(fr(k) == mf(k) for k in range(0, 129, 4))
mid_ok = all(fr(4 * k + j) == blend(fr(4 * k), fr(4 * k + 4), j, 2) for k in range(32) for j in (1, 2, 3))
check(L == 327 and pe - st == 129 * 327 + 8 and keys_ok, 'SMOOTH 129: 129 frames of 327 words, the 33 key frames (every 4th) as WAVETABLE makes them (%s)' % lcd[-1:])
check(mid_ok, 'SMOOTH 129: every frame between two key frames is their crossfade (x 3/4 + 1/4, 1/2, 1/4 + 3/4)')
check(c.m[EV + 0xb0] == 45 and c.m[EV + 0xb1] == 0 and c.rd16(EV + 0x74) == (-4) & 0xffff, 'key 45, rate 36k, pitch word -4 (327 words: 1.4 cents) (%d %d %04X)' % (c.m[EV + 0xb0], c.m[EV + 0xb1], c.rd16(EV + 0x74)))
check(fr(128)[:8] == [s16(g['wv'](st + 129 * 327 + i)) for i in range(8)], 'the 8 guard words continue the last frame')

# 2. RATE 18k: 1309-word band -> 655 words, key 21, rate 1, pitch +3
g, c, EV, st, pe, L, fr, lcd = make(3, ((113, 8), (114, 64), (115, 127), (116, 127)), rate=1, run=40_000_000)
model = table(0, 64, 655, 127)
check(L == 655 and pe - st == 64 * 655 + 8 and all(fr(k) == [s16(x) for x in model[k * 655:(k + 1) * 655]] for k in range(64)),
      'RATE 18k: LENGTH 1309 (A0) makes 64 frames of 655 words, as the model (%s)' % lcd[-1:])
check(c.m[EV + 0xb0] == 21 and c.m[EV + 0xb1] == 1 and c.rd16(EV + 0x74) == 3, 'RATE 18k: key 21 (A0) kept, the voice at 18k, pitch word +3 (%d %d %04X)' % (c.m[EV + 0xb0], c.m[EV + 0xb1], c.rd16(EV + 0x74)))

# 3. RATE 4.5k: 82-word band -> 10 words, pitch -100 (39 cents)
g, c, EV, st, pe, L, fr, lcd = make(3, ((113, 40), (114, 9), (115, 0), (116, 127)), rate=3)
check(L == 10 and pe - st == 8 * 10 + 8 and c.m[EV + 0xb0] == 69 and c.m[EV + 0xb1] == 3 and c.rd16(EV + 0x74) == (-100) & 0xffff,
      'RATE 4.5k: LENGTH 82 (A4) is 10 words, key 69, rate 4.5k, pitch word -100 (L %d, %04X)' % (L, c.rd16(EV + 0x74)))

# 4. WAVETABLE 2 SMOOTH 257 (band 5)
g, c, EV, st, pe, L, fr, lcd = make(4, ((113, 2 * 32 + 8), (114, 100), (115, 30), (116, 127)), run=40_000_000)
check(L == 164 and pe - st == 257 * 164 + 8 and all(fr(8 * k + j) == blend(fr(8 * k), fr(8 * k + 8), j, 3) for k in (0, 7, 31) for j in range(1, 8)) and fr(0) != fr(256),
      'WAVETABLE 2 SMOOTH 257: key frames every 8th, the 7 between crossfaded (%s)' % lcd[-1:])

# 5. ADDITIVE PARTIALS, 8 frames: frame k = the first k + 1 harmonics, equal
def amp(w, h):
    n = len(w); re_ = sum(x * math.cos(2 * math.pi * h * i / n) for i, x in enumerate(w)); im = sum(x * math.sin(2 * math.pi * h * i / n) for i, x in enumerate(w))
    return math.hypot(re_, im) * 2 / n
g, c, EV, st, pe, L, fr, lcd = make(5, ((113, 115), (114, 64), (115, 64), (116, 0)), fz=((30, 32), (31, 0), (32, 9), (33, 64)), run=80_000_000)
res = []
for k in range(8):
    w = fr(k); a = [amp(w, h) for h in range(1, 12)]; on = a[:k + 1]; off = a[k + 1:]
    res.append(min(on) > 0.9 * max(on) and (not off or max(off) < 0.02 * max(on)) and max(abs(x) for x in w) in range(29990, 30001))
check(L == 327 and all(res) and 'ADDITIVE OK' in lcd, 'PARTIALS: frame k holds harmonics 1 .. k + 1 at equal level, peak 30000 (%s; %s)' % (res, lcd[-1:]))
g, c, EV, st, pe, L, fr, lcd = make(5, ((113, 115), (114, 64), (115, 64), (116, 0)), fz=((30, 32), (31, 8), (32, 27), (33, 64)), run=120_000_000)
w = fr(5); a = [amp(w, h) for h in range(1, 14)]
check([h + 1 for h in range(13) if a[h] > 0.1 * max(a)] == [1, 3, 5, 7, 9, 11], 'PARTIALS with COMB (odd family), 16 frames: frame 6 = harmonics 1 3 5 7 9 11 (%s)' % [round(x) for x in a])

# 6. ADDITIVE SMOOTH 129 (FZED 32 = 82), SAW: key frames at peak 30000, the rest crossfaded
g, c, EV, st, pe, L, fr, lcd = make(5, ((113, 40), (114, 64), (115, 64), (116, 30)), fz=((30, 32), (31, 0), (32, 82), (33, 100)), run=400_000_000)
pk = [max(abs(x) for x in fr(k)) for k in range(0, 129, 4)]
check(L == 327 and pe - st == 129 * 327 + 8 and all(p in range(29990, 30001) for p in pk) and all(fr(4 * k + j) == blend(fr(4 * k), fr(4 * k + 4), j, 2) for k in (0, 15, 31) for j in (1, 2, 3)) and 'ADDITIVE OK' in lcd,
      'ADDITIVE SMOOTH 129: 33 key frames at peak 30000, the frames between crossfaded (%s; %s)' % (pk[:3], lcd[-1:]))

# 7. ADDITIVE at RATE 9k: 82 words, harmonics below 41 only
g, c, EV, st, pe, L, fr, lcd = make(5, ((113, 40), (114, 64), (115, 64), (116, 0)), fz=((30, 32), (31, 0), (32, 9), (33, 64)), rate=2, run=40_000_000)
w = fr(0)
check(L == 82 and c.m[EV + 0xb0] == 45 and c.m[EV + 0xb1] == 2 and amp(w, 40) > 100 and amp(w, 41) < 0.05 * amp(w, 40), 'ADDITIVE at 9k: 82 words, key 45, harmonics up to 40, none at 41 (half the words: a sine there samples to nothing) (h40 %.0f, h41 %.1f)' % (amp(w, 40), amp(w, 41)))
print('ALL PASS' if ok else 'SOME FAIL')
