# RH28: the undo overlay (sector 64). Render and Normalise first copy the words they change into a voice named UNDO;
# FZED 38 A/B (>= 120, again after < 64) swaps the edit voice's words and the copy's; no room: NO UNDO: MEMORY, nothing
# done, the next press goes ahead; leaving FZED deletes the copy.
#   python3 undo28.py BUILD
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
UVS, UAB = MAP['UVS'], MAP['UAB']
g = boot(); c = g['c']; winread(c); EV = c.rd16(0xe04)
for w in range(g['S'], g['E']):
    v = (w * 2654435761 >> 9) & 0x3fff
    c.wave[w * 2] = v & 0xff; c.wave[w * 2 + 1] = v >> 8
gs = c.rd16(0x80E8) | (c.rd16(0x80EA) << 16); ae = c.rd16(0x80F0) | (c.rd16(0x80F2) << 16)
for k, v in ((0, gs & 0xffff), (2, gs >> 16), (4, (ae + 1) & 0xffff), (6, (ae + 1) >> 16)):   # the voice's memory area
    c.m[EV + k] = v & 0xff; c.m[EV + k + 1] = v >> 8
g0 = gs & 0x1fffff; cnt = (ae & 0x1fffff) - g0 + 1
rng = lambda base: [g['wv'](base + i) for i in range(cnt)]
d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)
orig = rng(g0)
slots = [0x2288 + 0xc0 * i for i in range(64)]
L0 = len(lcds(g))
def msgs(): return [x.rstrip() for x in lcds(g)[L0:]]

# 1. no room: every empty voice taken -> NO UNDO: MEMORY, nothing rendered; the second press renders
cc(g, 112, 55); cc(g, 115, 100); cc(g, 117, 127)       # BIT MANGLE, high-bit mask, fully wet
fake = [v for v in slots if c.rd16(v + 0x10) == 0 and v != EV]
for v in fake: c.m[v + 0x10] = 1
render(g)
check('NO UNDO: MEMORY' in msgs() and rng(g0) == orig and c.rd16(UVS) == 0, 'no empty voice: NO UNDO: MEMORY, sample untouched (%r)' % msgs()[-3:])
L0 = len(lcds(g)); render(g)
r1 = rng(g0)
check(r1 != orig and c.rd16(UVS) == 0, 'the next press renders without an undo')
for v in fake: c.m[v + 0x10] = 0
c.wave_restore = None
# put the original back for the rest
for i2, v in enumerate(orig): c.wave[(g0 + i2) * 2] = v & 0xff; c.wave[(g0 + i2) * 2 + 1] = v >> 8

# 2. Render makes the UNDO copy
L0 = len(lcds(g)); render(g)
rend = rng(g0); uv = c.rd16(UVS)
check(rend != orig and uv != 0 and bytes(c.m[uv + 0xb2:uv + 0xbe]) == b'UNDO        ', 'Render: the sample changed, UNDO voice V%02d made' % ((uv - 0x2288) // 0xc0 + 1 if uv else 0))
un = d32(uv + 8) & 0x1fffff if uv else 0
check(uv and rng(un) == orig and (d32(uv + 0xc) & 0x1fffff) == un + cnt - 1, 'the UNDO voice holds the %d words as they were' % cnt)

# 3. A/B swaps, once per press (re-armed below 64)
L0 = len(lcds(g)); fzed(g, 38, 127)
check(rng(g0) == orig and rng(un) == rend and 'A/B: BEFORE' in msgs() and c.m[UAB] == 1, 'A/B: the edit voice plays it as before (%r)' % msgs()[-2:])
fzed(g, 38, 127)
check(rng(g0) == orig, 'A/B held at 127: nothing more')
L0 = len(lcds(g)); fzed(g, 38, 0); fzed(g, 38, 127)
check(rng(g0) == rend and rng(un) == orig and 'A/B: RENDER' in msgs() and c.m[UAB] == 0, 'A/B again: the render back (%r)' % msgs()[-2:])

# 4. a second Render replaces the copy (the last one deleted first)
L0 = len(lcds(g)); fzed(g, 38, 0); cc(g, 115, 20); render(g)
rend2 = rng(g0); uv2 = c.rd16(UVS)
names = [bytes(c.m[v + 0xb2:v + 0xb6]) for v in slots if c.rd16(v + 0x10)]
check(uv2 and rng(d32(uv2 + 8) & 0x1fffff) == rend and names.count(b'UNDO') == 1, 'a second Render: one UNDO voice, holding the first render')

# 5. Normalise makes its own copy
L0 = len(lcds(g)); cc(g, 101, 0); cc(g, 101, 127); g['run'](c, g['u'], 3_000_000)
uv3 = c.rd16(UVS); nrm = rng(g0)
check(uv3 and rng(d32(uv3 + 8) & 0x1fffff) == rend2 and nrm != rend2, 'Normalise: UNDO holds the words before it (%r)' % msgs()[-2:])
L0 = len(lcds(g)); fzed(g, 38, 127)
check(rng(g0) == rend2, 'A/B after Normalise: back to before it')

# 5b. Render with live FX on: the copy is the clean words (as before the live FX), the render keeps what they give
fzed(g, 38, 0); cc(g, 115, 90); cc(g, 119, 127); g['run'](c, g['u'], 3_000_000)
live = rng(g0)
L0 = len(lcds(g)); render(g)
uv4 = c.rd16(UVS); r4 = rng(g0)
check(live != rend2 and uv4 and rng(d32(uv4 + 8) & 0x1fffff) == rend2 and r4 != rend2 and c.m[0x8344] == 0, 'Render with live FX on: UNDO holds the clean words, the render kept (%r)' % msgs()[-2:])
L0 = len(lcds(g)); fzed(g, 38, 127)
check(rng(g0) == rend2, 'A/B: back to before the live FX and the render')

c.keyq = [0x14]; g['run'](c, g['u'], 1_500_000)
ex = getattr(c, 'exited', False); c.exited = False      # (the model stops at the FZ's exit call; on the FZ it returns,
try: g['run'](c, g['u'], 300_000)                          # XRUN ends and XGO deletes the copy)
except Exception as e: pass
dels = [x for x in g['calls'] if x[0] == 'del']
check(ex and c.rd16(uv3 + 0x10) == 0 and ('del', hex(uv3)) in dels, 'ENTER: FZED left, then the UNDO voice deleted (%r)' % dels[-2:])
print('ALL PASS' if ok else 'SOME FAIL')
