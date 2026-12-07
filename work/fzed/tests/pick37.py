# RH37: VOICE PICK (FZED 11): one step per voice that holds a sound (mode word set and memory), past the last: the last;
# empty slots still marked as voices (mode word set, no memory) are skipped.
#   python3 pick37.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
VPICK = 0x8004
g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
V = lambda n: 0x2288 + 0xc0 * n
gs = c.rd16(0x80E8) | (c.rd16(0x80EA) << 16); ae = c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)
for k, v in ((0, gs & 0xffff), (2, gs >> 16), (4, (ae + 1) & 0xffff), (6, (ae + 1) >> 16)):   # the edit voice's memory area
    c.m[EV + k] = v & 0xff; c.m[EV + k + 1] = v >> 8
for n in range(64):
    if V(n) != EV: c.m[V(n):V(n) + 0xc0] = bytes(0xc0)
def make(n, words):
    c.m[V(n):V(n) + 0xc0] = c.m[EV:EV + 0xc0]
    a = c.rd16(EV) | (c.rd16(EV + 2) & 0x1f) << 16
    e = a + words
    for k, v in ((4, e & 0xffff), (6, (c.rd16(EV + 6) & 0xffe0) | (e >> 16))): c.m[V(n) + k] = v & 0xff; c.m[V(n) + k + 1] = v >> 8
first = (EV - 0x2288) // 0xc0
A, Bv = [n for n in (5, 6, 7, 8) if n != first][:2]
sound = sorted({first, A, Bv}); ghosts = [n for n in (1, 2, 3, 4, 9, 10) if n != first][:4]
make(A, 100); make(Bv, 100)
for n in ghosts: make(n, 0)
got = []
S_L2 = int([l.split()[0] for l in open(os.path.join(B, 'fzed.map')) if l.split()[-1:] == ['S_L2']][0], 16)
lines = []
for v in (0, 1, 2, 3, 4, 5, 6, 7, 40, 127):   # RH39: two values a step (Gills PICK = value / 2 + 1)
    fzed(g, 11, v); got.append(c.m[VPICK]); lines.append(bytes(c.m[S_L2:S_L2 + 3]).decode('latin1'))
want = [sound[0], sound[0], sound[1], sound[1], sound[2], sound[2], sound[2], sound[2], sound[2], sound[2]]
check(got == want, 'pick values 0-7, 40, 127 -> voices %r (want %r; ghosts %r skipped)' % ([x + 1 for x in got], [x + 1 for x in want], [x + 1 for x in ghosts]))
check(lines == ['>%02d' % (x + 1) for x in want], 'the preview names the voice picked, past the last too: %r' % lines)  # RH39
print('ALL PASS' if ok else 'SOME FAIL')
