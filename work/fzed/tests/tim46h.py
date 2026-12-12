# RH46h: the time the FZ's clock loses (its timer interrupt held up by the FZ's own routines: note calls, each step,
# while notes sound) measured by FZED's timer handler from the timer's counter, which counts on past 0, and given back
# to 40Ah. First the handler alone (a tick on time, late, nonsense); then the sequencer's own tempo with the losses
# measured on the FZ (fzloss.py: each one a late tick): ARP and STEP chords at 1/16 at 125 ms at 120 BPM, 80 ms at 187,
# 246 at 61 (as RH46g's estimate did, now measured). Without the handler giving it back the steps are slow.
#   python3 tim46h.py BUILD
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
g = boot(); c = g['c']; u = g['u']; winread(c)
def ring(*bs):
    m = c.m; wp = m[0x9d8]
    for b in bs: m[0x8d6 + wp] = b; wp = (wp + 1) & 0xff
    m[0x9d8] = wp
from fzloss import FZLoss
L = FZLoss(c, lambda n: g['run'](c, u, n), u, MAP, g)
run = L.run
ons = L.steps
class _S: pass
MS = 1000 / 103680
def play(secs):
    t0 = L.real; n0 = len(ons)
    while L.real - t0 < secs * 103680: run(200)
    o = ons[n0:]
    return [round((b - a) * MS, 1) for a, b in zip(o, o[1:])]
def avg(x): return sum(x) / len(x) if x else 0
c.wr16(0x40a, 0); run(200000)
# the handler alone: 40Ah given back (counts - 16) / 31.25 for a tick 64 counts or more late, nothing on time or for nonsense
def give(n):
    a = (n - 16) >> 5; b = a >> 6; return a + b + (b >> 1)     # (counts - 16) / 32 x 1.0234
for late, want in ((0, 0), (40, 0), (63, 0), (64, give(64)), (9700, give(9700)), (46875, give(46875)), (60000, 0), (65036, 0)):
    t0 = L.t40(); L.irq(late); d = (L.t40() - t0) & 0xffff
    check(d == want, 'a tick %d counts late: 40Ah + %d (%d)' % (late, d, want))
fzed(g, 52, 16); fzed(g, 54, 60)
ring(0x9f, 60, 100, 0x9f, 64, 100); run(100000)
for tempo, bpm in ((60, 120), (127, 187), (1, 61)):
    fzed(g, 54, tempo); want = 15000 / bpm
    play(0.5); L.on = False
    gp = play(1.5); check(abs(avg(gp[1:]) - want) < 1.5, 'no losses (as the emulator), %d BPM: %.1f ms a step (%.1f)' % (bpm, avg(gp[1:]), want))
    L.on = True; L.late = False; play(0.5)
    gp = play(1.5); check(avg(gp[1:]) > want + 10, 'the FZ losing time, not given back: slow, %.1f ms (%.1f)' % (avg(gp[1:]), want))
    L.late = True; L.owed = 0; L.on = False
    L.on = True; play(0.5)
    gp = play(2.5); check(abs(avg(gp[1:]) - want) < want * 0.012 + 1, 'the FZ losing ticks, %d BPM: %.1f ms a step (%.1f; %r)' % (bpm, avg(gp[1:]), want, gp[:5]))
    L.on = False
# STEP, two 4-note chords recorded: the steps at the tempo with them too (more notes: more lost, more given back)
ring(0x8f, 60, 0, 0x8f, 64, 0); run(100000)
fzed(g, 54, 60); fzed(g, 52, 88); run(400000); fzed(g, 69, 127); run(200000)
def keys(*ks, st=0x9f, v=100):
    for k in ks: g['midi'](c, st, k, v)
    run(20000)
for ch in ((60, 64, 67, 71), (62, 65, 69, 72)):
    keys(*ch); keys(*ch, st=0x8f, v=0); run(40000)
fzed(g, 69, 0); run(400000)
for tempo, bpm in ((60, 120), (127, 187), (1, 61)):
    fzed(g, 54, tempo); want = 15000 / bpm
    L.on = True; play(0.6)
    gp = play(2.5); check(abs(avg(gp[1:]) - want) < want * 0.012 + 1, 'STEP 4-note chords, the FZ losing ticks, %d BPM: %.1f ms a step (%.1f; %r)' % (bpm, avg(gp[1:]), want, gp[:5]))
    L.on = False
fzed(g, 52, 0)
print('ALL PASS' if ok else 'SOME FAILED')
sys.exit(0 if ok else 1)
