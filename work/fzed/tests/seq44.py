# RH44: the sequencer (FZED 52-63; fx/seq.asm, fx/seqset.asm, fx/ov28.asm, fx/seqp2.mac) against a model of it, and
# the matrix taking a destination only once its control has rested.
# Own tempo (120 BPM, 1/16: a step every 12,960 units of 40Ah) and MIDI clock (Start, 6 clocks a step); ARP over notes
# held on SEQ IN (channel 16): its orders, octaves, AS PLAYED, the scale run from one note; LATCH; EUCLID hits; TURING's
# register (locked; density); WOLFRAM's generations; GATE; CUE (a bend before each note, the voice in CUE play mode)
# and REVERSE steps; stopping (the note off, the play mode and bend back); a live FX or capture stops it; the engine read
# again after another overlay or THT used its room (capture stops it by the same test as a live FX: not run here).
# RH44b: SEQ IN START/STOP; paced LCD lines only just after a step. RH44c: LOOP TIME while it plays. RH44d: HUMAN VEL, TIME. RH45c: SEQ MOD A / B, SEQ OUT.
#   python3 seq44.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]; sys.path.insert(0, T)
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_
g = boot(); c = g['c']; u = g['u']
M = lambda k: MAP[k]
ORIG, CVAL, LVON, CAPON, MXD = 0x80D0, 0xD0FD, 0x8344, 0xD2DA, 0xD1A0
EV = g['EV']
ev = []                                            # (time, status, data 1, data 2) of every FZ call 33h
disk = []
prev = c.int3
def i3():
    sp = c.r['sp']; fn = c.rd16(sp); a = [c.rd16(sp + 2 * i) for i in range(1, 5)]
    if fn == 0x33: ev.append((int(L.real) & 0xffff, a[0], a[1], a[2]))   # (RH46g: real time, fzloss.py)
    if fn == 0xbf: disk.append(a[0])
    prev()
c.int3 = i3
from fzloss import FZLoss          # RH46g: the FZ's clock losing ticks as on the FZ (the sequencer's own tempo gives
L = FZLoss(c, lambda n: g['run'](c, u, n)); L.on = True     # them back); times in real time
run = L.run
def ons(since=0): return [e for e in ev[since:] if e[1] == 0x90]
def notes(since=0): return [e[2] for e in ons(since)]
def keys(*ks, st=0x9f, v=100):
    for k in ks: g['midi'](c, st, k, v)
    run(20000)
def seqset(k, v): fzed(g, k, v)
P = lambda i: c.m[M('SQP') + i]
STEP = 12960
def steps_between(es): return [round(((b[0] - a[0]) & 0xffff) / STEP) for a, b in zip(es, es[1:])]
def same(got, want):                               # (the first may be a step already under way when the test set things)
    return len(got) >= 6 and (got == want[:len(got)] or got[1:] == want[:len(got) - 1])

SCL = [0xfff, 0xab5, 0x5ad, 0x6ad, 0x5ab, 0xad5, 0x6b5, 0x9ad, 0x295, 0x4a9, 0x4e9, 0x555, 0x001, 0x081, 0x091, 0x089]
RULES = [30, 45, 57, 60, 73, 86, 89, 90, 101, 105, 110, 124, 135, 150, 165, 225]
def clamp(n):
    while n > 127: n -= 12
    return n
def pitch(d, held, root, scale_v):
    if held:
        o, i = divmod(d, len(held)); return clamp(held[i] + 12 * o)
    m = SCL[scale_v >> 3]; bits = [b for b in range(12) if m >> b & 1]; o, k = divmod(d, len(bits))
    return clamp(root + bits[k] + 12 * o)
def arp_model(played, order, rng_v, scale_v, steps):
    held = sorted(played) if order < 6 else list(played); root = None
    if len(held) == 1 and scale_v >= 8:
        root = held[0]; n = bin(SCL[scale_v >> 3]).count('1'); held = []
    else: n = len(held)
    T_ = n * ((rng_v >> 5) + 1); out = []
    for cnt in range(steps):
        if T_ == 1: i = 0
        elif order in (2, 3, 4):
            P_ = 2 * T_ if order == 4 else 2 * T_ - 2; p = cnt % P_
            i = p if p < T_ else (P_ - 1 - p if order == 4 else P_ - p)
            if order == 3: i = T_ - 1 - i
        else:
            i = cnt % T_
            if order == 1: i = T_ - 1 - i
        out.append(pitch(i, held, root, scale_v))
    return out
def wol_model(W, rule, seed, R, root, steps):
    row, col, out = seed, 0, []
    bit = lambda i: (row >> (W - 1 if i < 0 else (0 if i >= W else i))) & 1
    for _ in range(steps):
        x = ((row >> col) | (row << (16 - col))) & 0xffff if col else row
        dl = x & 0xff
        out.append(pitch((((dl >> 1) & 7) * R) >> 3, [], root, 8) if dl & 1 else None)
        col += 1
        if col == W:
            col, new = 0, 0
            for ch in range(W - 1, -1, -1):
                new = ((new << 1) | ((rule >> ((bit(ch + 1) << 2) | (bit(ch) << 1) | bit(ch - 1))) & 1)) & 0xffff
            row = new or (1 << (W >> 1))
    return out

c.wr16(0x40a, 0); run(200000)
ROOT = c.m[EV + 0xb0]
check(c.rd16(0xd400) != 0x404c, 'off at start-up: the engine not loaded')
check([P(i) for i in range(12)] == [0, 32, 60, 64, 0, 127, 0, 8, 0, 15, 0, 0], 'start-up settings: off, 1/16, 120 BPM, gate 64, 16 steps, MAJOR, SEQ IN 16')

# ---- ARP on its own tempo
l0, d0, n0 = len(lcds(g)), len(disk), len(ev)
seqset(52, 16); run(400000)
check(c.rd16(0xd400) == 0x404c and c.rd16(0xbe00) == 0x404d and disk[d0:d0 + 2] == [76, 77], 'ARP: both parts read (sectors %r)' % disk[d0:])
check('SEQ ARP' in lcds(g)[l0:], 'the FZ shows SEQ ARP (%r)' % lcds(g)[l0:][-2:])
check(not ons(n0), 'nothing held: nothing plays')
keys(64, 60, 67)
check(c.m[M('SQHN')] == 3, 'three notes held on SEQ IN')
n0 = len(ev); run(2_400_000)
got = notes(n0)
check(same(got, arp_model([64, 60, 67], 0, 0, 8, len(got))), 'ARP UP over C E G: %r' % got[:9])
dt = [(b[0] - a[0]) & 0xffff for a, b in zip(ons(n0), ons(n0)[1:])]
check(len(dt) > 5 and all(abs(x - STEP) <= 250 for x in dt), 'a step every 12,960 units (1/16 at 120 BPM): %r' % dt[:6])
gl = []
for a in ons(n0)[:-1]:
    off = next((b for b in ev[ev.index(a) + 1:] if b[1] == 0x80 and b[2] == a[2]), None)
    if off: gl.append((off[0] - a[0]) & 0xffff)
check(gl and all(abs(x - 3 * 2160) <= 250 for x in gl), 'GATE 64: each note off 3 clock ticks after it starts: %r' % gl[:5])
for order in (1, 2, 3, 4):
    seqset(56, order * 16); seqset(60, 32)
    n0 = len(ev); c.m[M('SQAI')] = 0; run(2_400_000)
    got = notes(n0)
    check(same(got, arp_model([64, 60, 67], order, 32, 8, len(got))), 'ARP %s over 2 octaves: %r' % (['', 'DOWN', 'UP-DOWN', 'DOWN-UP', 'UP+DOWN'][order], got[:11]))
seqset(56, 96); n0 = len(ev); c.m[M('SQAI')] = 0; run(1_600_000)
got = notes(n0)
check(same(got, arp_model([64, 60, 67], 6, 32, 8, len(got))), 'ARP AS PLAYED: %r' % got[:7])
seqset(56, 80); n0 = len(ev); run(1_600_000)
check(set(notes(n0)) <= {60, 64, 67, 72, 76, 79} and len(set(notes(n0))) > 2, 'ARP RANDOM: from the six notes (%r)' % notes(n0)[:8])
seqset(56, 0); seqset(60, 0)
keys(64, 67, st=0x8f, v=0)
check(c.m[M('SQHN')] == 1, 'two let go: one held')
n0 = len(ev); c.m[M('SQAI')] = 0; run(2_400_000)
got = notes(n0)
check(same(got, arp_model([60], 0, 0, 8, len(got))), 'one note held: ARP runs up MAJOR from it: %r' % got[:8])
seqset(59, 0); n0 = len(ev); run(800000)
check(set(notes(n0)) == {60}, 'CHROMATIC: the one note repeats (%r)' % notes(n0)[:4])
seqset(59, 8)
keys(60, st=0x8f, v=0); n0 = len(ev); run(800000)
check(not ons(n0) and c.m[M('SQSN')] == 0xff, 'all let go: ARP rests, nothing sounding')

# ---- LATCH
seqset(61, 15 + 64); keys(62, 65, v=90); keys(62, 65, st=0x8f, v=0)
n0 = len(ev); run(1_200_000)
check(c.m[M('SQHN')] == 2 and set(notes(n0)) == {62, 65}, 'LATCH: let go, still playing D F (%r)' % notes(n0)[:4])
keys(70, v=80)
check(c.m[M('SQHN')] == 1 and c.m[M('SQHK')] == 70 and c.m[M('SQLV')] == 80, 'LATCH: a key after all were up starts a new chord (velocity as played: 80)')
keys(70, st=0x8f, v=0); seqset(61, 15)
check(c.m[M('SQHN')] == 0, 'SEQ IN changed: the latched notes let go')
keys(60, 64, 67)

# ---- MIDI clock
n0 = len(ev); c.m[M('SQAI')] = 0
g['midi'](c, 0xfa); run(40000)
for i in range(30):
    g['midi'](c, 0xf8); run(30000)
check(notes(n0) == [60, 64, 67, 60, 64] and c.m[M('SQEXT')] == 1, 'MIDI Start + 30 clocks: 5 steps from the first note, on the clock (%r)' % notes(n0))
n1 = len(ev); run(1_500_000)
check(not ons(n1) and c.m[M('SQSN')] == 0xff, 'clock stopped: no steps, the note sounding stopped')
seqset(54, 60); n1 = len(ev); run(1_500_000)
check(len(ons(n1)) >= 3 and c.m[M('SQEXT')] == 0, 'TEMPO turned: its own tempo again')

# ---- EUCLID: 3 of 8 (x..x..x.)
seqset(52, 32); seqset(57, 56); seqset(56, 50); run(100000)
n0 = len(ev); run(4_000_000)
sb = steps_between(ons(n0))
check(len(sb) >= 6 and all(sb[i:i + 3] in ([3, 3, 2], [3, 2, 3], [2, 3, 3]) for i in range(0, len(sb) - 3, 3)), 'EUCLID 3 of 8: steps apart %r' % sb[:8])
check(set(notes(n0)) == {60}, 'RANGE 1: the lowest held note')
seqset(58, 8); n1 = len(ev); run(4_000_000)
check(len(steps_between(ons(n1))) >= 4, 'ROTATE: still 3 of 8 (%r)' % steps_between(ons(n1))[:6])
seqset(58, 0)
keys(60, 64, 67, st=0x8f, v=0)

# ---- TURING: locked, LENGTH 8
c.wr16(M('SQTR'), 0xb5a3)
seqset(52, 48); seqset(56, 0); seqset(57, 56); seqset(60, 56); run(100000)
n0 = len(ev); run(4_000_000)
got = notes(n0)
check(len(got) >= 16 and got[:8] == got[8:16], 'TURING locked, LENGTH 8: 8 notes that repeat %r' % got[:16])
check(set(got) <= set(pitch(d, [], ROOT, 8) for d in range(8)), 'TURING: MAJOR from the voice\'s key (%d), 8 notes of range: %r' % (ROOT, sorted(set(got))))
seqset(58, 127); n0 = len(ev); run(2_000_000)
check(len(notes(n0)) == 0, 'TURING density at the top: all rests (%d)' % len(notes(n0)))
seqset(58, 0); seqset(56, 64); n0 = len(ev); run(4_000_000)
got = notes(n0)
check(len(got) >= 16 and got[:8] != got[8:16], 'TURING SHAPE 64: the loop changes')

# ---- WOLFRAM: rule 30, 8 cells, one cell in the middle
seqset(52, 64); seqset(56, 0); seqset(57, 56); seqset(58, 0); seqset(60, 56); run(30000)
c.wr16(M('SQWR'), 0); c.m[M('SQWC')] = 0
n0 = len(ev); run(6_000_000)
got = notes(n0); want = [x for x in wol_model(8, 30, 1 << 4, 8, ROOT, 80) if x is not None]
check(same(got, want) or got[2:] == want[:len(got) - 2], 'WOLFRAM rule 30, 8 cells: %r (model %r)' % (got[:10], want[:10]))

# ---- CUE and REVERSE
seqset(52, 48); seqset(62, 32); run(100000)
n0 = len(ev); run(1_300_000)
bends = [e for e in ev[n0:] if e[1] == 0xe0]; o = ons(n0)
check(len(o) >= 3 and abs(len(bends) - len(o)) <= 1 and all(e[2] == 0 for e in bends), 'CUE: a bend before each note (%d, %d)' % (len(bends), len(o)))
check(c.rd16(EV + 0x10) == 0x2014, 'CUE: the voice in CUE play mode (%04X)' % c.rd16(EV + 0x10))
check(set(e[2] for e in o) == {pitch(0, [], ROOT, 8)}, 'CUE: one note, the root (%r)' % sorted(set(e[2] for e in o)))
check(len(set(e[3] for e in bends)) > 1 and all(0 <= e[3] < 128 for e in bends), 'CUE: places through the sample %r' % [e[3] for e in bends][:8])
seqset(62, 64); run(100000)
seen = set()
for _ in range(16):
    run(130000); seen.add(c.rd16(EV + 0x10))
check(0x101d in seen and c.rd16(ORIG) in seen, 'REVERSE steps: forward and reversed by the flip bit (%r)' % sorted(hex(x) for x in seen))
seqset(52, 0); run(100000)
check(c.rd16(EV + 0x10) == c.rd16(ORIG) and c.m[M('SQSN')] == 0xff, 'stop: the play mode back, nothing sounding')
check('SEQ OFF' in lcds(g)[-3:], 'SEQ OFF shown')
seqset(62, 32); seqset(52, 48); run(800000); seqset(52, 0); run(50000)
check([e for e in ev if e[1] == 0xe0][-1][3] == 64, 'stop after CUE: the bend back to the middle')
seqset(62, 0)

# ---- a setting shown; read again after D400h / THT were used; a live FX or capture stops it
l0 = len(lcds(g)); seqset(53, 70)
run(100000); check('SEQ 53 070' in lcds(g)[l0:] and 'P=089 070' not in lcds(g)[l0:], 'a setting shows SEQ 53 070, no CC echo (%r)' % lcds(g)[l0:][-2:])
g['midi'](c, 0xb0, 11, 41); run(100000)               # RH46i / Gills Core 164: a CC11 alone after the four sets the
check(c.m[M('SQP') + 1] == 41, 'a CC11 alone after them: the same FZED number again (%d)' % c.m[M('SQP') + 1])   # same number
seqset(53, 32)
seqset(52, 16); run(400000); keys(60)
def outside(lo, hi):                            # (RH45c: never pull the code from under the instruction running; RH46b:
    while c.ip != M('MAIN.lp'): run(1)           # nor from under a call still in progress: wait for the main loop's top)
outside(0xd400, 0xd800); d0 = len(disk); c.m[0xd400:0xd800] = bytes(0x400); run(400000)
check(disk[d0:d0 + 1] == [76], 'D400h used by something else: read again (%r)' % disk[d0:])
outside(0xbe00, 0xc200); d0 = len(disk); c.m[CVAL] = 1; c.m[0xbe00:0xbe10] = bytes(16); run(400000)
check(disk[d0:] == [77] and c.m[CVAL] == 0, 'THT used: the second part read again, the live FX curve to be built again')
n0 = len(ev); run(800000)
check(len(ons(n0)) >= 4, 'and it plays on')
c.m[LVON] = 1; run(200000)
check(P(0) == 0 and c.m[M('SQSN')] == 0xff, 'a live FX on: the sequencer stops, its note off')
c.m[LVON] = 0

# ---- the matrix: a destination only once its control has rested (0.25 s = 25,000 units: 156,000 steps here)
def ccq(n, v): g['midi'](c, 0xb0, n, v); run(20000)
act = c.m[0x83C7]
r1 = MXD + act * 10
ccq(10, 110); ccq(11, 72)                           # route 1 -> LOOP WINDOW (9)
check(c.m[r1] == 0 and c.rd16(M('MXP')) == act * 10, 'route 1: quiet while its destination is being turned')
run(200000)
check(c.m[r1] == 9 and c.rd16(M('MXP')) == 0xffff, 'and LOOP WINDOW taken once the control rested (%d)' % c.m[r1])
ccq(11, 64); ccq(11, 8)                             # through SAMPLE START (8) to CUTOFF (1)
check(c.m[r1] == 0, 'passing SAMPLE START: nothing taken')
run(200000)
check(c.m[r1] == 1, 'CUTOFF taken at the end (%d)' % c.m[r1])
ccq(10, 111); ccq(11, 24); ccq(10, 110); ccq(11, 16)
check(c.m[r1 + 1] == 3 and c.m[r1] == 0, 'another route turned meanwhile: the first takes its destination at once (%d)' % c.m[r1 + 1])
run(200000)
check(c.m[r1] == 2, 'then the second (%d)' % c.m[r1])

# ---- RH44b: SEQ IN START/STOP (MIDI Start / Continue / Stop); the paced LCD only just after a step
seqset(52, 16); seqset(54, 60); seqset(56, 0); seqset(60, 0); run(400000); keys(60, 64, 67)
seqset(61, 15 + 32)
check(c.m[M('SQHN')] == 3, 'START/STOP turned on: the notes held are kept')
g['midi'](c, 0xfc); run(40000)
n0 = len(ev); run(1_200_000)
check(not ons(n0) and c.m[M('SQSN')] == 0xff, 'START/STOP, after a MIDI Stop: nothing plays')
g['midi'](c, 0xfb); run(40000)
n0 = len(ev); run(1_200_000)
check(len(ons(n0)) >= 4, 'MIDI Continue: it plays (own tempo: %d steps)' % len(ons(n0)))
g['midi'](c, 0xfc); run(40000)
check(c.m[M('SQSN')] == 0xff, 'MIDI Stop: the note sounding stops at once')
n0 = len(ev); run(1_200_000)
check(not ons(n0), 'and nothing more after it')
n0 = len(ev); c.m[M('SQAI')] = 0
g['midi'](c, 0xfa); run(40000)
for i in range(30):
    g['midi'](c, 0xf8); run(30000)
check(notes(n0) == [60, 64, 67, 60, 64], 'MIDI Start + 30 clocks: 5 steps from the first note (%r)' % notes(n0))
g['midi'](c, 0xfc); run(40000); n0 = len(ev)
for i in range(30):
    g['midi'](c, 0xf8); run(30000)
check(not ons(n0) and c.m[M('SQSN')] == 0xff, 'MIDI Stop with the clock still running: nothing plays')
seqset(54, 60); seqset(61, 15); n0 = len(ev); run(1_200_000)
check(len(ons(n0)) >= 4 and c.m[M('SQHN')] == 3, 'START/STOP off: plays with no Start, the notes still held')

lt = []
class TL(list):
    def append(s_, x):
        if x[0] == 'lcd': L.tick(); lt.append(int(L.real) & 0xffff)
        list.append(s_, x)
c.log = TL(c.log)
seqset(52, 32); seqset(57, 56); seqset(56, 127); run(300000)   # EUCLID 8 of 8: a note every step
n0 = len(ev); l0 = len(lt)
for i in range(200):
    g['midi'](c, 0xb0, 74, (i * 3) % 128); run(6000)
st = [e[0] for e in ons(n0)]
def after_step(t): return min(((t - s_) & 0xffff) for s_ in st if ((t - s_) & 0xffff) < 0x8000) if st else 99999
far = [after_step(t) for t in lt[l0:] if after_step(t) > 2500]
check(len(lt) - l0 == 0, 'a CC stream while it plays: no CC echo lines on the screen (RH46f: each held the FZ clock up): %d' % (len(lt) - l0))
dt = [(b - a) & 0xffff for a, b in zip(st, st[1:])]
check(len(dt) > 10 and all(abs(x - STEP) <= 400 for x in dt), 'and the steps keep time: %r' % dt[:8])
l0 = len(lcds(g)); seqset(53, 40); run(100000)            # RH46i: nor the paced value lines (a setting, an FX value)
check(not [x for x in lcds(g)[l0:] if x.startswith('SEQ ')], 'a setting changed while it plays: not shown (RH46i: the Gills and the editor show it) %r' % lcds(g)[l0:])
seqset(53, 32)
seqset(52, 0); run(100000)
check('SEQ OFF' in lcds(g)[-3:], 'and SEQ OFF still shown once it stops')

# ---- RH44c: LOOP TIME while it plays: no disk read, the engine stays, the look itself is not measured
seqset(52, 16); run(400000); keys(60, 64, 67); run(400000)
d0 = len(disk); l0 = len(lcds(g)); fzed(g, 48, 127); run(20000)
check(disk[d0:] == [] and c.rd16(0xd400) == 0x404c, 'LOOP TIME while the sequencer runs: shown from its own part, nothing read from the disk (%r)' % disk[d0:])
check(any(x.startswith('L0') for x in lcds(g)[l0:]), 'the LOOP TIME line shown (%r)' % [x for x in lcds(g)[l0:] if x.startswith('L0')])
n0 = len(ev); run(800000)
check(len(ons(n0)) >= 4, 'and it plays on')
fzed(g, 48, 0); keys(60, 64, 67, st=0x8f, v=0); seqset(52, 0); run(100000)
d0 = len(disk); fzed(g, 48, 127); run(20000)
check(disk[d0:] in ([], [76]), 'sequencer off: LOOP TIME reads the sequencer part if needed (%r)' % disk[d0:])

# ---- RH44d: HUMAN VEL (FZED 64), HUMAN TIME (FZED 65)
seqset(52, 16); seqset(53, 32); seqset(54, 60); seqset(56, 0); seqset(60, 0); seqset(63, 100); seqset(64, 40); run(400000); keys(60, 64, 67)
n0 = len(ev); run(2_400_000)
vs = [e[3] for e in ons(n0)]
check(len(vs) > 10 and len(set(vs)) > 4 and all(60 <= v <= 127 for v in vs) and abs(sum(vs) / len(vs) - 100) < 15, 'HUMAN VEL 40, VELOCITY 100: each note 60-127, spread round 100 (%r)' % vs[:10])
seqset(64, 0); seqset(65, 127); run(100000)
n0 = len(ev); c.m[M('SQAI')] = 0; run(3_000_000)
t = [e[0] for e in ons(n0)]
dt = [(b - a) & 0xffff for a, b in zip(t, t[1:])]
check(len(dt) > 10 and all(STEP - 4300 <= x <= STEP + 4300 for x in dt) and len(set(x // 400 for x in dt)) > 3, 'HUMAN TIME 127: each note up to 39 ms late, steps apart %r' % dt[:8])
check(abs(sum(dt) / len(dt) - STEP) < 600, 'and no drift: a step every %d units on average' % (sum(dt) / len(dt)))
got = notes(n0)
check(same(got, arp_model([60, 64, 67], 0, 0, 8, len(got))), 'and the notes in order (%r)' % got[:7])
gl = []
for a in ons(n0)[:-1]:
    off = next((b for b in ev[ev.index(a) + 1:] if b[1] == 0x80 and b[2] == a[2]), None)
    if off: gl.append((off[0] - a[0]) & 0xffff)
check(gl and all(5100 <= x <= 8800 for x in gl), 'GATE 64 (6,400 units) kept within about half a clock tick (or one more) of the note as played (%r)' % gl[:6])
seqset(65, 0); keys(60, 64, 67, st=0x8f, v=0); seqset(63, 0); seqset(52, 0); run(100000)
check(P(12) == 0 and P(13) == 0, 'FZED 64 / 65 stored (SQP+12, +13)')

# ---- RH45c: SEQ MOD A / B (FZED 66 / 67): a setting follows FX MIX (CC117) / FX PARAMETER (CC94); SEQ OUT (68)
def ccs(n, v): g['midi'](c, 0xb0, n, v); run(30000)
seqset(52, 16); seqset(53, 32); seqset(56, 0); seqset(60, 0); seqset(63, 0); run(400000); keys(60, 64, 67)
seqset(66, 8); ccs(117, 100); run(100000)
check(P(1) == 100, 'SEQ MOD A = RATE: RATE follows FX MIX (CC117 100: %d)' % P(1))
seqset(67, 24); ccs(94, 20); run(100000)
check(P(3) == 20, 'SEQ MOD B = GATE: GATE follows FX PARAMETER (CC94 20: %d)' % P(3))
seqset(66, 72); ccs(117, 5); run(100000)
check(P(9) == 15, 'SEQ MOD A = 9 (SEQ IN) is not a target: SEQ IN kept (%d)' % P(9))
seqset(66, 0); seqset(67, 0); seqset(53, 32); seqset(55, 64); run(100000)
seqset(68, 127); seen = set()
for _ in range(30):
    run(40000); seen.add(c.m[0xD0E0])
check({0, 42, 85} <= seen and len(seen) <= 6 and c.m[0xD0E2 - 4] == 127, 'SEQ OUT: the Pattern sources carry the step\'s place (0, 42, 85 for 3 notes: %r); Pattern Smooth held at the top' % sorted(seen))
seqset(68, 0); keys(60, 64, 67, st=0x8f, v=0); seqset(52, 0); run(100000)
print('ALL PASS' if ok else 'SOME FAIL')
