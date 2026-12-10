# RH46b: a knob turned faster than FZED takes its CCs. CCNEW (fx/ccnew.asm) drops a CC when a later value of the same
# controller on the same channel is already waiting, for value controls only (CC50-95, CC113-117); a CC10-16 or CC112
# before the later one stops it; running status, realtime bytes and SysEx are read as PARSE reads them. RTSQ counts the
# clock bytes before each sequencer pass. Then STEP on MIDI clock with a 300 CC/s cutoff sweep, at about the FZ's speed
# for FZED: every step within 12 ms of its clock, no backlog, the cutoff ending where the knob ended.
#   python3 cc46b.py BUILD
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
M = lambda k: MAP[k]
def run(n): g['run'](c, u, n)
def ring(*bs):                      # straight into the FZ's MIDI ring, all at once (as if they came during a long pass)
    m = c.m; wp = m[0x9d8]
    for b in bs: m[0x8d6 + wp] = b; wp = (wp + 1) & 0xff
    m[0x9d8] = wp
got = []
DA = M('DISPATCH'); _st = c.step
WATCH = {10, 11, 74, 75, 102}
def st():
    if c.ip == DA and c.m[0x8019] in WATCH: got.append((c.m[0x8019], c.r['ax'] & 0xff))
    _st()
c.step = st
c.wr16(0x40a, 0); run(200000)
def case(name, bs, want, more=None):
    del got[:]
    ring(*bs); run(150000)
    if more: ring(*more); run(150000)
    check(got == want, '%s: %r' % (name, got))

case('three values at once: only the last', [0xb0, 74, 10, 0xb0, 74, 20, 0xb0, 74, 30], [(74, 30)])
case('running status', [0xb0, 74, 11, 74, 21, 74, 31], [(74, 31)])
case('two knobs interleaved: the last of each, in order', [0xb0, 74, 1, 75, 2, 74, 3, 75, 4], [(74, 3), (75, 4)])
case('another channel is another knob', [0xb0, 74, 12, 0xb1, 74, 22], [(74, 12), (74, 22)])
case('CC10 / CC11 between: nothing dropped across them', [0xb0, 74, 13, 0xb0, 10, 88, 0xb0, 11, 5, 0xb0, 74, 23],
     [(74, 13), (10, 88), (11, 5), (74, 23)])
case('not a value control (CC102): every one', [0xb0, 102, 14, 0xb0, 102, 24], [(102, 14), (102, 24)])
case('a clock byte inside the message', [0xb0, 74, 0xf8, 15, 0xb0, 74, 0xf8, 25], [(74, 25)])
case('SysEx between: read past', [0xb0, 74, 16, 0xf0, 0x7e, 74, 5, 0xf7, 0xb0, 74, 26], [(74, 26)])
case('74 inside SysEx is not a CC', [0xb0, 74, 17, 0xf0, 0x7e, 74, 74, 0xf7], [(74, 17)])
case('running status changed by a note: its data is not a CC', [0xb0, 74, 18, 0x90, 60, 0, 74, 32], [(74, 18)])
case('a note between: the later CC still wins', [0xb0, 74, 19, 0x90, 60, 0, 0xb0, 74, 29], [(74, 29)])
case('the later value still on its way: taken when it comes', [0xb0, 74, 40, 0xb0, 74], [(74, 50)], more=[50])

# ---- STEP on MIDI clock, a cutoff sweep at 300 CC/s, FZED at about its share of the FZ (40Ah +20h a 60 steps)
import uart
uart.TPER = 60
c.step = _st
T40 = lambda: c.m[0x40a] | (c.m[0x40b] << 8)
U = [T40(), 0]
def now():
    r = T40(); U[1] += (r - U[0]) & 0xffff; U[0] = r; return U[1]
ons = []
prev = c.int3
def i3():
    sp = c.r['sp']
    if c.rd16(sp) == 0x33 and c.rd16(sp + 2) == 0x90: ons.append(now())
    prev()
c.int3 = i3
def keys(*ks, st=0x9f, v=100):
    for k in ks: ring(st, k, v)
    run(20000)
fzed(g, 52, 88); fzed(g, 69, 127); run(100000)
for ch in ([60, 64, 67], [62, 65, 69], [64, 67, 71], [65, 69, 72]):
    keys(*ch); keys(*ch, st=0x8f, v=0)
fzed(g, 69, 0); run(200000)
applied = []
def st2():
    if c.ip == DA and c.m[0x8019] == 74: applied.append(c.r['ax'] & 0xff)
    _st()
c.step = st2
clocks = []; t0 = now(); tc = t0; tcc = t0; i = 0; n0 = len(ons); most = 0
while now() - t0 < 2.5 * 103680:
    t = now()
    while tc <= t: ring(0xf8); clocks.append(tc); tc += 2160
    while tcc <= t: ring(0xb0, 74, i % 128); i += 1; tcc += 103680 / 300
    run(30)
    most = max(most, (c.m[0x9d8] - c.m[0x8016]) & 0xff)
run(20000)
steps = []; last = -1e9
for t in ons[n0:]:
    if t - last > 1500: steps.append(t)
    last = t
best = None
for ph in range(6):
    cl = clocks[ph::6]; lat = []
    for s in steps[2:]:
        p = [x for x in cl if x <= s]
        if p: lat.append((s - p[-1]) * 0.3086 / 32)
    if lat and (best is None or max(lat) < max(best)): best = lat
check(len(steps) >= 18 and best and max(best) < 12, 'STEP on MIDI clock, cutoff swept at 300 CC/s: %d steps, each within %.1f ms of its clock (want < 12)' % (len(steps), max(best) if best else -1))
check(most < 40, 'no backlog builds (at most %d bytes waiting)' % most)
check(applied and applied[-1] == (i - 1) % 128, 'the cutoff ends where the knob ended (%r, sent %d)' % (applied[-1:] if applied else None, (i - 1) % 128))

print('ALL PASS' if ok else 'SOME FAILED')
sys.exit(0 if ok else 1)
