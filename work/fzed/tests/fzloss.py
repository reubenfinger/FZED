# RH46g/h: the FZ's clock losing time, as measured on the FZ (tempo 61 / 120 / 187, single notes and 4-note chords):
# 2.9 ms in each note call (FZ call 33h), 8.8 ms more each step that plays, and while notes sound (5 + 4 a note) / 256
# of the time. The emulator's FZ calls cost nothing, so a test adds these to a real-time count. On the FZ that time is
# lost because the timer's interrupt comes late (its counter runs on past 0 meanwhile): RH46h's handler (SCHISR) reads
# how late and gives it back to 40Ah. So each loss here is also delivered as a late tick: the handler run with the
# counter that far past 0 (u.late, uart.py), at most 1,500 units (46,875 counts, 15 ms) a tick, at least 30 (0.3 ms).
#   L = FZLoss(c, run, u, MAP, g); L.on = True; L.run(n) ... L.real (40Ah units, 103,680 a second); L.steps: steps' times
class FZLoss:
    def __init__(s, c, run, u=None, MAP=None, g=None):
        if g is not None:               # (every run of the test's, its helpers' too, goes through this one)
            orig = g['run']; run = lambda n: orig(c, u, n); g['run'] = lambda c_, u_, n: s.run(n)
        s.c = c; s._run = run; s.u = u; s.MAP = MAP; s.on = False; s.real = 0; s.last = s.t40()
        s.lastcall = -10 ** 9; s.n = 0; s.newstep = True; s.steps = []; s.calls = 0; s.owed = 0.0; s.late = True
        prev = c.int3
        def i3():
            sp = c.r['sp']
            if c.rd16(sp) == 0x33:          # (the call's own time and the step's come after it starts: a test's
                stt, vel = c.rd16(sp + 2), c.rd16(sp + 6)   # hook sees the call when it starts)
                s.tick(); prev()
                gap = s.real - s.lastcall > 2074          # (20 ms after the last call: a new step; a chord's notes come a pass apart)
                if gap: s.newstep = True
                if s.on: s.lose(304)
                s.lastcall = s.real; s.calls += 1
                if stt == 0x90 and vel:
                    if s.newstep:
                        if s.on: s.lose(912)
                        s.n = 0; s.newstep = False; s.steps.append(s.real)
                    s.n += 1
            else: prev()
        c.int3 = i3
    def t40(s): return s.c.m[0x40a] | (s.c.m[0x40b] << 8)
    def tick(s):            # (the share lost while notes sound, as 40Ah moves: right inside a long run too)
        r = s.t40(); d = (r - s.last) & 0xffff; s.last = r; s.real += d
        if s.on and s.n and d < 0x4000:   # (not a jump a test made itself)
            x = d * (5 + 4 * min(s.n, 8)) / 256; s.real += x; s.owed += x
        return d
    def lose(s, units):     # real time passes that 40Ah does not see (a late tick)
        s.tick(); s.real += units; s.owed += units
    def irq(s, counts):     # one timer interrupt, its counter `counts` past 0: FZED's handler, then (as the FZ's) iret
        c = s.c; s.u.late = counts
        fl = (c.cf, c.zf, c.sf, c.of, c.df)   # (IRET puts the flags back)
        ip, sp = c.ip, c.r['sp']          # (memory read and written as it is: c.rd16 / c.push follow DS, which may
        m = c.m                             # be the sample window, 1000h, at this moment)
        def push(v): c.r['sp'] = (c.r['sp'] - 2) & 0xffff; m[c.r['sp']] = v & 0xff; m[c.r['sp'] + 1] = v >> 8
        def pop(): v = m[c.r['sp']] | (m[c.r['sp'] + 1] << 8); c.r['sp'] = (c.r['sp'] + 2) & 0xffff; return v
        push(0x0202); push(0); push(ip); c.ip = m[0x80] | (m[0x81] << 8)
        end = s.MAP['SCHISR.x'] + 2                 # (after its pops: the jump to the FZ's own handler)
        for _ in range(5000):
            if c.ip == end: break
            c.step()
        assert c.ip == end, 'SCHISR did not reach its end'
        c.ip = pop(); pop(); pop(); c.cf, c.zf, c.sf, c.of, c.df = fl
        assert c.r['sp'] == sp
        s.u.late = 0; s.last = s.t40()
    def run(s, n):          # (in pieces of 400 steps, so a late tick comes soon after the time it lost)
        while n > 0:
            k = min(n, 400); n -= k
            s._run(k); s.tick()
            while s.late and s.u and s.owed >= 30:  # (the time lost while notes sound comes in bursts too: the
                x = min(s.owed, 1500); s.owed -= x  # FZ's sound work every 8th tick holds the next one up)
                s.irq(int(x * 31.25) + 16)          # (counts: 1000 a tick of 20h units; + the usual few)
