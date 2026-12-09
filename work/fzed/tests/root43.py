# RH43: AUTO ROOT (FZED 50). The edit voice's original key (+B0h) set to the note of its pitch: sines and a sawtooth
# at known pitches and rates (from an eighth of the way in, or the sustain loop), a detuned note, noise left
# alone (NO PITCH), too short refused, armed again only below 64.
#   python3 root43.py BUILD
import os, sys, math, random
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']; winread(c); run = lambda n: g['run'](c, g['u'], n)
CURV = 0x83C4
def w32(a, v): c.wr16(a, v & 0xffff); c.wr16(a + 2, (v >> 16) & 0xffff)
def wword(w, v): c.wave[2 * w] = v & 0xff; c.wave[2 * w + 1] = (v >> 8) & 0xff
SV = 0x2288 + 0xc0 * 3; c.wr16(CURV, SV)
RATES = [36000, 18000, 9000, 4500]
def voice(fn, rate, secs=0.25, loop=None, a0=0x1000):
    n = int(RATES[rate] * secs)
    for i in range(n): wword(a0 + i, int(fn(i / RATES[rate])) & 0xffff)
    w32(SV, a0); w32(SV + 4, a0 + n); w32(SV + 8, a0); w32(SV + 0xc, a0 + n - 8)
    c.wr16(SV + 0x10, 0x1d7); c.m[SV + 0x12] = 8 if loop is None else 0; c.m[SV + 0x13] = 8
    if loop: w32(SV + 0x14, a0 + loop[0]); w32(SV + 0x34, a0 + loop[1])
    c.m[SV + 0xb1] = rate; c.m[SV + 0xb0] = 60
def root():
    n0 = len(lcds(g)); fzed(g, 50, 0); fzed(g, 50, 127); run(4_000_000)
    return c.m[SV + 0xb0], (lcds(g)[n0:] or [''])[-1]
hz = lambda note: 440 * 2 ** ((note - 69) / 12)
sine = lambda f, a=12000: (lambda t: a * math.sin(2 * math.pi * f * t))
saw = lambda f, a=9000: (lambda t: a * (2 * ((f * t) % 1) - 1))
for note, rate, kind in ((57, 0, 'sine'), (60, 0, 'sine'), (33, 0, 'sine'), (81, 0, 'sine'), (45, 1, 'sine'), (69, 2, 'sine'), (50, 0, 'saw'), (40, 3, 'saw')):
    voice((sine if kind == 'sine' else saw)(hz(note)), rate)
    got, msg = root()
    check(got == note, '%s %.1f Hz at %s: note %d (%r)' % (kind, hz(note), ['36K', '18K', '9K', '4.5K'][rate], got, msg))
voice(sine(hz(62) * 2 ** (30 / 1200)), 0)      # D4, 30 cents sharp: still D4
got, msg = root()
check(got == 62 and msg.startswith('ROOT: D_4'), 'D4 +30 cents: %d %r' % (got, msg))
voice(sine(hz(45)), 0, loop=(5000, 8000))       # the sustain loop is where it looks
for i in range(5000, 8000): wword(0x1000 + i, int(9000 * math.sin(2 * math.pi * hz(52) * i / 36000)) & 0xffff)
got, msg = root()
check(got == 52, 'a voice with a sustain loop: the loop\'s pitch, note %d (%r)' % (got, msg))
rnd = random.Random(3)
voice(lambda t: rnd.randrange(-12000, 12000), 0)
got, msg = root()
check(got == 60 and 'NO PITCH' in msg, 'noise left alone: %r' % msg)
voice(sine(440), 0, secs=0.01)
got, msg = root()
check('SHORT' in msg, 'too short: %r' % msg)
voice(sine(hz(57)), 0); c.m[SV + 0xb0] = 60
n0 = len(lcds(g)); fzed(g, 50, 127); run(2_000_000)
check(c.m[SV + 0xb0] == 60, 'a second value above 64 without going below does nothing')
print('ALL PASS' if ok else 'SOME FAIL')
