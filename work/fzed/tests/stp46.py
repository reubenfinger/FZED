# RH46: STEP, the sequencer's fifth mode (MODE 80-95; fx/seqstep.inc in sectors 91 playing / 92 recording).
# Recording from SEQ IN (channel 16): a chord is one step when its last key is let go, heard as it is played; FZED 70
# REST, 71 TIE, 72 BACK; the steps kept in a voice of their own named SEQ STEPS (made once, found again after). Playing:
# each step's chord at RATE for GATE, a TIE carrying the chord before it on, a REST silent; VELOCITY 0 plays the
# recorded velocities; a key held transposes from the first note and the transposition stays after it is let go;
# stopping lets every note of the chord go.
#   python3 stp46.py BUILD
import os, sys
os.environ['FZTIMER'] = '1'
T = os.path.dirname(os.path.abspath(__file__))
B = sys.argv[1]; sys.argv = [sys.argv[0], B]; sys.path.insert(0, T)
src = open(os.path.join(T, 'ext41.py')).read()
exec(src.split('ok = True')[0])
i = src.index('def winread'); j = src.index('g = boot(); c = g', i); exec(src[i:j])
ok = True
def check(c_, msg):
    global ok
    print(('PASS ' if c_ else 'FAIL ') + msg); ok = ok and c_

g = boot(); c = g['c']; u = g['u']; winread(c)
M = lambda k: MAP[k]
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
L = FZLoss(c, lambda n: g['run'](c, u, n), u, MAP, g); L.on = True     # them back); times in real time
run = L.run
def ons(since=0): return [e for e in ev[since:] if e[1] == 0x90]
def offs(since=0): return [e for e in ev[since:] if e[1] == 0x80]
def keys(*ks, st=0x9f, v=100):
    for k in ks: g['midi'](c, st, k, v)
    run(20000)
def seqset(k, v): fzed(g, k, v)
def sounding(es):
    s = set()
    for e in es:
        if e[1] == 0x90: s.add(e[2])
        elif e[1] == 0x80: s.discard(e[2])
    return s
STEP = 12960
SLOTS = [0x2288 + 0xc0 * i for i in range(64)]
d32 = lambda a: c.rd16(a) | (c.rd16(a + 2) << 16)
def seqvoices(): return [v for v in SLOTS if c.rd16(v + 0x10) and bytes(c.m[v + 0xb2:v + 0xbe]) == b'SEQ STEPS   ']
def steps(v):
    w0 = d32(v + 8) & 0x1fffff; wv = g['wv']
    head = [wv(w0 + i) for i in range(3)]
    st = [[wv(w0 + 3 + 3 * k + i) for i in range(3)] for k in range(head[1])] if head[0] in (0x5153, 0x5154) else []
    return head, [([x & 0xff for x in (s[0], s[0] >> 8, s[1], s[1] >> 8) if x & 0xff != 0xff], s[2] & 0xff, s[2] >> 8) for s in st]
def allocs(): return [x for x in g['calls'] if x[0] == 'alloc']
def lcdtail(n0): return [x.rstrip() for x in lcds(g)[n0:]]

c.wr16(0x40a, 0); run(200000)

# ---- STEP chosen: both parts read, nothing to play yet
l0, d0, n0 = len(lcds(g)), len(disk), len(ev)
seqset(52, 88); run(400000)
check(c.rd16(0xd400) == 0x404c and c.rd16(0xbe00) == 0x405b and disk[d0:d0 + 2] == [76, 91], 'STEP: the first part and sector 91 read (%r)' % disk[d0:])
check('SEQ STEP' in lcdtail(l0), 'the FZ shows SEQ STEP (%r)' % lcdtail(l0)[-2:])
check(not ons(n0) and not seqvoices(), 'no SEQ STEPS voice: nothing plays')

# ---- recording (RH46d: the FZ moves the edit voice's sample to make room, as it can: FZED must follow)
l0, d0, a0 = len(lcds(g)), len(disk), len(allocs())
EV = c.rd16(0xe04); MV = 0x1000
def addrs(v): return [d32(v + o) & 0x1fffff for o in [8, 0xc] + list(range(0x14, 0x54, 4))]
check(addrs(EV)[:2] == [d32(0x80e8) & 0x1fffff, d32(0x80ec) & 0x1fffff], 'before: FZED has the edit voice\'s start and end')
prev3 = c.int3
def i3m():
    sp = c.r['sp']; fn = c.rd16(sp)
    prev3()
    if fn == 117:                               # the edit voice's data moved up MV words, its addresses with it
        for o in [8, 0xc] + list(range(0x14, 0x54, 4)):
            w = c.rd16(EV + o) | (c.rd16(EV + o + 2) << 16); lo = (w & 0x1fffff) + MV
            w = (w & ~0x1fffff) | lo; c.wr16(EV + o, w & 0xffff); c.wr16(EV + o + 2, w >> 16)
c.int3 = i3m
seqset(69, 127); run(200000)
c.int3 = prev3
check([d32(0x80e8) & 0x1fffff, d32(0x80ec) & 0x1fffff] == addrs(EV)[:2] and bytes(c.m[0x8100:0x8140]) == bytes(c.m[EV + 0x14:EV + 0x54]),
      'the FZ moved the edit voice to make room: FZED\'s copies (start, end, the loops for Loop Mode Original) moved with it')
sv = seqvoices()
check(c.rd16(0xbe00) == 0x405c and [x for x in disk[d0:] if x >= 91][:3] == [92, 93, 92], 'STEP REC on: sector 92, none yet: 93 makes it, back to 92 (%r)' % disk[d0:])
check(len(sv) == 1 and len(allocs()) == a0 + 1 and allocs()[-1][2] == 400, 'a SEQ STEPS voice made, 400 words (%r)' % allocs()[a0:])
sv = sv[0] if sv else None
check(sv and sv != c.rd16(0xe04) and (d32(sv + 0xc) & 0x1fffff) - (d32(sv + 8) & 0x1fffff) == 391, 'its own slot, its end 391 words on from its start (128 steps)')
check(sv and steps(sv)[0] == [0x5154, 0, 0xff], 'empty: 5154h (room for 128), length 0, no first note yet (%r)' % (steps(sv)[0] if sv else None,))
check(lcdtail(l0)[-1:] == ['STEP REC 000'], 'the FZ shows STEP REC 000 (%r)' % lcdtail(l0)[-2:])

n0 = len(ev)
keys(64, 60, 67)
check(sorted(e[2] for e in ons(n0)) == [60, 64, 67] and all(e[3] == 100 for e in ons(n0)), 'the chord heard as it is played (%r)' % ons(n0))
check(steps(sv)[0][1] == 0, 'still held: no step yet')
n1 = len(ev)
keys(60, 64, 67, st=0x8f, v=0); run(40000)
check(sounding(ev[n0:]) == set() and len(offs(n1)) == 3, 'all let go: the chord stops (%r)' % offs(n1))
check(steps(sv) == ([0x5154, 1, 60], [([64, 60, 67], 100, 0)]), 'one step, C E G at 100, the first note 60 (%r)' % (steps(sv),))
check(lcdtail(l0)[-1:] == ['STEP REC 001'], 'STEP REC 001 (%r)' % lcdtail(l0)[-1:])
seqset(70, 127); seqset(70, 64)                    # STEP TYPE to TIE and back
keys(62); keys(62, st=0x8f, v=0)
seqset(70, 0); seqset(70, 64)                      # to REST and back
keys(65); keys(65, st=0x8f, v=0); run(60000)        # (RH46h: the line a moment after)
check(steps(sv)[0][1] == 5 and lcdtail(l0)[-1:] == ['STEP REC 005'], 'TIE, D, REST, F: five steps (%r)' % lcdtail(l0)[-1:])
d1 = len(disk)
seqset(72, 0); seqset(72, 64); run(100000)         # DELETE at END: the last
check(steps(sv)[0][1] == 4 and 'STEP DELETED' in lcdtail(l0)[-6:] and 94 in disk[d1:], 'DELETE (POSITION at END): the F taken away, by sector 94 (%r)' % lcdtail(l0)[-2:])
seqset(70, 0); run(100000); seqset(70, 30); run(100000)
check(steps(sv)[0][1] == 5, 'STEP TYPE held at REST, then only to re-arm: one rest')
seqset(70, 64); keys(67, v=90); keys(67, st=0x8f, v=0)
want = [([64, 60, 67], 100, 0), ([], 0, 1), ([62], 100, 0), ([], 0, 2), ([], 0, 2), ([67], 90, 0)]
check(steps(sv) == ([0x5154, 6, 60], want), 'C E G, TIE, D, REST, REST, G at 90 (%r)' % (steps(sv)[1],))

# ---- editing: POSITION shows a step; a chord there replaces it and moves on
seqset(71, 2); run(150000)
check(lcdtail(l0)[-1:] == ['003 D4'], 'POSITION 2: the FZ shows 003 D4 (%r)' % lcdtail(l0)[-2:])
seqset(71, 0); run(150000)
check(lcdtail(l0)[-1:] == ['001 E4 C4 G4'], 'POSITION 0: 001 E4 C4 G4 (%r)' % lcdtail(l0)[-1:])
seqset(71, 3); run(150000)
check(lcdtail(l0)[-1:] == ['004 REST'], 'POSITION 3: 004 REST (%r)' % lcdtail(l0)[-1:])
seqset(71, 2); run(150000)
keys(65, 69); keys(65, 69, st=0x8f, v=0)
check(steps(sv)[1][2] == ([65, 69], 100, 0) and steps(sv)[0][1] == 6 and c.m[M('SQP') + 19] == 3, 'a chord at step 3: replaced, POSITION on to 4 (%r)' % (steps(sv)[1][2:4],))
keys(60); keys(60, st=0x8f, v=0)
check(steps(sv)[1][3] == ([60], 100, 0) and c.m[M('SQP') + 19] == 4, 'and the next: the rest replaced too')
seqset(71, 2); run(100000); keys(62); keys(62, st=0x8f, v=0)
seqset(70, 0); seqset(70, 64)
check(steps(sv)[1][2] == ([62], 100, 0) and steps(sv)[1][3] == ([], 0, 2), 'put back: D, then a REST (STEP TYPE at the position) (%r)' % (steps(sv)[1][2:4],))
seqset(71, 127); run(100000)
check(steps(sv) == ([0x5154, 6, 60], want), 'END again: the six steps as recorded (%r)' % (steps(sv)[1],))


# ---- playing
d0, n0 = len(disk), len(ev)
seqset(69, 0); run(3_600_000)
check(c.rd16(0xbe00) == 0x405b and 91 in disk[d0:], 'STEP REC off: sector 91 read again (%r)' % disk[d0:])
o = ons(n0)
k = next((i for i in range(len(o) - 2) if [e[2] for e in o[i:i + 3]] == [64, 60, 67]), None)
check(k is not None, 'the chord plays (%r)' % [e[2] for e in o[:12]])
if k is not None:
    es = ev[ev.index(o[k]):]                       # (times unwrapped: 40Ah turns over every 5 steps or so)
    at, t = {}, 0
    for p_, e in zip([es[0]] + es, es): t += (e[0] - p_[0]) & 0xffff; at[id(e)] = t
    rel = lambda e: at[id(e)]
    cyc = [(round(rel(e) / STEP), e[2], e[3]) for e in o[k:k + 8]]
    want = [(0, 64, 100), (0, 60, 100), (0, 67, 100), (2, 62, 100), (5, 67, 90), (6, 64, 100), (6, 60, 100), (6, 67, 100)]
    check(cyc == want, 'C E G, (tie), D two steps on, (two rests), G at 90, then round again: %r' % cyc)
    firsts = [e for i, e in enumerate(o[k:k + 8]) if i == 0 or round(rel(e) / STEP) != round(rel(o[k + i - 1]) / STEP)]
    ok_t = all(abs(rel(e) - round(rel(e) / STEP) * STEP) <= 250 + rel(e) // 100 for e in firsts)   # (+1%: the FZ's
                                                                                        # losses only measured, RH46g)     # (RH46g: each step's first note; a
                                                                                        # chord's others come after it, 3 ms each)
    check(ok_t, 'each on its step (1/16 at 120 BPM): %r' % [rel(e) for e in firsts])
    def off_at(n, after):
        e = next((x for x in es if x[1] == 0x80 and x[2] == n and rel(x) > after), None)
        return rel(e) if e else None
    gt = 3 * 2160
    ce = [off_at(n, 0) for n in (60, 64, 67)]
    check(all(x is not None and abs(x - (STEP + gt)) <= 700 for x in ce),     # (RH46g: a chord's notes go 3 ms apart)
          'TIE: the chord carried through the next step, off at its gate (%r, want %d)' % (ce, STEP + gt))
    d = off_at(62, 0)
    check(d is not None and abs(d - (2 * STEP + gt)) <= 250, 'D off at its gate (%r)' % d)
    check(not [x for x in es if x[1] == 0x90 and 3 * STEP - 250 < rel(x) < 5 * STEP - 250], 'the rests: silence')

# ---- transposed by a key held, kept after it is let go
n0 = len(ev)
keys(62); run(1_600_000)
got = [e[2] for e in ons(n0)]
check(got[:3] == [66, 62, 69], 'D held: the sequence from its start, two semitones up (%r)' % got[:8])
check(set(got) <= {66, 62, 69, 64}, 'every note two up (%r)' % got[:8])
keys(62, st=0x8f, v=0); n0 = len(ev); run(1_600_000)
check(set(e[2] for e in ons(n0)) <= {66, 62, 69, 64} and ons(n0), 'let go: still two up (%r)' % [e[2] for e in ons(n0)][:8])
seqset(63, 50); n0 = len(ev); run(1_600_000)
check(ons(n0) and all(e[3] == 50 for e in ons(n0)), 'VELOCITY 50: every note at 50')
seqset(63, 0)

# ---- stopped with the chord sounding: every note of it let go
cc(g, 10, 88); cc(g, 11, 52); cc(g, 10, 89)
for _ in range(400):
    if len(sounding(ev)) == 3: break
    run(1000)
s = sounding(ev)
n0 = len(ev); cc(g, 11, 0); run(200000)
check(len(s) == 3 and sounding(ev) == set() and sorted(e[2] for e in offs(n0)) == sorted(s), 'MODE off with %r sounding: each let go (%r)' % (s, offs(n0)))
check(c.m[M('SQSN')] == 0xff and all(c.m[M('SQPN') + i] == 0xff for i in range(3)), 'nothing left sounding')

# ---- recording again: the same voice, a new sequence
a0, l0 = len(allocs()), len(lcds(g))
seqset(52, 88); seqset(69, 127); run(200000)
check(len(allocs()) == a0 and seqvoices() == [sv], 'STEP REC again: the SEQ STEPS voice found, none made')
check(steps(sv)[0] == [0x5154, 6, 60] and lcdtail(l0)[-1:] == ['STEP REC 006'], 'the sequence kept (%r)' % (steps(sv)[0],))
seqset(71, 1); run(100000); seqset(72, 0); seqset(72, 64); run(100000)
check(steps(sv)[0][1] == 5 and steps(sv)[1][1] == ([62], 100, 0), 'DELETE at POSITION 1: the tie gone, the steps after it closed up (%r)' % (steps(sv)[1][:3],))
l1 = len(lcds(g))
seqset(72, 127)
for _ in range(8): run(150000)
msgs = lcdtail(l1)
check(steps(sv)[0][1] == 5, 'DELETE turned to CLEAR, not yet held 3 s: nothing cleared yet')
for _ in range(40):
    if steps(sv)[0][1] == 0: break
    run(150000)
msgs = lcdtail(l1)
check('CLEAR 1' in msgs and 'CLEAR 2' in msgs and 'CLEAR 3' in msgs and msgs[-1] == 'STEPS CLEARED' and steps(sv)[0][1] == 0,
      'held: CLEAR 1, 2, 3, then STEPS CLEARED, length 0 (%r)' % [x for x in msgs if x][-6:])
seqset(72, 64); run(100000)

# ---- room: 128 steps in a 5154h voice; an older 5153h voice (RH46) keeps to 64
def wvw(w, val): c.wave[w * 2] = val & 0xff; c.wave[w * 2 + 1] = val >> 8
w0 = d32(sv + 8) & 0x1fffff
seqset(69, 0); run(200000); wvw(w0 + 1, 127); wvw(w0 + 2, 60); seqset(69, 127); run(200000)
l1 = len(lcds(g))
keys(60); keys(60, st=0x8f, v=0)
check(steps(sv)[0][1] == 128, '5154h: step 128 added (%r)' % (steps(sv)[0],))
keys(62); keys(62, st=0x8f, v=0); run(200000)
check(steps(sv)[0][1] == 128 and 'STEP FULL' in lcdtail(l1), 'the 129th: STEP FULL (%r)' % lcdtail(l1)[-2:])
seqset(69, 0); run(200000); wvw(w0, 0x5153); wvw(w0 + 1, 64); seqset(69, 127); run(200000)
l1 = len(lcds(g))
keys(60); keys(60, st=0x8f, v=0); run(200000)
check(steps(sv)[0][:2] == [0x5153, 64] and 'STEP FULL' in lcdtail(l1), 'an RH46 voice (5153h, 200 words): kept to 64 steps (%r)' % (steps(sv)[0],))
wvw(w0, 0x5154); wvw(w0 + 1, 0)
seqset(69, 0); n0 = len(ev); run(800000)
check(not ons(n0), 'no steps: nothing plays')
seqset(52, 0)

print('ALL PASS' if ok else 'SOME FAILED')
sys.exit(0 if ok else 1)
