# RH46g: the sequencer's own tempo given back the time the FZ's clock loses (FZ calls 33h; each step; while notes
# sound). The emulator's FZ calls cost nothing, so this test adds the measured losses to a real-time count (fzloss.py)
# and measures the steps in it: ARP at 1/16 must come at 125 ms at 120 BPM, 80 ms at 187, 246 at 61.
#   python3 tim46g.py BUILD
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
L = FZLoss(c, lambda n: g['run'](c, u, n))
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
fzed(g, 52, 16); fzed(g, 54, 60)
ring(0x9f, 60, 100, 0x9f, 64, 100); run(100000)
for tempo, bpm in ((60, 120), (127, 187), (1, 61)):
    fzed(g, 54, tempo); want = 15000 / bpm
    play(0.5); L.on = False
    gp = play(1.5); check(avg(gp[1:]) < want - 10, 'no losses (as the emulator), %d BPM: steps early, %.1f ms (%.1f)' % (bpm, avg(gp[1:]), want))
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
print('calls', L.calls, 'steps', len(L.steps), lcds(g)[-4:])
for tempo, bpm in ((60, 120), (127, 187), (1, 61)):
    fzed(g, 54, tempo); want = 15000 / bpm
    L.on = True; play(0.6)
    gp = play(2.5); check(abs(avg(gp[1:]) - want) < want * 0.012 + 1, 'STEP 4-note chords, the FZ losing ticks, %d BPM: %.1f ms a step (%.1f; %r)' % (bpm, avg(gp[1:]), want, gp[:5]))
    L.on = False
fzed(g, 52, 0)
print('ALL PASS' if ok else 'SOME FAILED')
sys.exit(0 if ok else 1)
