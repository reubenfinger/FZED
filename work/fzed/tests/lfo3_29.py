# RH29: LFO 3 (FZED 39 RATE, 40 DEPTH, 41 SHAPE, 42 DESTINATION, 43 MODE, as CC89-93): it moves its destination on
# the edit voice's channel; LFO 2's settings are untouched; matrix sources 14 / 15 read it; leaving FZED takes it off.
#   python3 lfo3_29.py BUILD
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
LB = 0x52a0                                   # channel 1's controller block (LFO 2 / 3 write +0Ah..+0Fh)
lf2 = bytes(c.m[0x81a0:0x81be])
fzed(g, 39, 120); fzed(g, 40, 127); fzed(g, 41, 70); fzed(g, 43, 0)     # rate, depth, square, free
check(bytes(c.m[0x81a0:0x81a6]) == lf2[:6], 'LFO 3 settings leave LFO 2\'s alone')
fzed(g, 42, 20)                               # destination 1: filter cutoff
seen = set()
for k in range(40):
    g['run'](c, g['u'], 60000); seen.add(c.m[LB + 0xf])
check(len(seen) >= 2, 'LFO 3 -> FILTER CUTOFF moves the cutoff offset (%d values: %r)' % (len(seen), sorted(seen)[:6]))
LF3RAW = MAP['LF3RAW']
raws = set()
fzed(g, 42, 0)                                # no destination: only the matrix
cc(g, 10, 90); cc(g, 11, 112)                 # matrix slot 1 source 14 LFO 3
cc(g, 10, 100); cc(g, 11, 127)                # amount
cc(g, 10, 110); cc(g, 11, 8)                  # destination 1 (cutoff)
for k in range(30):
    g['run'](c, g['u'], 60000); raws.add(c.rd16(LF3RAW))
check(len(raws) >= 2, 'with no destination, the matrix (source 14 LFO 3) keeps it running (%d values)' % len(raws))
check(c.m[0x81a3] == lf2[3] and c.m[0x81a0] == lf2[0], 'LFO 2\'s rate and destination are as before')
c.keyq = [0x14]; g['run'](c, g['u'], 1_500_000)
check(getattr(c, 'exited', False) and c.m[LB + 0xf] == 0, 'ENTER: FZED left, the cutoff offset back to 0')
print('ALL PASS' if ok else 'SOME FAIL')
