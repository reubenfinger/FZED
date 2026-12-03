# RH27: EXT module 12 BAND TEST (sector 65, through the RH27 module remap): the edit voice copied into the first empty
# voice with every word turned over (-x; -32768 -> 32767), the copy picked, Unison DUAL with the copy as layer 2.
#   python3 band27.py BUILD [RST]   (RH28: RST 4 = a take kept, as after recording: Unison still builds; 2 = recording: it does not)
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; RSTV = int(sys.argv[2]) if len(sys.argv) > 2 else 0
sys.argv = [sys.argv[0], B]
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
UNN, UNSV, UNBD = (MAP[k] for k in ('UNN', 'UNSV', 'UNBD')); VPICK = 0x8004
g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
for w in range(g['S'], g['E']):
    v = (w * 2654435761 >> 7) & 0xffff
    if w == g['S'] + 5: v = 0x8000                     # the one word with no opposite
    c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
gs = c.rd16(0x80E8) | (c.rd16(0x80EA) << 16); ae = c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)
srcrec = bytes(c.m[EV:EV + 0xc0]); before = words(g)
slots = [0x2288 + 0xc0 * i for i in range(64)]; free = [v for v in slots if c.rd16(v + 0x10) == 0 and v != EV][0]
c.m[0x8010] = RSTV
fzed(g, 19, 96); render(g); g['run'](c, g['u'], 400000)
L = [x.rstrip() for x in lcds(g)]
d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)
new = d32(free + 8) & 0x1fffff; n = (free - 0x2288) // 0xc0 + 1
cnt = (ae & 0x1fffff) - (gs & 0x1fffff) + 1; g0 = gs & 0x1fffff
s16 = lambda x: x - 65536 if x & 0x8000 else x
cw = [s16(g['wv'](g0 + i)) for i in range(cnt)]; nw = [s16(g['wv'](new + i)) for i in range(cnt)]
want = [min(-x, 32767) for x in cw]
if 1 <= RSTV <= 3: fzed(g, 35, 60); g['run'](c, g['u'], 200000)
else: check('EXT BAND TEST' in L and 'BAND TEST V%02d' % n in L, 'BAND TEST shows its name, then BAND TEST V%02d (%r)' % (n, L[-4:]))
check(c.rd16(0xe04) == EV and words(g) == before and bytes(c.m[EV + 0x20:EV + 0xc0]) == srcrec[0x20:], 'the edit voice is still the edit voice, its sample untouched')
if not 1 <= RSTV <= 3: check(c.rd16(free + 0x10) != 0 and nw == want, 'V%02d holds the %d words turned over (-32768 -> 32767): %s' % (n, cnt, 'ok' if nw == want else [(k, cw[k], nw[k]) for k in range(cnt) if nw[k] != want[k]][:3]))
if 1 <= RSTV <= 3: check(c.m[UNN] == 1 and c.m[UNBD] != 1, 'recording (RST %d): no render, and Unison 2 (FZED 35 = 60) refused (UNN %d)' % (RSTV, c.m[UNN]))
else: check(c.m[VPICK] == n - 1 and c.m[UNN] == 2 and c.rd16(UNSV) == free and c.m[UNBD] == 1, 'V%02d picked and Unison DUAL with it as layer 2 (pick %d, UNN %d, UNSV %04X, band %d)' % (n, c.m[VPICK], c.m[UNN], c.rd16(UNSV), c.m[UNBD]))
print('ALL PASS' if ok else 'SOME FAIL')
