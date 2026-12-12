# RH46c: the sequencer's CLOCK (FZED 73): AUTO follows a MIDI clock when one comes and waits when it stops; AUTO +
# FALLBACK goes back to its own tempo 0.4 s after the clock stops; INTERNAL ignores the clock (and Start); MIDI CLOCK
# ONLY plays nothing without one. (RH46g: timed in real time, the FZ's clock losing ticks as measured: fzloss.py) ARP at 1/16, TEMPO 60 (120 BPM: a step every 125 ms), the clock at 100 BPM (150 ms).
#   python3 clk46c.py BUILD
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
def ring(*bs):
    m = c.m; wp = m[0x9d8]
    for b in bs: m[0x8d6 + wp] = b; wp = (wp + 1) & 0xff
    m[0x9d8] = wp
from fzloss import FZLoss          # RH46g: the FZ's clock losing ticks as on the FZ (its own tempo gives them back)
ons = []
prev = c.int3
def i3():
    sp = c.r['sp']
    if c.rd16(sp) == 0x33 and c.rd16(sp + 2) == 0x90: ons.append(now())
    prev()
c.int3 = i3
L = FZLoss(c, lambda n: g['run'](c, u, n), u, MAP, g); L.on = True
run = L.run
def now(): L.tick(); return L.real
MS = 0.3086 / 32
def play(secs, clock_bpm=None):
    """run secs with (or without) a MIDI clock; the gaps between notes (ms)"""
    t0 = now(); tc = t0; n0 = len(ons)
    gap = 103680 * 60 / (24 * clock_bpm) if clock_bpm else None
    while now() - t0 < secs * 103680:
        while gap and tc <= now(): ring(0xf8); tc += gap
        run(200)
    o = ons[n0:]
    return [round((b - a) * MS) for a, b in zip(o, o[1:])], o
def mostly(gaps, ms, tol=4):
    return len(gaps) >= 4 and sum(abs(x - ms) <= tol for x in gaps) >= len(gaps) - 1

c.wr16(0x40a, 0); run(200000)
fzed(g, 52, 16); fzed(g, 54, 60)
ring(0x9f, 60, 100, 0x9f, 64, 100); run(100000)

# AUTO (0): its tempo, then the clock, then waiting
fzed(g, 73, 0)
gp, _ = play(1.0); check(mostly(gp, 125), 'AUTO, no clock: its own tempo, 125 ms (%r)' % gp[:8])
play(0.3, 100)
gp, _ = play(1.2, 100); check(mostly(gp, 150), 'AUTO, a clock at 100 BPM: followed, 150 ms (%r)' % gp[:8])
gp, o = play(1.0); check(len(o) <= 3, 'AUTO, the clock stops: it waits (%d notes)' % len(o))

# AUTO + FALLBACK (32)
fzed(g, 73, 40); play(0.3, 100)
gp, _ = play(1.0, 100); check(mostly(gp, 150), 'AUTO + FALLBACK, the clock: followed (%r)' % gp[:8])
gp, o = play(1.5); late = [x for x in gp[3:]]
check(mostly(late, 125), 'AUTO + FALLBACK, the clock stops: its own tempo again (%r)' % gp[:10])
gp, _ = play(1.2, 100)
check(mostly(gp[2:], 150), 'AUTO + FALLBACK, the clock again: followed again (%r)' % gp[:8])

# INTERNAL (64)
fzed(g, 73, 72)
gp, _ = play(1.5, 100); check(mostly(gp[2:], 125), 'INTERNAL, a clock at 100 BPM: ignored, 125 ms (%r)' % gp[:8])
ring(0xfa); gp, _ = play(0.8, 100); check(mostly(gp, 125), 'INTERNAL: MIDI Start ignored too (%r)' % gp[:6])

# MIDI CLOCK ONLY (96)
fzed(g, 73, 100); play(0.6)
gp, o = play(1.0); check(len(o) <= 1, 'MIDI CLOCK ONLY, no clock: nothing (%d notes)' % len(o))
play(0.3, 100)
gp, _ = play(1.2, 100); check(mostly(gp, 150), 'MIDI CLOCK ONLY, a clock: followed (%r)' % gp[:8])

fzed(g, 73, 0); fzed(g, 52, 0)
print('ALL PASS' if ok else 'SOME FAILED')
sys.exit(0 if ok else 1)
