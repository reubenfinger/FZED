# RH32: DISINTEGRATE ON / OFF (FZED 44). With HISS / DECAY / DROPOUTS set, live FX play the sound untouched while it is
# off (the default at start), and disintegrate once it is on.
#   python3 dis32.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']; winread(c)
for w in range(g['S'], g['E']):
    v = (w * 2654435761 >> 9) & 0x3fff
    c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
x = words(g)
cc(g, 112, 12); cc(g, 116, 0)                       # WAVEFOLDER, output 0? keep simple: mix 0 so live FX pass the sound
cc(g, 117, 0)
fzed(g, 20, 127); fzed(g, 21, 127); fzed(g, 22, 127)    # HISS, DECAY, DROPOUTS
cc(g, 119, 127); g['run'](c, g['u'], 6_000_000)
off = words(g)
check(off == x, 'DISINTEGRATE OFF (the default): live FX with mix 0 leave the sound as it was (%d of %d words differ)' % (sum(1 for a, b in zip(off, x) if a != b), len(x)))
cc(g, 119, 0); g['run'](c, g['u'], 500_000)
fzed(g, 44, 127); cc(g, 119, 127); g['run'](c, g['u'], 6_000_000)
on = words(g)
check(on != x, 'DISINTEGRATE ON: the sound disintegrates (%d words differ)' % sum(1 for a, b in zip(on, x) if a != b))
cc(g, 119, 0); g['run'](c, g['u'], 500_000)
fzed(g, 44, 0); cc(g, 119, 127); g['run'](c, g['u'], 6_000_000)
off2 = words(g)
check(off2 == x, 'OFF again: as it was (%d words differ)' % sum(1 for a, b in zip(off2, x) if a != b))
print('ALL PASS' if ok else 'SOME FAIL')
